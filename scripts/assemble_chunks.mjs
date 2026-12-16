// One-time helper: joins temporary chunks for large files and removes the chunks folder.
// Runs in the GitHub Actions build before build_installers.mjs. Does nothing when chunks/ is absent.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const chunksDir = path.join(root, "chunks");
if (!fs.existsSync(chunksDir)) {
	console.log("No temporary chunks to assemble.");
	process.exit(0);
}

const groups = [
	{
		target: "src/StarterPlayerScripts/ClientMain.client.lua",
		chunks: ["chunks/cm_0.txt", "chunks/cm_1.txt", "chunks/cm_2.txt", "chunks/cm_3.txt"],
	},
];

const missing = [];
for (const group of groups) {
	for (const chunk of group.chunks) {
		if (!fs.existsSync(path.join(root, chunk))) missing.push(chunk);
	}
}
if (missing.length > 0) {
	console.error("Temporary chunks are not complete yet. Missing: " + missing.join(", "));
	process.exit(1);
}

for (const group of groups) {
	const text = group.chunks.map((chunk) => fs.readFileSync(path.join(root, chunk), "utf8")).join("");
	const target = path.join(root, group.target);
	fs.mkdirSync(path.dirname(target), { recursive: true });
	fs.writeFileSync(target, text);
	console.log(`Assembled ${group.target} (${text.split("\n").length - 1} lines, ${Buffer.byteLength(text)} bytes)`);
}
fs.rmSync(chunksDir, { recursive: true, force: true });
console.log("Removed temporary chunks folder.");
