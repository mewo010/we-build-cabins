// Builds the Studio plugin, the command-bar installer, the manifest and the .rbxmx models.
// Run: node scripts/build_installers.mjs
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const REPO = "mewo010/we-build-cabins";
const RAW = `https://raw.githubusercontent.com/${REPO}/main/`;
const srcRoot = path.join(root, "src");

function walk(dir) {
	const out = [];
	for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
		const p = path.join(dir, entry.name);
		if (entry.isDirectory()) out.push(...walk(p));
		else if (entry.name.endsWith(".lua")) out.push(p);
	}
	return out;
}

function classify(absPath) {
	const rel = path.relative(srcRoot, absPath).split(path.sep).join("/");
	const parts = rel.split("/");
	const service = parts[0];
	const file = parts[parts.length - 1];
	let className, name;
	if (service === "ReplicatedStorage" || service === "ServerScriptService") {
		if (file.endsWith(".server.lua")) {
			className = "Script";
			name = file.slice(0, -".server.lua".length);
		} else {
			className = "ModuleScript";
			name = file.slice(0, -".lua".length);
		}
	} else if (service === "StarterPlayerScripts" || service === "StarterGui") {
		className = "LocalScript";
		name = file.replace(/\.client\.lua$/, "").replace(/\.lua$/, "");
	} else {
		throw new Error(`Unsupported source folder: ${rel}`);
	}
	const parentParts = parts.slice(1, parts.length - 1);
	let mappedService = service;
	let mappedParent = parentParts;
	if (service === "StarterPlayerScripts") {
		mappedService = "StarterPlayer";
		mappedParent = ["StarterPlayerScripts"];
	}
	return {
		path: `src/${rel}`,
		service: mappedService,
		parent: mappedParent,
		className,
		name,
	};
}

const files = walk(srcRoot).sort().map((abs) => ({ ...classify(abs), source: fs.readFileSync(abs, "utf8") }));
files.sort((a, b) => a.path.localeCompare(b.path));

function luauString(value) {
	return JSON.stringify(value);
}

function longBracket(source) {
	let level = 2;
	while (source.includes("]" + "=".repeat(level) + "]")) level++;
	const eq = "=".repeat(level);
	return `[${eq}[\n${source}\n]${eq}]`;
}

function buildEmbedded() {
	const meta = files.map((f) => ({
		path: f.path,
		service: f.service,
		parent: f.parent,
		className: f.className,
		name: f.name,
	}));
	const metaLines = meta.map((m) => `\t{ path = ${luauString(m.path)}, service = ${luauString(m.service)}, parent = { ${m.parent.map(luauString).join(", ")} }, className = ${luauString(m.className)}, name = ${luauString(m.name)} },`);
	const sourceLines = files.map((f) => `\t[${luauString(f.path)}] = ${longBracket(f.source)},`);
	return {
		metaLua: `local EMBEDDED_FILES = {\n${metaLines.join("\n")}\n}`,
		sourceLua: `local EMBEDDED_SOURCES = {\n${sourceLines.join("\n")}\n}`,
		manifest: { repo: REPO, rawBase: RAW, files: meta.map((m) => m.path), entries: meta },
	};
}

function xmlEscape(text) {
	return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

function cdata(text) {
	if (text.includes("]]>")) throw new Error("Source contains ]]> and cannot be wrapped in CDATA");
	return `<![CDATA[${text}]]>`;
}

let refCounter = 1;
function nextRef() {
	return `RBX${refCounter++}`;
}

// Instance tree used for the game .rbxmx.
function buildGameTree(meta, sources) {
	const serviceMap = new Map();
	for (const m of meta) {
		if (!serviceMap.has(m.service)) serviceMap.set(m.service, []);
		serviceMap.get(m.service).push(m);
	}
	const order = ["ReplicatedStorage", "ServerScriptService", "StarterPlayer", "StarterGui"];
	const lines = [];
	lines.push(`<?xml version="1.0" encoding="utf-8"?>`);
	lines.push(`<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">`);
	lines.push(`  <External>null</External>`);
	lines.push(`  <External>nil</External>`);
	for (const service of order) {
		const items = serviceMap.get(service);
		if (!items) continue;
		const serviceRef = nextRef();
		lines.push(`  <Item class="${service}" referent="${serviceRef}">`);
		lines.push(`    <Properties>`);
		lines.push(`      <string name="Name">${xmlEscape(service)}</string>`);
		lines.push(`    </Properties>`);
		if (service === "StarterPlayer") {
			const spsRef = nextRef();
			lines.push(`    <Item class="StarterPlayerScripts" referent="${spsRef}">`);
			lines.push(`      <Properties>`);
			lines.push(`        <string name="Name">StarterPlayerScripts</string>`);
			lines.push(`      </Properties>`);
			for (const item of items) lines.push(scriptXml(item, sources, 6));
			lines.push(`    </Item>`);
		} else {
			// Group by parent folder path.
			const tree = { folders: new Map(), scripts: [] };
			for (const item of items) {
				let node = tree;
				for (const seg of item.parent) {
					if (!node.folders.has(seg)) node.folders.set(seg, { folders: new Map(), scripts: [] });
					node = node.folders.get(seg);
				}
				node.scripts.push(item);
			}
			const emit = (node, indent) => {
				for (const item of node.scripts) lines.push(scriptXml(item, sources, indent));
				for (const [folderName, child] of node.folders) {
					const ref = nextRef();
					lines.push(`${" ".repeat(indent)}<Item class="Folder" referent="${ref}">`);
					lines.push(`${" ".repeat(indent + 2)}<Properties>`);
					lines.push(`${" ".repeat(indent + 4)}<string name="Name">${xmlEscape(folderName)}</string>`);
					lines.push(`${" ".repeat(indent + 2)}</Properties>`);
					emit(child, indent + 2);
					lines.push(`${" ".repeat(indent)}</Item>`);
				}
			};
			emit(tree, 4);
		}
		lines.push(`  </Item>`);
	}
	lines.push(`</roblox>`);
	return lines.join("\n") + "\n";
}

function scriptXml(item, sources, indent) {
	const ref = nextRef();
	const pad = " ".repeat(indent);
	const source = sources[item.path];
	const lines = [];
	lines.push(`${pad}<Item class="${item.className}" referent="${ref}">`);
	lines.push(`${pad}  <Properties>`);
	lines.push(`${pad}    <string name="Name">${xmlEscape(item.name)}</string>`);
	lines.push(`${pad}    <ProtectedString name="Source">${cdata(source)}</ProtectedString>`);
	lines.push(`${pad}  </Properties>`);
	lines.push(`${pad}</Item>`);
	return lines.join("\n");
}

function buildScriptRbxmx(name, scriptClass, source) {
	const ref = nextRef();
	return [
		`<?xml version="1.0" encoding="utf-8"?>`,
		`<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">`,
		`  <External>null</External>`,
		`  <External>nil</External>`,
		`  <Item class="${scriptClass}" referent="${ref}">`,
		`    <Properties>`,
		`      <string name="Name">${xmlEscape(name)}</string>`,
		`      <ProtectedString name="Source">${cdata(source)}</ProtectedString>`,
		`      <bool name="Disabled">false</bool>`,
		`    </Properties>`,
		`  </Item>`,
		`</roblox>`,
	].join("\n") + "\n";
}

function main() {
	const embedded = buildEmbedded();
	const core = fs.readFileSync(path.join(root, "scripts/templates/installer_core.lua"), "utf8");
	const commandBootstrap = fs.readFileSync(path.join(root, "scripts/templates/command_bootstrap.lua"), "utf8");
	const pluginBootstrap = fs.readFileSync(path.join(root, "scripts/templates/plugin_bootstrap.lua"), "utf8");
	const dataBlock = `${embedded.metaLua}\n\n${embedded.sourceLua}\n`;

	const header = (mode) => `-- We Build Cabins installer (${mode}).\n-- Repository: https://github.com/${REPO}\n-- Generated by scripts/build_installers.mjs. Do not edit the generated files by hand.\n-- Source files: ${files.length}\n`;

	const commandLua = `${header("command bar")}\n${dataBlock}\n${core}\n${commandBootstrap}`;
	const pluginLua = `${header("Studio plugin")}\n${dataBlock}\n${core}\n${pluginBootstrap}`;

	const installDir = path.join(root, "install");
	const pluginDir = path.join(root, "plugin");
	fs.mkdirSync(installDir, { recursive: true });
	fs.mkdirSync(pluginDir, { recursive: true });

	fs.writeFileSync(path.join(installDir, "StudioInstall.lua"), commandLua);
	fs.writeFileSync(path.join(installDir, "manifest.json"), JSON.stringify(embedded.manifest, null, 2) + "\n");
	fs.writeFileSync(path.join(pluginDir, "WeBuildCabinsInstaller.lua"), pluginLua);

	const sourcesMap = Object.fromEntries(files.map((f) => [f.path, f.source]));
	fs.writeFileSync(path.join(installDir, "WeBuildCabins.rbxmx"), buildGameTree(embedded.manifest.entries, sourcesMap));
	fs.writeFileSync(path.join(pluginDir, "WeBuildCabinsInstaller.rbxmx"), buildScriptRbxmx("WeBuildCabinsInstaller", "Script", pluginLua));

	console.log(`Built installers from ${files.length} source files:`);
	for (const rel of [
		"install/StudioInstall.lua",
		"install/manifest.json",
		"install/WeBuildCabins.rbxmx",
		"plugin/WeBuildCabinsInstaller.lua",
		"plugin/WeBuildCabinsInstaller.rbxmx",
	]) {
		const stat = fs.statSync(path.join(root, rel));
		console.log(`  ${rel.padEnd(46)} ${String(stat.size).padStart(7)} bytes`);
	}
}

main();
