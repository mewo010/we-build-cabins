// Runs the generated command-bar installer against a mock Studio tree.
// Usage: LUAU_BIN=/path/to/luau node scripts/test_installer.mjs
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const luau = process.env.LUAU_BIN || "luau";
const installer = fs.readFileSync(path.join(root, "install/StudioInstall.lua"), "utf8");
const marker = "-- Command bar mode:";
const cut = installer.indexOf(marker);
if (cut < 0) {
	console.error("FAIL: could not find the command bar section in install/StudioInstall.lua");
	process.exit(1);
}
const core = installer.slice(0, cut);

const harness = `
local services = {}
local function newInstance(className)
	local inst = { ClassName = className, Name = "", Source = "", _children = {}, _parent = nil }
	function inst:FindFirstChild(name)
		for _, c in ipairs(self._children) do
			if c.Name == name then return c end
		end
		return nil
	end
	function inst:IsA(cls)
		return self.ClassName == cls
	end
	function inst:GetChildren()
		local t = {}
		for i, c in ipairs(self._children) do t[i] = c end
		return t
	end
	function inst:Destroy()
		local p = self._parent
		if p then
			for i, c in ipairs(p._children) do
				if c == self then table.remove(p._children, i) break end
			end
		end
		self._parent = nil
	end
	setmetatable(inst, {
		__index = function(t, k)
			if k == "Parent" then return rawget(t, "_parent") end
			return nil
		end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local old = rawget(t, "_parent")
				if old then
					for i, c in ipairs(old._children) do
						if c == t then table.remove(old._children, i) break end
					end
				end
				rawset(t, "_parent", v)
				if v then table.insert(v._children, t) end
			else
				rawset(t, k, v)
			end
		end,
	})
	return inst
end

Instance = { new = function(cls) return newInstance(cls) end }
game = {
	GetService = function(self, name)
		if not services[name] then
			services[name] = newInstance(name)
			services[name].Name = name
		end
		return services[name]
	end,
}
Enum = { CameraMode = { LockFirstPerson = "LockFirstPerson" } }
warn = function(...) print("WARN", ...) end

local function count(inst)
	local n = 1
	for _, c in ipairs(inst:GetChildren()) do n += count(c) end
	return n
end

local function check(cond, msg)
	if not cond then error("FAIL: " .. msg, 2) end
end

local msg1 = installAll(EMBEDDED_SOURCES, "built-in copy")
check(string.find(msg1, "Installed 8 files", 1, true) ~= nil, "first run installs 8 files: " .. tostring(msg1))
check(string.find(msg1, "Missing: 0", 1, true) ~= nil, "first run has no missing files")

local rs = game:GetService("ReplicatedStorage")
local sss = game:GetService("ServerScriptService")
local sp = game:GetService("StarterPlayer")
local sg = game:GetService("StarterGui")

local shared = rs:FindFirstChild("Shared")
check(shared ~= nil and shared.ClassName == "Folder", "Shared folder exists")
check(shared:FindFirstChild("Config") ~= nil and shared:FindFirstChild("Config").ClassName == "ModuleScript", "Config is a ModuleScript in Shared")
check(shared:FindFirstChild("UI") ~= nil and shared:FindFirstChild("UI").ClassName == "ModuleScript", "UI is a ModuleScript in Shared")
check(shared:FindFirstChild("Config").Source == EMBEDDED_SOURCES["src/ReplicatedStorage/Shared/Config.lua"], "Config source is embedded verbatim")

local remotes = rs:FindFirstChild("Remotes")
check(remotes ~= nil and remotes.ClassName == "Folder", "Remotes folder exists")
check(#remotes:GetChildren() == 10, "ten RemoteEvents exist")
for _, name in ipairs({ "PlayerReady", "SetTool", "PrimaryAction", "AcceptOrder", "Deliver", "BuyUpgrade", "PlayNote", "State", "Notify", "Fx" }) do
	local ev = remotes:FindFirstChild(name)
	check(ev ~= nil and ev.ClassName == "RemoteEvent", "RemoteEvent exists: " .. name)
end

check(sss:FindFirstChild("Bootstrap") ~= nil and sss:FindFirstChild("Bootstrap").ClassName == "Script", "Bootstrap is a Script")
for _, name in ipairs({ "MapBuilder", "CabinModel", "GameService" }) do
	local m = sss:FindFirstChild(name)
	check(m ~= nil and m.ClassName == "ModuleScript", name .. " is a ModuleScript")
end

local sps = sp:FindFirstChild("StarterPlayerScripts")
check(sps ~= nil and sps.ClassName == "StarterPlayerScripts", "StarterPlayerScripts exists")
check(sps:FindFirstChild("ClientMain") ~= nil and sps:FindFirstChild("ClientMain").ClassName == "LocalScript", "ClientMain is a LocalScript in StarterPlayerScripts")
check(sg:FindFirstChild("MainMenu") ~= nil and sg:FindFirstChild("MainMenu").ClassName == "LocalScript", "MainMenu is a LocalScript in StarterGui")
check(sp.CameraMode == "LockFirstPerson", "installer sets LockFirstPerson")

local before = { rs = count(rs), sss = count(sss), sps = count(sps), sg = count(sg) }
check(before.rs == 15, "ReplicatedStorage has 15 instances after first run (got " .. before.rs .. ")")
check(before.sss == 5, "ServerScriptService has 5 instances after first run")
check(before.sps == 2, "StarterPlayerScripts has 2 instances after first run")
check(before.sg == 2, "StarterGui has 2 instances after first run")

-- Second run must update in place, not duplicate.
local msg2 = installAll(EMBEDDED_SOURCES, "second run")
check(string.find(msg2, "Installed 8 files", 1, true) ~= nil, "second run installs 8 files")
check(string.find(msg2, "Missing: 0", 1, true) ~= nil, "second run has no missing files")
check(count(rs) == before.rs, "ReplicatedStorage count unchanged after second run")
check(count(sss) == before.sss, "ServerScriptService count unchanged after second run")
check(count(sps) == before.sps, "StarterPlayerScripts count unchanged after second run")
check(count(sg) == before.sg, "StarterGui count unchanged after second run")
check(#rs:FindFirstChild("Remotes"):GetChildren() == 10, "still ten RemoteEvents after second run")

-- A stale script of the wrong class must be replaced, not kept.
sss:FindFirstChild("MapBuilder"):Destroy()
local stale = Instance.new("Folder")
stale.Name = "MapBuilder"
stale.Parent = sss
local msg3 = installAll(EMBEDDED_SOURCES, "repair run")
check(string.find(msg3, "Installed 8 files", 1, true) ~= nil, "repair run installs 8 files")
check(sss:FindFirstChild("MapBuilder").ClassName == "ModuleScript", "wrong-class MapBuilder was replaced")
check(count(sss) == before.sss, "ServerScriptService count unchanged after repair run (got " .. count(sss) .. " expected " .. before.sss .. ")")

-- A partial sources table falls back to the embedded copy.
local msg4 = installAll({}, "partial override")
check(string.find(msg4, "Installed 8 files", 1, true) ~= nil, "empty override still installs 8 files")

print("PASS: installer mock test passed (idempotent, 8 files, 10 remotes, wrong-class repair).")
`;

const tmp = path.join(os.tmpdir(), `wbc_installer_test_${process.pid}.luau`);
fs.writeFileSync(tmp, core + "\n" + harness);
try {
	const out = execFileSync(luau, [tmp], { encoding: "utf8" });
	process.stdout.write(out);
} catch (error) {
	console.error(String(error.stdout || ""));
	console.error(String(error.stderr || error.message));
	process.exit(1);
} finally {
	fs.rmSync(tmp, { force: true });
}
