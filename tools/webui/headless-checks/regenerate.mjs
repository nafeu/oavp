// Headless check: hammer the sketch with the commander's "Regenerate" command and confirm it keeps drawing.
// usage: node headless-checks/regenerate.mjs [count=30] [intervalMs=250] [out.png]
import WebSocket from "ws";
import { config } from "../config.mjs";
import fs from "fs";
import { emitGeneratedSketchToServer } from "../helpers.mjs";

const count = Number(process.argv[2] || 30);
const intervalMs = Number(process.argv[3] || 250);
const outPng = process.argv[4];
const ws = new WebSocket(config.sketchUrl);
let screenshots = 0;
let last = null;
let sent = 0;

ws.on("open", () => {
  const timer = setInterval(() => {
    emitGeneratedSketchToServer({ ws, options: { isFeelingLucky: true, conceptMaps: [] } });
    if (++sent >= count) {
      clearInterval(timer);
      setTimeout(() => ws.send(JSON.stringify({ command: "request-screenshot" })), 3000);
      setTimeout(finish, 6000);
    }
  }, intervalMs);
});
ws.on("message", (raw) => {
  try {
    const msg = JSON.parse(raw.toString());
    if (msg.type === "screenshot") {
      screenshots++;
      last = Buffer.from(msg.data.replace(/^data:image\/png;base64,/, ""), "base64");
    }
  } catch {}
});
ws.on("close", () => { console.log("socket closed (sketch went away?)"); });
ws.on("error", (e) => { console.log("ws error", e.message); process.exit(1); });

function finish() {
  console.log(`sent ${sent} regenerate commands, received ${screenshots} screenshots`);
  if (!last) { console.log("NO SCREENSHOT RECEIVED"); process.exit(2); }
  if (outPng) { fs.writeFileSync(outPng, last); console.log(`saved ${outPng}`); }
  process.exit(0);
}
