import http from "http";
import { EventEmitter } from "events";
import WebSocket from "ws";

import setupBrowserHub, { isAllowedOrigin } from "./index.mjs";

jest.setTimeout(10000);

const waitFor = async (predicate, timeoutMs = 3000) => {
  const started = Date.now();

  while (!predicate()) {
    if (Date.now() - started > timeoutMs) {
      throw new Error("timed out");
    }

    await new Promise((resolve) => setTimeout(resolve, 10));
  }
};

describe("isAllowedOrigin", () => {
  it("allows requests without an Origin (not a browser)", () => {
    expect(isAllowedOrigin({ origin: undefined, host: "localhost:3001" })).toBe(true);
  });

  it("allows the page's own origin, with or without TLS in front", () => {
    expect(isAllowedOrigin({ origin: "http://localhost:3001", host: "localhost:3001" })).toBe(true);
    expect(isAllowedOrigin({ origin: "https://oavp.nafeu.com", host: "oavp.nafeu.com" })).toBe(true);
  });

  it("rejects other websites and malformed origins", () => {
    expect(isAllowedOrigin({ origin: "https://evil.example", host: "localhost:3001" })).toBe(false);
    expect(isAllowedOrigin({ origin: "http://localhost:9999", host: "localhost:3001" })).toBe(false);
    expect(isAllowedOrigin({ origin: "not a url", host: "localhost:3001" })).toBe(false);
  });

  it("allows explicitly configured origins", () => {
    expect(isAllowedOrigin({
      origin: "https://other.example", host: "localhost:3001", allowedOrigins: ["https://other.example"],
    })).toBe(true);
  });
});

describe("browser hub", () => {
  let server;
  let hub;
  let sketch;
  let port;
  const clients = [];

  const connect = (options = {}, path = "/ws") => new Promise((resolve, reject) => {
    const client = new WebSocket(`ws://127.0.0.1:${port}${path}`, options);
    const messages = [];

    client.messages = messages;
    client.on("message", (data) => messages.push(JSON.parse(data.toString())));
    client.on("open", () => { clients.push(client); resolve(client); });
    client.on("error", reject);
    client.on("unexpected-response", (request, response) => reject(new Error(`HTTP ${response.statusCode}`)));
  });

  beforeEach(async () => {
    sketch = new EventEmitter();
    sketch.connected = true;
    sketch.send = jest.fn(() => sketch.connected);

    server = http.createServer();
    hub = setupBrowserHub({ server, sketch, log: () => {} });
    await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
    port = server.address().port;
  });

  afterEach(async () => {
    clients.splice(0).forEach((client) => client.terminate());
    hub.close();
    await new Promise((resolve) => server.close(resolve));
  });

  it("tells a new page the sketch status and asks the sketch for a screenshot", async () => {
    const client = await connect();

    await waitFor(() => client.messages.length >= 1);

    expect(client.messages[0]).toEqual({ type: "sketch-status", connected: true });
    expect(sketch.send).toHaveBeenCalledWith({ command: "request-screenshot" });
  });

  it("catches a late page up with the sketch's latest hello and state", async () => {
    sketch.lastEvents = {
      hello: { v: 1, type: "hello", data: { protocol: 1 } },
      state: { v: 1, type: "state", data: { objectCount: 5 } },
    };

    const client = await connect();

    await waitFor(() => client.messages.length >= 3);

    expect(client.messages.map((message) => message.type)).toEqual(["sketch-status", "hello", "state"]);
  });

  it("forwards browser commands to the sketch and ignores junk", async () => {
    const client = await connect();

    client.send(JSON.stringify({ command: "regenerate", seed: 4 }));
    client.send("not json");
    client.send(JSON.stringify({ nope: true }));
    client.send(JSON.stringify({ command: "export" })); // pages use /api/export
    await waitFor(() => sketch.send.mock.calls.some(([message]) => message.command === "regenerate"));

    const commands = sketch.send.mock.calls.map(([message]) => message.command);

    expect(commands).toEqual(["request-screenshot", "regenerate"]);
    expect(sketch.send).toHaveBeenCalledWith({ command: "regenerate", seed: 4 });
  });

  it("tells the page when a command couldn't be delivered", async () => {
    const client = await connect();

    await waitFor(() => client.messages.length >= 1);
    sketch.connected = false;
    client.send(JSON.stringify({ command: "regenerate" }));

    await waitFor(() => client.messages.length >= 2);

    expect(client.messages[1]).toEqual({ type: "sketch-status", connected: false });
  });

  it("relays sketch messages and status changes to every page", async () => {
    const first = await connect();
    const second = await connect();

    await waitFor(() => first.messages.length >= 1 && second.messages.length >= 1);

    sketch.emit("message", { type: "screenshot", data: "abc" });
    sketch.emit("message", { notTyped: true });
    sketch.emit("message", { type: "export", data: { image: "huge" } });
    sketch.emit("message", { type: "result", command: "export", ok: true, data: { image: "huge" } });
    sketch.emit("close");

    await waitFor(() => first.messages.length >= 3 && second.messages.length >= 3);

    expect(first.messages.slice(1)).toEqual([
      { type: "screenshot", data: "abc" },
      { type: "sketch-status", connected: false },
    ]);
    expect(second.messages.slice(1)).toEqual(first.messages.slice(1));
  });

  it("rejects cross-site pages and other paths", async () => {
    await expect(connect({ headers: { Origin: "https://evil.example" } })).rejects.toBeDefined();
    await expect(connect({}, "/other")).rejects.toBeDefined();
  });
});
