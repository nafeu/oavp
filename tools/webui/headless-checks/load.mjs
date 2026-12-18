// Headless check: load a saved export into the running sketch using the commander's own helper and capture the result.
// usage: node headless-checks/load.mjs ../../exports/10_sketch.json <out.png>
import WebSocket from "ws";
import { config } from "../config.mjs";
import fs from "fs";
import { loadSketchDataObjectToServer } from "../helpers.mjs";

const [, , exportJson, outPng] = process.argv;
const sketchDataObject = JSON.parse(fs.readFileSync(exportJson, "utf8"));
const ws = new WebSocket(config.sketchUrl);
const started = Date.now();
let loadSentAt = null;
let last = null;

ws.on("open", () => {
  loadSentAt = Date.now();
  loadSketchDataObjectToServer({ ws, sketchDataObject });
  // The sketch queues a screenshot after a load; also ask explicitly once it has had time to draw.
  setTimeout(() => ws.send(JSON.stringify({ command: "request-screenshot" })), 4000);
  setTimeout(finish, 6000);
});
ws.on("message", (raw) => {
  try {
    const msg = JSON.parse(raw.toString());
    if (msg.type === "screenshot") {
      last = Buffer.from(msg.data.replace(/^data:image\/png;base64,/, ""), "base64");
      console.log(`screenshot at +${Date.now() - loadSentAt}ms after load command: ${last.length} bytes`);
    }
  } catch {}
});
ws.on("error", (e) => { console.log("ws error", e.message); process.exit(1); });

function finish() {
  if (!last) { console.log("NO SCREENSHOT RECEIVED"); process.exit(2); }
  fs.writeFileSync(outPng, last);
  console.log(`saved ${outPng} (${last.length} bytes)`);
  process.exit(0);
}
