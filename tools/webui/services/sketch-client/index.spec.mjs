import { WebSocketServer } from "ws";

import SketchClient from "./index.mjs";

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

const listen = (port = 0) => new Promise((resolve) => {
  const server = new WebSocketServer({ port }, () => resolve(server));
});

const closeServer = (server) => new Promise((resolve) => {
  server.clients.forEach((client) => client.terminate());
  server.close(resolve);
});

describe("SketchClient", () => {
  let server;
  let client;

  const makeClient = (port) => new SketchClient({
    url: `ws://127.0.0.1:${port}`,
    pingIntervalMs: 20,
    minReconnectMs: 20,
    maxReconnectMs: 40,
    log: () => {},
  });

  afterEach(async () => {
    client.stop();
    await closeServer(server);
  });

  it("connects, parses sketch messages and pings", async () => {
    server = await listen();
    const received = [];

    server.on("connection", (socket) => {
      socket.on("message", (data) => received.push(JSON.parse(data.toString())));
      socket.send(JSON.stringify({ type: "screenshot", data: "x" }));
      socket.send("not json");
    });

    client = makeClient(server.address().port);
    const messages = [];
    client.on("message", (message) => messages.push(message));
    client.start();

    await waitFor(() => client.connected && messages.length === 1);
    await waitFor(() => received.some((message) => message.command === "ping"));

    expect(messages).toEqual([{ type: "screenshot", data: "x" }]);
  });

  it("returns false instead of throwing when the sketch isn't there", async () => {
    server = await listen();
    client = makeClient(server.address().port);

    expect(client.send({ command: "x" })).toBe(false);
    expect(client.connected).toBe(false);
  });

  it("keeps retrying until the sketch starts, and again after it restarts", async () => {
    server = await listen();
    const { port } = server.address();
    await closeServer(server);

    client = makeClient(port);
    const events = [];
    client.on("open", () => events.push("open"));
    client.on("close", () => events.push("close"));
    client.start();

    await new Promise((resolve) => setTimeout(resolve, 100)); // the sketch isn't running yet
    expect(client.connected).toBe(false);

    server = await listen(port);
    await waitFor(() => client.connected);

    await closeServer(server);
    await waitFor(() => !client.connected);

    server = await listen(port);
    await waitFor(() => client.connected);

    expect(events).toEqual(["open", "close", "open"]);
  });
});
