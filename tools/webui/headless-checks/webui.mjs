// Headless check: drive the sketch through a *running webui* the way the browser does.
//   1. open the browser websocket (/ws), expect sketch-status, hello, state and a screenshot
//   2. press "Regenerate" through POST /api/command, expect a new screenshot on /ws
//   3. send a socket command (request-screenshot) over /ws, expect another screenshot
//   4. Dump Prefab (POST /api/prefab-dump): presets come back, pages get preset-builder-result, GET /api/preset-dump
//      returns the prefab editor text; and the Sandbox (POST /api/sandbox): a concept map becomes objects, a broken
//      one is a 400
//   5. with OAVP_EXPORTS_DIR set (to a scratch directory the webui was started with): POST /api/export, expect the
//      saved json and picture, an `export-saved` message, and the sketch listed in the viewer
// usage: node headless-checks/webui.mjs [out.png]      (webui and the sketch must already be running)
import WebSocket from "ws";
import fs from "fs";
import { config } from "../config.mjs";

const outPng = process.argv[2];
const base = `${config.host}:${config.port}`;
const ui = new WebSocket(`ws://${base}/ws`);
const screenshots = [];
let status = null;
const seen = [];

const waitFor = (predicate, label, timeoutMs = 20000) => new Promise((resolve, reject) => {
  const started = Date.now();
  const timer = setInterval(() => {
    if (predicate()) { clearInterval(timer); resolve(); }
    else if (Date.now() - started > timeoutMs) { clearInterval(timer); reject(new Error(`timed out waiting for ${label}`)); }
  }, 50);
});

ui.on("message", (raw) => {
  const message = JSON.parse(raw.toString());
  seen.push(message);
  if (message.type === "sketch-status") status = message.connected;
  if (message.type === "screenshot") screenshots.push(Buffer.from(message.data.replace(/^data:image\/png;base64,/, ""), "base64"));
});
ui.on("error", (error) => { console.log("ws error", error.message); process.exit(1); });

try {
  await waitFor(() => ui.readyState === WebSocket.OPEN, "the browser websocket");
  await waitFor(() => status === true, "sketch-status connected");
  await waitFor(() => screenshots.length >= 1, "the screenshot sent on connect");
  console.log(`ok  connect: sketch-status connected, first screenshot ${screenshots[0].length} bytes`);

  await waitFor(() => seen.some((m) => m.type === "hello") && seen.some((m) => m.type === "state"), "hello and state for a page that connected");
  console.log(`ok  hello + state delivered to the page (protocol ${seen.find((m) => m.type === "hello").data.protocol})`);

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

  // A command with an id gets a result with the same id (what the page's own commands now do).
  ui.send(JSON.stringify({ command: "get-state", id: "page-1" }));
  await waitFor(() => seen.some((m) => m.type === "result" && m.id === "page-1" && m.ok), "the result for the page's command");
  console.log("ok  result for a page command carries its id");

  const post = async (url, body) => {
    const response = await fetch(`http://${base}${url}`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body || {}),
    });

    return { status: response.status, body: await response.json() };
  };

  const dump = await post("/api/prefab-dump");
  if (dump.body.status !== "success" || dump.body.presets.length === 0) throw new Error(`prefab dump failed: ${JSON.stringify(dump)}`);
  await waitFor(() => seen.some((m) => m.command === "preset-builder-result"), "preset-builder-result");
  const prefabText = (await (await fetch(`http://${base}/api/preset-dump`)).json()).content;
  if (!prefabText.startsWith("#{prefab_name}\n[{prefab_name}_a]")) throw new Error(`unexpected prefab text: ${prefabText.slice(0, 80)}`);
  console.log(`ok  prefab dump: ${dump.body.presets.length} presets, e.g. ${dump.body.presets[0].slice(0, 70)}`);

  const sandboxMap = "#sandbox\n[beam]&[beam]\n#beam\nLine_beam_nofill|x:[beam_x];z:-99999;w:300000.0;zr:5;\n#beam_x\nrand(-20000, 20000)\n";
  const beforeSandbox = screenshots.length;
  const sandbox = await post("/api/sandbox", { conceptMap: sandboxMap });
  if (sandbox.body.status !== "success" || sandbox.body.data.length !== 2) throw new Error(`sandbox failed: ${JSON.stringify(sandbox)}`);
  await waitFor(() => screenshots.length > beforeSandbox, "a screenshot after the sandbox ran");
  const broken = await post("/api/sandbox", { conceptMap: "#sandbox\n[missing]\n" });
  if (broken.status !== 400) throw new Error(`a broken concept map should be a 400, got ${broken.status}`);
  console.log("ok  sandbox: concept map became 2 objects, broken map rejected with 400");

  if (process.env.OAVP_EXPORTS_DIR) {
    const exportResponse = await fetch(`http://${base}/api/export`, { method: "POST" });
    const saved = await exportResponse.json();
    if (saved.status !== "success") throw new Error(`export failed: ${JSON.stringify(saved)}`);

    await waitFor(() => seen.some((m) => m.type === "export-saved" && m.id === saved.id), "the export-saved message");
    if (seen.some((m) => m.type === "export" || m.command === "export")) throw new Error("the export payload reached the page");

    const picture = await fetch(`http://${base}/${saved.id}.png`);
    if (picture.status !== 200 || !String(picture.headers.get("content-type")).includes("image/png")) throw new Error("the saved picture isn't served");

    const sketchJson = await (await fetch(`http://${base}/${saved.id}.json`)).json();
    if (!Array.isArray(sketchJson.objects) || sketchJson.objects.length === 0) throw new Error("the saved sketch has no objects");

    const viewer = await (await fetch(`http://${base}/viewer`)).text();
    if (!viewer.includes(saved.id)) throw new Error("the viewer doesn't list the saved sketch");

    console.log(`ok  export: saved ${saved.id} (${sketchJson.objects.length} objects), picture served, viewer lists it, pages got export-saved only`);
  }

  if (outPng) { fs.writeFileSync(outPng, screenshots[screenshots.length - 1]); console.log(`saved ${outPng}`); }
  process.exit(0);
} catch (error) {
  console.log(`FAIL ${error.message}`);
  process.exit(2);
}
