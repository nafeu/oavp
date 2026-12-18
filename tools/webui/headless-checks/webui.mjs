// Headless check: drive the sketch through a *running webui* the way the browser does.
//   1. open the browser websocket (/ws), expect sketch-status + a screenshot
//   2. press "Regenerate" through POST /api/command, expect a new screenshot on /ws
//   3. send a socket command (request-screenshot) over /ws, expect another screenshot
// usage: node headless-checks/webui.mjs [out.png]      (webui and the sketch must already be running)
import WebSocket from "ws";
import fs from "fs";
import { config } from "../config.mjs";

const outPng = process.argv[2];
const base = `${config.host}:${config.port}`;
const ui = new WebSocket(`ws://${base}/ws`);
const screenshots = [];
let status = null;

const waitFor = (predicate, label, timeoutMs = 20000) => new Promise((resolve, reject) => {
  const started = Date.now();
  const timer = setInterval(() => {
    if (predicate()) { clearInterval(timer); resolve(); }
    else if (Date.now() - started > timeoutMs) { clearInterval(timer); reject(new Error(`timed out waiting for ${label}`)); }
  }, 50);
});

ui.on("message", (raw) => {
  const message = JSON.parse(raw.toString());
  if (message.type === "sketch-status") status = message.connected;
  if (message.type === "screenshot") screenshots.push(Buffer.from(message.data.replace(/^data:image\/png;base64,/, ""), "base64"));
});
ui.on("error", (error) => { console.log("ws error", error.message); process.exit(1); });

try {
  await waitFor(() => ui.readyState === WebSocket.OPEN, "the browser websocket");
  await waitFor(() => status === true, "sketch-status connected");
  await waitFor(() => screenshots.length >= 1, "the screenshot sent on connect");
  console.log(`ok  connect: sketch-status connected, first screenshot ${screenshots[0].length} bytes`);

  const before = screenshots.length;
  const response = await fetch(`http://${base}/api/command`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ command: "regenerate", conceptMaps: [] }),
  });
  const body = await response.json();
  if (body.status !== "success") throw new Error(`regenerate failed: ${JSON.stringify(body)}`);
  await waitFor(() => screenshots.length > before, "a screenshot after Regenerate");
  console.log(`ok  regenerate: HTTP ${response.status}, new screenshot ${screenshots[screenshots.length - 1].length} bytes`);

  const beforeSocket = screenshots.length;
  ui.send(JSON.stringify({ command: "request-screenshot" }));
  await waitFor(() => screenshots.length > beforeSocket, "a screenshot after a socket command");
  console.log("ok  socket command: request-screenshot forwarded to the sketch");

  if (outPng) { fs.writeFileSync(outPng, screenshots[screenshots.length - 1]); console.log(`saved ${outPng}`); }
  process.exit(0);
} catch (error) {
  console.log(`FAIL ${error.message}`);
  process.exit(2);
}
