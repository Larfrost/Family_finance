import { mkdir, copyFile, rm } from "node:fs/promises";
import { resolve } from "node:path";

const root = process.cwd();
const out = resolve(root, "www");
const files = ["index.html", "sw.js", "app.webmanifest", "icon.svg"];

await rm(out, { recursive: true, force: true });
await mkdir(out, { recursive: true });
for (const file of files) {
  await copyFile(resolve(root, file), resolve(out, file));
}
console.log("Prepared " + files.length + " web assets in www/");
