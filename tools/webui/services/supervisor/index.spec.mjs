import { EventEmitter } from "events";
import Supervisor from "./index.mjs";

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const until = async (predicate, timeoutMs = 2000) => {
  const started = Date.now();

  while (!predicate()) {
    if (Date.now() - started > timeoutMs) throw new Error("timed out waiting");
    await sleep(5);
  }
};

// A fake docker: `running` says whether the container exists, launch brings the sketch up after `bootMs`.
const setup = (options = {}) => {
  const sketch = Object.assign(new EventEmitter(), { connected: false, lastEvents: {} });
  const world = { running: false, launches: 0, stops: 0, bootMs: 20, launchError: null, dockerError: null };

  const bringUp = () => {
    sketch.connected = true;
    sketch.lastEvents = { state: { type: "state", data: { loaded: true } } };
    sketch.emit("open");
  };
  const takeDown = () => {
    sketch.connected = false;
    sketch.lastEvents = {};
    sketch.emit("close");
  };

  const docker = async (args) => {
    if (world.dockerError) throw new Error(world.dockerError);
    if (args[0] === "ps") return world.running ? "oavp-headless\n" : "";
    if (args[0] === "stop") {
      world.stops += 1;
      if (!world.running) throw new Error("No such container: oavp-headless");
      world.running = false;
      takeDown();
      return "oavp-headless\n";
    }
    throw new Error(`unexpected docker ${args.join(" ")}`);
  };
  const launch = async () => {
    world.launches += 1;
    if (world.launchError) throw new Error(world.launchError);
    world.running = true;
    setTimeout(bringUp, world.bootMs).unref();
  };

  const clients = { count: 0 };
  const busy = { value: false };
  const supervisor = new Supervisor({
    sketch, docker, launch,
    getClientCount: () => clients.count,
    isBusy: () => busy.value,
    idleStopMs: 80, tickMs: 10, pollMs: 5, containerCheckMs: 40, startTimeoutMs: 400,
    log: () => {},
    ...options,
  });

  return { supervisor, sketch, world, clients, busy, bringUp, takeDown };
};

describe("Supervisor", () => {
  const supervisors = [];
  const make = (options) => {
    const parts = setup(options);

    supervisors.push(parts.supervisor);

    return parts;
  };

  afterEach(async () => {
    await Promise.all(supervisors.splice(0).map((supervisor) => supervisor.close({ stopContainer: false })));
  });

  it("starts asleep and wakes on demand, reporting status changes", async () => {
    const { supervisor, world } = make();
    const states = [];

    supervisor.on("status", ({ state }) => states.push(state));
    await supervisor.start();
    expect(supervisor.status.state).toBe("stopped");

    await supervisor.wake();

    expect(supervisor.status.state).toBe("running");
    expect(world.launches).toBe(1);
    expect(states).toEqual(["starting", "running"]);
  });

  it("wakes only once when asked several times", async () => {
    const { supervisor, world } = make();

    await supervisor.start();
    await Promise.all([supervisor.wake(), supervisor.wake(), supervisor.wake()]);
    await supervisor.wake();

    expect(world.launches).toBe(1);
  });

  it("adopts a container that is already running", async () => {
    const { supervisor, world, bringUp } = make();

    world.running = true;
    bringUp();
    await supervisor.start();
    await until(() => supervisor.status.state === "running");

    expect(world.launches).toBe(0);
  });

  it("wakes when the first page connects", async () => {
    const { supervisor, world, clients } = make();

    await supervisor.start();
    clients.count = 1;
    await until(() => supervisor.status.state === "running");

    expect(world.launches).toBe(1);
  });

  it("stops the container after the idle time with nobody connected", async () => {
    const { supervisor, world, clients } = make();

    await supervisor.start();
    clients.count = 1;
    await until(() => supervisor.status.state === "running");

    await sleep(200);
    expect(supervisor.status.state).toBe("running"); // a page is open

    clients.count = 0;
    await until(() => supervisor.status.state === "stopped");
    expect(world.stops).toBe(1);
  });

  it("doesn't stop while a render or package job is busy, and counts idle time from when it ended", async () => {
    const { supervisor, clients, busy } = make();

    await supervisor.start();
    clients.count = 1;
    await until(() => supervisor.status.state === "running");

    busy.value = true;
    clients.count = 0;
    await sleep(250);
    expect(supervisor.status.state).toBe("running");

    busy.value = false;
    const finished = Date.now();
    await until(() => supervisor.status.state === "stopped");
    expect(Date.now() - finished).toBeGreaterThanOrEqual(60);
  });

  it("a visit during the idle countdown cancels it", async () => {
    const { supervisor, clients } = make({ idleStopMs: 150 });

    await supervisor.start();
    clients.count = 1;
    await until(() => supervisor.status.state === "running");
    clients.count = 0;
    await sleep(90);
    clients.count = 1;
    await sleep(150);
    clients.count = 0;
    await sleep(90);

    expect(supervisor.status.state).toBe("running");
  });

  it("reports a launch failure and can try again", async () => {
    const { supervisor, world } = make();

    await supervisor.start();
    world.launchError = "port is already allocated\nmore detail";
    await supervisor.wake();
    expect(supervisor.status).toEqual({ state: "failed", message: "The sketch couldn't be started: port is already allocated" });

    world.launchError = null;
    await supervisor.wake();
    expect(supervisor.status.state).toBe("running");
  });

  it("does not retry a failed start just because another page connected", async () => {
    const { supervisor, world, clients } = make();

    await supervisor.start();
    world.launchError = "boom";
    await supervisor.wake();
    clients.count = 1;
    await sleep(50);

    expect(world.launches).toBe(1);
  });

  it("fails fast when the container exits while starting (compile error)", async () => {
    const { supervisor, world } = make({ startTimeoutMs: 20000 });

    await supervisor.start();
    world.bootMs = 100000; // never says hello
    const waking = supervisor.wake();

    await sleep(30);
    world.running = false; // the container died
    await waking;

    expect(supervisor.status.state).toBe("failed");
    expect(supervisor.status.message).toMatch(/exited while starting/);
  });

  it("gives up and stops the container when the sketch never says hello", async () => {
    const { supervisor, world } = make({ startTimeoutMs: 100 });

    await supervisor.start();
    world.bootMs = 100000;
    await supervisor.wake();

    expect(supervisor.status.state).toBe("failed");
    expect(supervisor.status.message).toMatch(/didn't come up/);
    expect(world.stops).toBe(1);
  });

  it("notices the container disappearing on its own", async () => {
    const { supervisor, world, takeDown, clients } = make();

    clients.count = 1; // a page is open, so it isn't an idle stop
    await supervisor.start();
    await supervisor.wake();
    world.running = false; // dead-man switch, OOM...
    takeDown();

    await until(() => supervisor.status.state === "stopped", 3000);
    expect(supervisor.status.message).toMatch(/on its own/);
  });

  it("sleep() stops it and a later wake() starts it again", async () => {
    const { supervisor, world } = make();

    await supervisor.start();
    await supervisor.wake();
    await supervisor.sleep("asked");
    expect(supervisor.status.state).toBe("stopped");

    await supervisor.wake();
    expect(supervisor.status.state).toBe("running");
    expect(world.launches).toBe(2);
  });

  it("treats a container that is already gone as stopped", async () => {
    const { supervisor, world } = make();

    await supervisor.start();
    await supervisor.wake();
    world.running = false;
    await supervisor.sleep();

    expect(supervisor.status.state).toBe("stopped");
  });

  it("reports docker being unavailable at start", async () => {
    const { supervisor, world } = make();

    world.dockerError = "Cannot connect to the Docker daemon";
    await supervisor.start();

    expect(supervisor.status.state).toBe("failed");
    expect(supervisor.status.message).toMatch(/Docker isn't available/);
  });

  it("stops the container when the webui shuts down", async () => {
    const { supervisor, world } = make();

    await supervisor.start();
    await supervisor.wake();
    await supervisor.close();

    expect(world.stops).toBe(1);
    expect(world.running).toBe(false);
  });
});
