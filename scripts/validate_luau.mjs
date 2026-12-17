// Static checks for We Build Cabins.
// Usage: LUAU_BIN=/path/to/luau-compile node scripts/validate_luau.mjs
// If LUAU_BIN is not set, it looks for luau-compile on PATH.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const luauCompile = process.env.LUAU_BIN || "luau-compile";
let failures = 0;
let checks = 0;

function ok(condition, message) {
	checks++;
	if (!condition) {
		failures++;
		console.error(`FAIL: ${message}`);
	}
}

function walk(dir, filter) {
	const out = [];
	for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
		const p = path.join(dir, entry.name);
		if (entry.isDirectory()) out.push(...walk(p, filter));
		else if (filter(p)) out.push(p);
	}
	return out;
}

// 1. Compile every Luau file with the official Luau compiler.
const luaFiles = [
	...walk(path.join(root, "src"), (p) => p.endsWith(".lua")),
	...walk(path.join(root, "scripts/templates"), (p) => p.endsWith(".lua")),
	...walk(path.join(root, "tests"), (p) => p.endsWith(".luau")),
	path.join(root, "install/StudioInstall.lua"),
	path.join(root, "plugin/WeBuildCabinsInstaller.lua"),
];
for (const file of luaFiles) {
	try {
		execFileSync(luauCompile, ["--binary", file], { stdio: ["ignore", "ignore", "pipe"] });
		console.log(`OK   ${path.relative(root, file)}`);
	} catch (error) {
		failures++;
		console.error(`FAIL ${path.relative(root, file)}\n${String(error.stderr || error.message).slice(0, 800)}`);
	}
	checks++;
}

// 2. No unverified Roblox asset IDs in game source.
const srcFiles = walk(path.join(root, "src"), (p) => p.endsWith(".lua"));
for (const file of srcFiles) {
	const text = fs.readFileSync(file, "utf8");
	// Ignore comments: only real code strings are checked for asset IDs.
	const code = text.replace(/--[^\n]*/g, "");
	ok(!/rbxassetid:\/\//.test(code), `no rbxassetid in ${path.relative(root, file)}`);
	const builtins = code.match(/rbxasset:\/\/[^"']+/g) || [];
	for (const asset of builtins) {
		ok(asset.startsWith("rbxasset://textures/particles/") || asset.startsWith("rbxasset://sounds/"), `only built-in particle textures and built-in sounds are used (${asset} in ${path.relative(root, file)})`);
	}
}

// 3. RemoteEvents agree across server, client, Bootstrap and installer.
const bootstrap = fs.readFileSync(path.join(root, "src/ServerScriptService/Bootstrap.server.lua"), "utf8");
const eventBlock = bootstrap.match(/local eventNames = \{([\s\S]*?)\}/);
ok(!!eventBlock, "Bootstrap has an eventNames list");
const bootstrapEvents = [...(eventBlock ? eventBlock[1] : "").matchAll(/"([A-Za-z]+)"/g)].map((m) => m[1]).sort();
const core = fs.readFileSync(path.join(root, "scripts/templates/installer_core.lua"), "utf8");
const coreBlock = core.match(/local names = \{([\s\S]*?)\}/);
const coreEvents = [...(coreBlock ? coreBlock[1] : "").matchAll(/"([A-Za-z]+)"/g)].map((m) => m[1]).sort();
ok(JSON.stringify(bootstrapEvents) === JSON.stringify(coreEvents), `installer and Bootstrap remote lists match (${bootstrapEvents.join(",")} vs ${coreEvents.join(",")})`);
ok(bootstrapEvents.length === 10, "ten RemoteEvents are created");

const client = fs.readFileSync(path.join(root, "src/StarterPlayerScripts/ClientMain.client.lua"), "utf8");
const menu = fs.readFileSync(path.join(root, "src/StarterGui/MainMenu.client.lua"), "utf8");
const server = fs.readFileSync(path.join(root, "src/ServerScriptService/GameService.lua"), "utf8");
for (const name of bootstrapEvents) {
	const used = client.includes(`"${name}"`) || menu.includes(`"${name}"`) || server.includes(`"${name}"`);
	ok(used, `RemoteEvent ${name} is used by a script`);
}

// 4. Generated installers contain every source file and the manifest is in sync.
const manifest = JSON.parse(fs.readFileSync(path.join(root, "install/manifest.json"), "utf8"));
const relSrc = srcFiles.map((p) => path.relative(root, p).split(path.sep).join("/")).sort();
ok(JSON.stringify([...manifest.files].sort()) === JSON.stringify(relSrc), "install/manifest.json lists every source file");
const commandInstaller = fs.readFileSync(path.join(root, "install/StudioInstall.lua"), "utf8");
const pluginInstaller = fs.readFileSync(path.join(root, "plugin/WeBuildCabinsInstaller.lua"), "utf8");
for (const rel of relSrc) {
	ok(commandInstaller.includes(`["${rel}"] =`), `StudioInstall.lua embeds ${rel}`);
	ok(pluginInstaller.includes(`["${rel}"] =`), `plugin embeds ${rel}`);
}
ok(commandInstaller.includes("function installAll("), "StudioInstall.lua has installAll");
ok(pluginInstaller.includes("plugin:CreateToolbar"), "plugin creates a toolbar");
ok(pluginInstaller.includes("Install / Update We Build Cabins"), "plugin button has the requested label");
ok(pluginInstaller.includes("https://raw.githubusercontent.com/mewo010/we-build-cabins/main/"), "plugin uses the GitHub raw base URL");
ok(pluginInstaller.includes("EMBEDDED_FILES"), "plugin has a hardcoded fallback file list");

// 5. Required project files exist.
for (const rel of [
	"README.md",
	"INSTALL.md",
	"docs/TESTING.md",
	"default.project.json",
	"install/StudioInstall.lua",
	"install/WeBuildCabins.rbxmx",
	"install/manifest.json",
	"plugin/WeBuildCabinsInstaller.lua",
	"plugin/WeBuildCabinsInstaller.rbxmx",
	"src/ReplicatedStorage/Shared/Config.lua",
	"src/ReplicatedStorage/Shared/UI.lua",
	"src/ServerScriptService/Bootstrap.server.lua",
	"src/ServerScriptService/MapBuilder.lua",
	"src/ServerScriptService/CabinModel.lua",
	"src/ServerScriptService/GameService.lua",
	"src/StarterPlayerScripts/ClientMain.client.lua",
	"src/StarterGui/MainMenu.client.lua",
]) {
	ok(fs.existsSync(path.join(root, rel)), `required file exists: ${rel}`);
}

// 5b. Regression checks for the 2026-12 map fix.
for (const file of srcFiles) {
	const text = fs.readFileSync(file, "utf8");
	ok(!/\.KeyboardKey\s*=/.test(text), `no invalid ProximityPrompt.KeyboardKey assignment in ${path.relative(root, file)} (use KeyboardKeyCode)`);
}
const mapBuilder = fs.readFileSync(path.join(root, "src/ServerScriptService/MapBuilder.lua"), "utf8");
ok(mapBuilder.includes("prompt.KeyboardKeyCode"), "MapBuilder sets ProximityPrompt.KeyboardKeyCode");
ok(mapBuilder.includes("function MapBuilder.BuildFallback("), "MapBuilder has BuildFallback for last-resort camps");
ok(mapBuilder.includes("Map step '"), "MapBuilder reports the name of each failed build step");
ok(/local ok, err = pcall\(fn\)/.test(mapBuilder), "MapBuilder runs each build step in pcall");
ok(mapBuilder.includes("buildFallbackGround") && mapBuilder.includes("buildFallbackSpawn"), "MapBuilder has ground and spawn fallbacks");
ok(mapBuilder.indexOf("world.Parent = workspace") < mapBuilder.indexOf("step(\"Lighting\""), "MapBuilder attaches the world folder to Workspace before building");
ok(server.includes("prompt.KeyboardKeyCode"), "GameService sets ProximityPrompt.KeyboardKeyCode");
ok(bootstrap.includes("return MapBuilder.Build()") && bootstrap.includes("return MapBuilder.BuildFallback()"), "Bootstrap calls MapBuilder.Build and BuildFallback");
ok(/pcall\(function\(\)\s*\n\s*return MapBuilder\.Build\(\)/.test(bootstrap), "Bootstrap wraps MapBuilder.Build in pcall");
ok(bootstrap.includes("Game logic failed to start"), "Bootstrap reports GameService startup errors");
ok(core.includes("function buildMapInPlace("), "installer core defines buildMapInPlace");
const commandBootstrap = fs.readFileSync(path.join(root, "scripts/templates/command_bootstrap.lua"), "utf8");
const pluginBootstrap = fs.readFileSync(path.join(root, "scripts/templates/plugin_bootstrap.lua"), "utf8");
ok(commandBootstrap.includes("buildMapInPlace()"), "command-bar bootstrap builds the map on install");
ok(pluginBootstrap.includes("buildMapInPlace()"), "plugin bootstrap builds the map on install");

// 5c. Regression checks for the 2026-12 UI fix: no helpers attached to Instances.
const moduleTables = new Set(["UI", "Config", "MapBuilder", "CabinModel", "GameService"]);
for (const file of srcFiles) {
	const text = fs.readFileSync(file, "utf8");
	for (const m of text.matchAll(/^\s*function\s+([A-Za-z_][A-Za-z0-9_]*)\.([A-Za-z_][A-Za-z0-9_]*)\s*\(/gm)) {
		ok(moduleTables.has(m[1]), `function ${m[1]}.${m[2]} in ${path.relative(root, file)} is on a module table, not an Instance (Roblox Instances reject new members)`);
	}
}
const ui = fs.readFileSync(path.join(root, "src/ReplicatedStorage/Shared/UI.lua"), "utf8");
ok(!/\.SetBaseColor\s*=/.test(ui) && !/\.SetFraction\s*=/.test(ui), "UI.lua does not attach methods to Instances");
ok(ui.includes("function UI.SetBaseColor(") && ui.includes("function UI.SetEnabled(") && ui.includes("function UI.SetFraction(") && ui.includes("function UI.SetSlider("), "UI.lua exposes SetBaseColor, SetEnabled, SetFraction and SetSlider");
for (const [name, text] of [["MainMenu", menu], ["ClientMain", client]]) {
	ok(!/(?<!UI)\.SetBaseColor\s*\(/.test(text) && !/(?<!UI)\.SetEnabled\s*\(/.test(text) && !/(?<!UI)\.SetFraction\s*\(/.test(text), `${name} uses UI helper functions instead of Instance methods`);
}

// 6. First-person camera is forced in source.
ok(/StarterPlayer\.CameraMode\s*=\s*Enum\.CameraMode\.LockFirstPerson/.test(bootstrap), "Bootstrap forces LockFirstPerson");
ok(/CameraMode\s*=\s*Enum\.CameraMode\.LockFirstPerson/.test(server), "server forces LockFirstPerson on players");
ok(/CameraMode\s*=\s*Enum\.CameraMode\.LockFirstPerson/.test(menu), "menu returns to LockFirstPerson on Play");

console.log(`\n${checks} static checks, ${failures} failure(s).`);
process.exit(failures === 0 ? 0 : 1);
