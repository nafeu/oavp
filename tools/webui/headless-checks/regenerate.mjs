// Headless check: hammer the sketch with the webui's "Regenerate" command and confirm it keeps drawing.
// Commands are fired without waiting for each other (like fast clicking), every one must get an ok result.
// usage: node headless-checks/regenerate.mjs [count=30] [intervalMs=250] [out.png]
import fs from "fs";
import { config, redactSketchUrl } from "../config.mjs";
import SketchClient from "../services/sketch-client/index.mjs";
import { emitGeneratedSketchToServer } from "../helpers.mjs";

const count = Number(process.argv[2] || 30);
const intervalMs = Number(process.argv[3] || 250);
const outPng = process.argv[4];

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl, log: () => {} });
let screenshots = 0;
let last = null;
let closed = false;

sketch.on("message", (message) => {
  if (message.type === "screenshot") {
    screenshots++;
    last = Buffer.from(message.data.replace(/^data:image\/png;base64,/, ""), "base64");
  }
});
sketch.on("close", () => { closed = true; console.log("socket closed (sketch went away?)"); });

const waitForConnection = () => new Promise((resolve) => {
  if (sketch.connected) return resolve();
  sketch.once("open", resolve);
});

sketch.start();
await waitForConnection();

const results = [];
for (let i = 0; i < count; i++) {
  results.push(
    emitGeneratedSketchToServer({ ws: sketch, options: { isFeelingLucky: true, conceptMaps: [] } })
      .then(() => "ok", (error) => `failed: ${error.message}`)
  );
  await new Promise((resolve) => setTimeout(resolve, intervalMs));
}

const outcomes = await Promise.all(results);
sketch.send({ command: "request-screenshot" });
await new Promise((resolve) => setTimeout(resolve, 3000));

const ok = outcomes.filter((outcome) => outcome === "ok").length;
const failures = outcomes.filter((outcome) => outcome !== "ok");
console.log(`sent ${count} regenerate commands: ${ok} ok results, ${failures.length} failed, ${screenshots} screenshots received`);
failures.slice(0, 3).forEach((failure) => console.log(`  ${failure}`));

if (closed || ok !== count || !last) { console.log("FAIL"); process.exit(2); }
if (outPng) { fs.writeFileSync(outPng, last); console.log(`saved ${outPng}`); }
process.exit(0);
