import { EventEmitter } from "events";
import WebSocket from "ws";

const OPEN = 1;

/**
 * The webui's connection to the oavp sketch websocket.
 *
 * Connects (and reconnects with backoff, so the sketch can start or restart after the webui),
 * pings the sketch while connected, and emits:
 *   "open" / "close"   connection state changes
 *   "message"          each JSON message the sketch sends (parsed)
 *
 * `send` and `readyState` match the bits of the `ws` API the rest of the webui uses.
 */
export default class SketchClient extends EventEmitter {
  constructor({
    url,
    pingIntervalMs = 1000,
    minReconnectMs = 500,
    maxReconnectMs = 5000,
    redact = (value) => value,
    log = console.log,
  }) {
    super();

    this.getUrl = typeof url === "function" ? url : () => url; // evaluated per attempt (the token may appear later)
    this.redact = redact;
    this.pingIntervalMs = pingIntervalMs;
    this.minReconnectMs = minReconnectMs;
    this.maxReconnectMs = maxReconnectMs;
    this.log = log;

    this.socket = null;
    this.reconnectTimer = null;
    this.pingTimer = null;
    this.attempt = 0;
    this.stopped = true;
    this.loggedUnavailable = false;
  }

  get connected() {
    return this.socket !== null && this.socket.readyState === OPEN;
  }

  get readyState() {
    return this.socket ? this.socket.readyState : WebSocket.CLOSED;
  }

  start() {
    this.stopped = false;
    this.connect();
  }

  stop() {
    this.stopped = true;
    clearTimeout(this.reconnectTimer);
    clearInterval(this.pingTimer);

    if (this.socket) {
      this.socket.removeAllListeners();
      this.socket.on("error", () => {});
      this.socket.terminate();
      this.socket = null;
    }
  }

  // Returns false (instead of throwing) when the sketch isn't connected.
  send(data) {
    if (!this.connected) {
      this.log("[ oavp-webui:sketch ] Not sending, the sketch isn't connected.");
      return false;
    }

    this.socket.send(typeof data === "string" ? data : JSON.stringify(data));

    return true;
  }

  connect() {
    if (this.stopped) {
      return;
    }

    const url = this.getUrl();
    const socket = new WebSocket(url);

    this.socket = socket;

    socket.on("open", () => {
      this.attempt = 0;
      this.loggedUnavailable = false;
      this.log(`[ oavp-webui:sketch ] Connected to ${this.redact(url)}`);

      this.pingTimer = setInterval(() => this.send({ command: "ping" }), this.pingIntervalMs);
      this.emit("open");
    });

    socket.on("message", (data) => {
      try {
        this.emit("message", JSON.parse(data.toString()));
      } catch (error) {
        // Not JSON, ignore.
      }
    });

    socket.on("error", (error) => {
      // Reconnect attempts fail every few seconds while the sketch is down, only say so once.
      if (!this.loggedUnavailable) {
        this.loggedUnavailable = true;
        this.log(`[ oavp-webui:sketch ] Can't reach the sketch at ${this.redact(url)} (${error.code || error.message}), retrying...`);
      }
    });

    socket.on("close", () => {
      const wasConnected = this.pingTimer !== null;

      clearInterval(this.pingTimer);
      this.pingTimer = null;

      if (this.socket === socket) {
        this.socket = null;
      }

      if (wasConnected) {
        this.log("[ oavp-webui:sketch ] Connection closed.");
        this.emit("close");
      }

      this.scheduleReconnect();
    });
  }

  scheduleReconnect() {
    if (this.stopped) {
      return;
    }

    const delay = Math.min(this.minReconnectMs * 2 ** this.attempt, this.maxReconnectMs);

    this.attempt += 1;
    this.reconnectTimer = setTimeout(() => this.connect(), delay);
  }
}
