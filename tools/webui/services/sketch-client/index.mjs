import { EventEmitter } from "events";
import { randomUUID } from "crypto";
import WebSocket from "ws";

const OPEN = 1;

/**
 * The webui's connection to the oavp sketch websocket.
 *
 * Connects (and reconnects with backoff, so the sketch can start or restart after the webui),
 * pings the sketch while connected, and emits:
 *   "open" / "close"   connection state changes
 *   "message"          each JSON message the sketch sends (parsed), except pongs and the results of `request`s
 *
 * `request(message)` sends a command with an id and resolves when the sketch reports it has applied it (the sketch
 * answers `{ type: "result", id, ok, data | error }`), so callers can wait for "done" instead of guessing.
 * The latest `hello` and `state` events are kept in `lastEvents` for pages that connect later.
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
    requestTimeoutMs = 30000,
    livenessTimeoutMs = 10000,
    log = console.log,
  }) {
    super();

    this.getUrl = typeof url === "function" ? url : () => url; // evaluated per attempt (the token may appear later)
    this.redact = redact;
    this.requestTimeoutMs = requestTimeoutMs;
    this.livenessTimeoutMs = livenessTimeoutMs;
    this.pingIntervalMs = pingIntervalMs;
    this.minReconnectMs = minReconnectMs;
    this.maxReconnectMs = maxReconnectMs;
    this.log = log;

    this.socket = null;
    this.reconnectTimer = null;
    this.pingTimer = null;
    this.livenessTimer = null;
    this.lastMessageAt = 0;
    this.supportsPong = false;
    this.pending = new Map();
    this.lastEvents = {};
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
    clearInterval(this.livenessTimer);
    this.rejectPending("The webui is shutting down.");

    if (this.socket) {
      this.socket.removeAllListeners();
      this.socket.on("error", () => {});
      this.socket.terminate();
      this.socket = null;
    }
  }

  // Sends `message` (an object with a `command`) and resolves with the result's `data` once the sketch has
  // applied it. Rejects if the sketch isn't connected, reports an error, doesn't answer in time or disconnects.
  request(message, { timeoutMs = this.requestTimeoutMs } = {}) {
    return new Promise((resolve, reject) => {
      if (!this.connected) {
        reject(new Error("The sketch isn't connected."));
        return;
      }

      const id = randomUUID();
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`The sketch didn't answer "${message.command}" within ${timeoutMs} ms.`));
      }, timeoutMs);

      this.pending.set(id, { resolve, reject, timer, command: message.command });
      this.socket.send(JSON.stringify({ ...message, id }));
    });
  }

  rejectPending(reason) {
    this.pending.forEach(({ reject, timer }) => {
      clearTimeout(timer);
      reject(new Error(reason));
    });
    this.pending.clear();
  }

  handleMessage(message) {
    this.lastMessageAt = Date.now();

    if (message.type === "pong") {
      this.supportsPong = true;
      return;
    }

    if (message.type === "result" && this.pending.has(message.id)) {
      const { resolve, reject, timer, command } = this.pending.get(message.id);

      this.pending.delete(message.id);
      clearTimeout(timer);

      if (message.ok) {
        resolve(message.data || {});
      } else {
        reject(new Error(message.error || `The sketch couldn't run "${command}".`));
      }

      return;
    }

    if (message.type === "hello" || message.type === "state") {
      this.lastEvents[message.type] = message;
    }

    this.emit("message", message);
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

      // A sketch that answers pings (it should) but then goes quiet is dead (e.g. a stalled VM), reconnect.
      this.lastMessageAt = Date.now();
      this.supportsPong = false;
      this.livenessTimer = setInterval(() => {
        if (this.supportsPong && Date.now() - this.lastMessageAt > this.livenessTimeoutMs) {
          this.log("[ oavp-webui:sketch ] The sketch stopped answering, reconnecting...");
          socket.terminate();
        }
      }, Math.max(50, Math.floor(this.livenessTimeoutMs / 4)));

      // The sketch can't tell when someone connects (see src/protocol.pde), so say hello: it answers with its
      // `hello` and `state` events.
      this.send({ command: "hello" });

      this.emit("open");
    });

    socket.on("message", (data) => {
      let message;

      try {
        message = JSON.parse(data.toString());
      } catch (error) {
        return; // Not JSON, ignore.
      }

      if (message && typeof message === "object") {
        this.handleMessage(message);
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
      clearInterval(this.livenessTimer);
      this.pingTimer = null;
      this.lastEvents = {};
      this.rejectPending("The sketch disconnected.");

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
