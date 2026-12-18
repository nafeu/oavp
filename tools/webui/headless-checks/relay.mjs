// Headless check: run the commander services (all of index.mjs except the native webview window) and verify a
// screenshot requested from the sketch is relayed to a client on the commander socket (3002).
// usage: node headless-checks/relay.mjs <out.png>
import WebSocket, { WebSocketServer } from "ws";
import fs from "fs";
import { COMMANDER_WEBSOCKET_SERVER_PORT, SKETCH_WEBSOCKET_SERVER_URL } from "../constants.mjs";
import setupExpressServer from "../services/express-server/index.mjs";
import setupSketchSocketConnection from "../services/sketch-socket-connection/index.mjs";
import setupWebsocketServer from "../services/websocket-server/index.mjs";

const sketchWs = new WebSocket(SKETCH_WEBSOCKET_SERVER_URL);
const wsServer = new WebSocketServer({ port: COMMANDER_WEBSOCKET_SERVER_PORT });
const wsClients = new Set();

setupExpressServer(sketchWs);
setupSketchSocketConnection(sketchWs, wsServer);
setupWebsocketServer({ wsServer, wsClients });

const timer = setTimeout(() => { console.log("TIMEOUT: no screenshot relayed through the commander"); process.exit(2); }, 20000);

// "Browser" side
const ui = new WebSocket(`ws://localhost:${COMMANDER_WEBSOCKET_SERVER_PORT}`);
ui.on("message", (raw) => {
  const msg = JSON.parse(raw.toString());
  if (msg.type === "screenshot") {
    const png = Buffer.from(msg.data.replace(/^data:image\/png;base64,/, ""), "base64");
    fs.writeFileSync(process.argv[2], png);
    console.log(`RELAYED: screenshot received on commander socket :${COMMANDER_WEBSOCKET_SERVER_PORT}, ${png.length} bytes`);
    clearTimeout(timer);
    process.exit(0);
  }
});
ui.on("open", () => {
  const direct = new WebSocket(SKETCH_WEBSOCKET_SERVER_URL); // what main.js does on the sketch socket
  direct.on("open", () => direct.send(JSON.stringify({ command: "request-screenshot" })));
});
