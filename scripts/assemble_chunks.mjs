// One-time deploy helper: applies the compressed patch in chunks/deploy_*.txt to the
// source files, then removes the chunks folder. Runs in GitHub Actions before
// build_installers.mjs. Does nothing when chunks/ is absent.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import zlib from "node:zlib";
import crypto from "node:crypto";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const chunksDir = path.join(root, "chunks");
if (!fs.existsSync(chunksDir)) {
	console.log("No temporary chunks to assemble.");
	process.exit(0);
}
const parts = ["chunks/deploy_0.txt", "chunks/deploy_1.txt", "chunks/deploy_2.txt", "chunks/deploy_3.txt", "chunks/deploy_4.txt"];
const expected = "d66f2beb4826b3a739e6c86ad5a63ce5bece61a3a6004e39aa3c2a147257583d";
for (const part of parts) {
	if (!fs.existsSync(path.join(root, part))) {
		console.error("Temporary chunks are not complete yet. Missing: " + part);
		process.exit(1);
	}
}
const blob = parts.map((p) => fs.readFileSync(path.join(root, p), "utf8")).join("").replace(/[^A-Za-z0-9+/=]/g, "");
const gz = Buffer.from(blob, "base64");
const digest = crypto.createHash("sha256").update(gz).digest("hex");
if (digest !== expected) {
	console.error(`Chunk checksum mismatch: ${digest}`);
	process.exit(1);
}
const patch = zlib.gunzipSync(gz);
const patchFile = path.join(os.tmpdir(), "wbc-deploy.patch");
fs.writeFileSync(patchFile, patch);
execFileSync("git", ["apply", "--whitespace=nowarn", "-p1", patchFile], { cwd: root, stdio: "inherit" });
fs.rmSync(chunksDir, { recursive: true, force: true });
console.log("Deploy patch applied. Removed temporary chunks folder.");
