// Headless check: does a screenshot request reach the sketch (e.g. the oavp-headless container) and come back?
// usage: node headless-checks/screenshot.mjs <out.png>
import WebSocket from "ws";
import { config } from "../config.mjs";
import fs from "fs";

const started = Date.now();
const ws = new WebSocket(config.sketchUrl);
const timer = setTimeout(() => { console.log("TIMEOUT waiting for screenshot"); process.exit(2); }, 20000);

ws.on("open", () => {
  console.log(`socket open after ${Date.now() - started}ms, requesting screenshot`);
  ws.send(JSON.stringify({ command: "request-screenshot" }));
});
ws.on("message", (raw) => {
  let msg;
  try { msg = JSON.parse(raw.toString()); } catch { return; }
  if (msg.type === "screenshot") {
    const png = Buffer.from(msg.data.replace(/^data:image\/png;base64,/, ""), "base64");
    fs.writeFileSync(process.argv[2], png);
    console.log(`screenshot received after ${Date.now() - started}ms: ${png.length} bytes, PNG header ok: ${png.subarray(1, 4).toString() === "PNG"}`);
    clearTimeout(timer); ws.close(); process.exit(0);
  }
});
ws.on("error", (e) => { console.log("ws error", e.message); process.exit(1); });
