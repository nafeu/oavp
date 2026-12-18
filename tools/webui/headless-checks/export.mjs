// Headless check: load saved sketches into the running sketch, export them back and compare with the originals.
// Exports are saved into a temporary directory, never into exports/.
// usage: node headless-checks/export.mjs [exports-dir] [id ...]    (default: every sketch in the directory)
import fs from "fs";
import os from "os";
import path from "path";

import { config, redactSketchUrl } from "../config.mjs";
import SketchClient from "../services/sketch-client/index.mjs";
import ExportStore from "../services/export-store/index.mjs";
import { requestExport } from "../services/export-store/export-sketch.mjs";
import { loadSketchDataObjectToServer } from "../helpers.mjs";

const [, , dirArg = "../../exports", ...ids] = process.argv;
const originals = fs.readdirSync(dirArg)
  .filter((file) => file.endsWith(".json"))
  .map((file) => path.parse(file).name)
  .filter((id) => ids.length === 0 || ids.includes(id))
  .sort((a, b) => parseInt(a) - parseInt(b));

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl, log: () => {} });
const store = new ExportStore({ dir: fs.mkdtempSync(path.join(os.tmpdir(), "oavp-export-check-")), log: () => {} });

sketch.start();

for (let waited = 0; !sketch.connected; waited += 200) {
  if (waited > 20000) {
    console.log("FAIL the sketch didn't connect");
    process.exit(1);
  }

  await sleep(200);
}

const compare = (original, exported) => {
  const problems = [];

  if (original.seed !== exported.seed) problems.push(`seed ${original.seed} -> ${exported.seed}`);

  for (const key of Object.keys(original.colors)) {
    if (original.colors[key].int !== exported.colors[key].int) {
      problems.push(`color ${key} ${original.colors[key].int} -> ${exported.colors[key].int}`);
    }
  }

  const byName = (objects) => Object.fromEntries(objects.map((object) => [object.name, object]));
  const before = byName(original.objects);
  const after = byName(exported.objects);

  if (Object.keys(before).length !== Object.keys(after).length) {
    problems.push(`${Object.keys(before).length} objects -> ${Object.keys(after).length}`);
  }

  for (const [name, object] of Object.entries(before)) {
    const other = after[name];

    if (!other) {
      problems.push(`missing object ${name}`);
      continue;
    }

    if (other.shape !== object.shape) problems.push(`${name} shape ${object.shape} -> ${other.shape}`);

    const values = Object.fromEntries(other.properties.map(({ property, value }) => [property, value]));

    for (const { property, value } of object.properties) {
      // The camera isn't drawn; load skips default values, so it keeps the sketch's own 100x100 instead of 0x0.
      if (name === "camera" && (property === "w" || property === "h")) continue;

      // The background is a blank shape: its stroke and fill are never drawn (older saves kept other values).
      if (name === "background" && (property === "strokeColor" || property === "fillColor")) continue;

      const got = values[property];
      const same = typeof value === "number" ? Math.abs(value - got) < 1e-3 : value === got;

      if (!same) problems.push(`${name}.${property} ${value} -> ${got}`);
    }
  }

  return problems;
};

let failed = 0;

for (const id of originals) {
  const original = JSON.parse(fs.readFileSync(path.join(dirArg, `${id}.json`), "utf8"));

  try {
    await loadSketchDataObjectToServer({ ws: sketch, sketchDataObject: original });
    await sleep(500); // the load is applied on the draw thread; give it a couple of frames

    const { id: savedId, sketchDataObject } = await requestExport({ sketch, store, generatorObject: original.generatorObject });
    const problems = compare(original, sketchDataObject);
    const png = fs.statSync(path.join(store.dir, `${savedId}.png`)).size;

    if (problems.length) {
      failed += 1;
      console.log(`DIFF ${id}: ${problems.slice(0, 8).join("; ")}${problems.length > 8 ? ` (+${problems.length - 8} more)` : ""}`);
    } else {
      console.log(`ok   ${id} (${sketchDataObject.objects.length} objects, picture ${png} bytes)`);
    }
  } catch (error) {
    failed += 1;
    console.log(`FAIL ${id}: ${error.message}`);
  }
}

console.log(`${originals.length - failed}/${originals.length} sketches survive load -> export unchanged`);
sketch.stop();
fs.rmSync(store.dir, { recursive: true, force: true });
process.exit(failed ? 1 : 0);
