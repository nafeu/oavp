// One-off: converts saved sketches that only exist in the old format (exports/<n>_sketch.txt) into <n>_sketch.json.
// The json is the only format the webui reads. Existing json files are never touched.
// usage: node scripts/migrate-exports.mjs [exports-dir]
import fs from "fs";
import path from "path";

import { buildSketchDataObject } from "../services/sketch-data/legacy-text.mjs";

const dir = process.argv[2] || "../../exports";
let converted = 0;

for (const file of fs.readdirSync(dir).filter((name) => name.endsWith(".txt"))) {
  const jsonFile = path.join(dir, `${path.parse(file).name}.json`);

  if (fs.existsSync(jsonFile)) {
    continue;
  }

  fs.writeFileSync(jsonFile, JSON.stringify(buildSketchDataObject(fs.readFileSync(path.join(dir, file), "utf8")), null, 2));
  converted += 1;
  console.log(`converted ${file}`);
}

console.log(`${converted} sketches converted, nothing else changed.`);
