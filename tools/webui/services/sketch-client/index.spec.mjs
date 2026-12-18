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

  it("says hello when it connects, so the sketch announces itself", async () => {
    server = await listen();
    const received = [];

    server.on("connection", (socket) => {
      socket.on("message", (data) => received.push(JSON.parse(data.toString())));
    });

    client = makeClient(server.address().port);
    client.start();

    await waitFor(() => received.length > 0);

    expect(received[0]).toEqual({ command: "hello" });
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

  describe("request", () => {
    const answerWith = (reply) => {
      server.on("connection", (socket) => {
        socket.on("message", (data) => {
          const message = JSON.parse(data.toString());

          if (message.command !== "ping" && message.command !== "hello") {
            reply(socket, message);
          }
        });
      });
    };

    it("sends a command with an id and resolves with the result's data", async () => {
      server = await listen();
      const seen = [];

      answerWith((socket, message) => {
        seen.push(message);
        socket.send(JSON.stringify({ v: 1, type: "result", id: message.id, command: message.command, ok: true, data: { n: 3 } }));
      });

      client = makeClient(server.address().port);
      const forwarded = [];
      client.on("message", (message) => forwarded.push(message));
      client.start();
      await waitFor(() => client.connected);

      await expect(client.request({ command: "get-state", extra: 1 })).resolves.toEqual({ n: 3 });

      expect(seen[0]).toMatchObject({ command: "get-state", extra: 1 });
      expect(typeof seen[0].id).toBe("string");
      expect(forwarded).toEqual([]); // results of our own requests aren't passed on to the pages
    });

    it("rejects with the sketch's error", async () => {
      server = await listen();
      answerWith((socket, message) => socket.send(JSON.stringify({
        type: "result", id: message.id, ok: false, error: "Command not recognized: nope",
      })));

      client = makeClient(server.address().port);
      client.start();
      await waitFor(() => client.connected);

      await expect(client.request({ command: "nope" })).rejects.toThrow("Command not recognized: nope");
    });

    it("rejects when the sketch doesn't answer in time", async () => {
      server = await listen();
      answerWith(() => {});

      client = makeClient(server.address().port);
      client.start();
      await waitFor(() => client.connected);

      await expect(client.request({ command: "slow" }, { timeoutMs: 50 })).rejects.toThrow(/didn't answer "slow"/);
    });

    it("rejects when the sketch isn't connected, and when it disconnects mid-request", async () => {
      server = await listen();
      answerWith(() => {});

      client = makeClient(server.address().port);

      await expect(client.request({ command: "x" })).rejects.toThrow("isn't connected");

      client.start();
      await waitFor(() => client.connected);

      const pending = client.request({ command: "x" });
      server.clients.forEach((socket) => socket.terminate());

      await expect(pending).rejects.toThrow("disconnected");
    });
  });

  it("keeps the latest hello and state for late pages, and forgets them on disconnect", async () => {
    server = await listen();
    server.on("connection", (socket) => {
      socket.send(JSON.stringify({ v: 1, type: "hello", data: { protocol: 1 } }));
      socket.send(JSON.stringify({ v: 1, type: "state", data: { objectCount: 1 } }));
      socket.send(JSON.stringify({ v: 1, type: "state", data: { objectCount: 2 } }));
    });

    client = makeClient(server.address().port);
    client.start();
    await waitFor(() => client.lastEvents.state && client.lastEvents.state.data.objectCount === 2);

    expect(client.lastEvents.hello.data).toEqual({ protocol: 1 });

    server.clients.forEach((socket) => socket.terminate());
    await waitFor(() => !client.connected);

    expect(client.lastEvents).toEqual({});
  });

  it("doesn't forward pongs, and reconnects when a pong-capable sketch goes quiet", async () => {
    server = await listen();
    let connections = 0;
    let quiet = false;

    server.on("connection", (socket) => {
      connections += 1;
      socket.on("message", (data) => {
        if (JSON.parse(data.toString()).command === "ping" && !quiet) {
          socket.send(JSON.stringify({ v: 1, type: "pong" }));
        }
      });
    });

    client = new SketchClient({
      url: `ws://127.0.0.1:${server.address().port}`,
      pingIntervalMs: 20,
      minReconnectMs: 20,
      maxReconnectMs: 40,
      livenessTimeoutMs: 200,
      log: () => {},
    });
    const forwarded = [];
    client.on("message", (message) => forwarded.push(message));
    client.start();

    await waitFor(() => client.supportsPong);
    expect(forwarded).toEqual([]);

    quiet = true; // keeps the connection open but stops answering
    await waitFor(() => connections >= 2, 3000);
  });

  it("doesn't drop a sketch that never answers pings (older builds)", async () => {
    server = await listen();
    client = new SketchClient({
      url: `ws://127.0.0.1:${server.address().port}`,
      pingIntervalMs: 20,
      livenessTimeoutMs: 100,
      log: () => {},
    });
    client.start();
    await waitFor(() => client.connected);
    await new Promise((resolve) => setTimeout(resolve, 400));

    expect(client.connected).toBe(true);
  });
});
