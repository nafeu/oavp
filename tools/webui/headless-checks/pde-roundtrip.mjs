// Checks that the Processing source generated from each saved sketch's json matches the old export .txt.
// usage: node headless-checks/pde-roundtrip.mjs [exports-dir]
import fs from "fs";
import path from "path";

import { sketchDataObjectToPde } from "../services/sketch-data/pde.mjs";
import { buildSketchDataObject } from "../services/filewatch-event-handlers/helpers.mjs";

const dir = process.argv[2] || "../../exports";

// Numbers are compared by value (1.0E-4 and 0.0001 are the same number).
const normalize = (text) => text
  .split("\n")
  .filter((line) => line.trim() !== "" && !line.startsWith("//GENOBJ:"))
  .map((line) => line.replace(/-?\d+(\.\d+)?([eE]-?\d+)?/g, (number) => String(Number(number))))
  .join("\n");

let failures = 0;
let checked = 0;

for (const file of fs.readdirSync(dir).filter((name) => name.endsWith(".txt")).sort()) {
  const id = path.parse(file).name;
  const jsonFile = path.join(dir, `${id}.json`);
  const text = fs.readFileSync(path.join(dir, file), "utf8");
  const fromText = buildSketchDataObject(text);
  const json = fs.existsSync(jsonFile) ? JSON.parse(fs.readFileSync(jsonFile, "utf8")) : fromText;

  const expected = normalize(text);
  const actual = normalize(sketchDataObjectToPde(json));

  checked += 1;

  if (expected === actual) {
    continue;
  }

  failures += 1;
  const expectedLines = expected.split("\n");
  const actualLines = actual.split("\n");
  const index = expectedLines.findIndex((line, i) => line !== actualLines[i]);

  console.log(`MISMATCH ${id} at line ${index + 1}`);
  console.log(`  txt : ${expectedLines[index]?.slice(0, 200)}`);
  console.log(`  json: ${actualLines[index]?.slice(0, 200)}`);
}

console.log(`${checked - failures}/${checked} exports regenerate identically`);
process.exit(failures ? 1 : 0);
