-- We Build Cabins installer core.
-- Creates or replaces all Scripts, LocalScripts, ModuleScripts and Remotes.

local RAW_BASE = "https://raw.githubusercontent.com/mewo010/we-build-cabins/main/"

local function ensureFolder(parent, name)
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	if existing and not existing:IsA("Folder") then
		-- Keep special containers such as StarterPlayerScripts.
		if name == "StarterPlayerScripts" then
			return existing
		end
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function getTargetParent(serviceName, parentPath)
	local service = game:GetService(serviceName)
	local current = service
	if serviceName == "StarterPlayer" then
		local sps = current:FindFirstChild("StarterPlayerScripts")
		if not sps then
			sps = Instance.new("StarterPlayerScripts")
			sps.Name = "StarterPlayerScripts"
			sps.Parent = current
		end
		current = sps
		for i = 2, #parentPath do
			current = ensureFolder(current, parentPath[i])
		end
	else
		for _, segment in ipairs(parentPath) do
			current = ensureFolder(current, segment)
		end
	end
	return current
end

local function installScript(parent, className, name, source)
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName == className then
		existing.Source = source
		existing.Name = name
		local ok = pcall(function()
			existing.Disabled = false
		end)
		return ok and "updated" or "updated"
	end
	if existing then
		existing:Destroy()
	end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Source = source
	pcall(function()
		instance.Disabled = false
	end)
	instance.Parent = parent
	return "created"
end

local function recreateRemotes()
	local replicatedStorage = game:GetService("ReplicatedStorage")
	local old = replicatedStorage:FindFirstChild("Remotes")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	local names = {
		"PlayerReady", "SetTool", "PrimaryAction", "AcceptOrder", "Deliver", "BuyUpgrade", "PlayNote",
		"State", "Notify", "Fx",
	}
	for _, name in ipairs(names) do
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.Parent = folder
	end
	folder.Parent = replicatedStorage
end

-- Installs every file. sources[path] overrides the built-in copy when present.
function installAll(sources, label)
	local done, missing = 0, 0
	for _, info in ipairs(EMBEDDED_FILES) do
		local source = nil
		if type(sources) == "table" then
			source = sources[info.path]
		end
		if type(source) ~= "string" or #source < 5 then
			source = EMBEDDED_SOURCES[info.path]
		end
		if type(source) == "string" and #source >= 5 then
			local parent = getTargetParent(info.service, info.parent or {})
			installScript(parent, info.className, info.name, source)
			done += 1
		else
			missing += 1
			warn("[We Build Cabins] Missing source for " .. tostring(info.path))
		end
	end

	recreateRemotes()

	pcall(function()
		local starterPlayer = game:GetService("StarterPlayer")
		starterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	end)

	return string.format(
		"[We Build Cabins] Installed %d files into ReplicatedStorage, ServerScriptService, StarterPlayerScripts and StarterGui, plus Remotes (%s). Missing: %d.",
		done,
		label or "built-in copy",
		missing
	)
end
