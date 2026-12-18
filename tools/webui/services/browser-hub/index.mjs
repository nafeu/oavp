import WebSocket, { WebSocketServer } from "ws";

const HEARTBEAT_INTERVAL_MS = 30000;
const MAX_PAYLOAD_BYTES = 10 * 1024 * 1024;

// Exports carry the whole scene and a full size picture. The webui saves them (see /api/export); pages are only
// told that one was saved, so they neither receive nor send the payload.
const isExportMessage = (message) => message.type === "export" || message.command === "export";

// A page may only open the websocket from its own origin (or an explicitly allowed one). Without this any
// website you visit could connect to ws://localhost and drive the sketch (websockets ignore CORS).
export const isAllowedOrigin = ({ origin, host, allowedOrigins = [] }) => {
  if (!origin) {
    return true; // not a browser (scripts, tests)
  }

  if (allowedOrigins.includes(origin)) {
    return true;
  }

  try {
    return new URL(origin).host === host;
  } catch (error) {
    return false;
  }
};

/**
 * The single websocket browsers use (`/ws`, same origin as the page).
 *
 *   browser -> webui   JSON commands (`{ command, ... }`), forwarded to the sketch
 *   webui -> browser   everything the sketch sends (screenshots...) plus `{ type: "sketch-status", connected }`
 *
 * With a supervisor (see services/supervisor), pages also get `{ type: "supervisor-status", state, message }` and can
 * send `{ command: "wake" }` / `{ command: "sleep" }`, which are for the webui and never reach the sketch.
 */
const setupBrowserHub = ({ server, sketch, supervisor = null, allowedOrigins = [], log = console.log }) => {
  const wss = new WebSocketServer({ noServer: true, maxPayload: MAX_PAYLOAD_BYTES });

  server.on("upgrade", (request, socket, head) => {
    let pathname = "";

    try {
      pathname = new URL(request.url, "http://localhost").pathname;
    } catch (error) {
      // fall through, rejected below
    }

    if (pathname !== "/ws") {
      socket.destroy();
      return;
    }

    if (!isAllowedOrigin({ origin: request.headers.origin, host: request.headers.host, allowedOrigins })) {
      log(`[ oavp-webui:browser ] Rejected websocket from origin ${request.headers.origin}`);
      socket.write("HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n");
      socket.destroy();
      return;
    }

    wss.handleUpgrade(request, socket, head, (client) => wss.emit("connection", client, request));
  });

  const broadcast = (message) => {
    const text = typeof message === "string" ? message : JSON.stringify(message);

    wss.clients.forEach((client) => {
      if (client.readyState === WebSocket.OPEN) {
        client.send(text);
      }
    });
  };

  const sendStatus = (client) => {
    client.send(JSON.stringify({ type: "sketch-status", connected: sketch.connected }));
  };

  const sendSupervisorStatus = (client) => {
    if (supervisor) {
      client.send(JSON.stringify({ type: "supervisor-status", ...supervisor.status }));
    }
  };

  supervisor?.on("status", (status) => broadcast({ type: "supervisor-status", ...status }));

  wss.on("connection", (client) => {
    log("[ oavp-webui:browser ] Client connected");
    client.isAlive = true;
    client.on("pong", () => { client.isAlive = true; });

    sendSupervisorStatus(client);
    sendStatus(client);

    // Catch a page that connects late up with what the sketch said when it connected, and what state it is in.
    Object.values(sketch.lastEvents || {}).forEach((event) => client.send(JSON.stringify(event)));

    // A new page wants a picture straight away.
    if (sketch.connected) {
      sketch.send({ command: "request-screenshot" });
    }

    client.on("message", (data) => {
      let message;

      try {
        message = JSON.parse(data.toString());
      } catch (error) {
        return;
      }

      if (!message || typeof message.command !== "string" || isExportMessage(message)) {
        return;
      }

      if (message.command === "wake" || message.command === "sleep") {
        if (supervisor) {
          (message.command === "wake" ? supervisor.wake() : supervisor.sleep("Put to sleep from the page.")).catch(() => {});
        }

        return;
      }

      if (!sketch.send(message)) {
        sendStatus(client);
      }
    });

    client.on("close", () => log("[ oavp-webui:browser ] Client disconnected"));
  });

  sketch.on("open", () => {
    broadcast({ type: "sketch-status", connected: true });
    sketch.send({ command: "request-screenshot" });
  });

  sketch.on("close", () => broadcast({ type: "sketch-status", connected: false }));

  sketch.on("message", (message) => {
    if (message && typeof message.type === "string" && !isExportMessage(message)) {
      broadcast(message);
    }
  });

  // Keeps idle connections alive through proxies (Cloudflare drops silent websockets) and reaps dead ones.
  const heartbeat = setInterval(() => {
    wss.clients.forEach((client) => {
      if (!client.isAlive) {
        client.terminate();
        return;
      }

      client.isAlive = false;
      client.ping();
    });
  }, HEARTBEAT_INTERVAL_MS);

  const close = () => {
    clearInterval(heartbeat);
    wss.clients.forEach((client) => client.terminate());
    wss.close();
  };

  return { broadcast, close, wss };
};

export default setupBrowserHub;
