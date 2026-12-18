import { EventEmitter } from "events";

import { runRender, chunkSteps } from "./index.mjs";

class FakeSketch extends EventEmitter {
  constructor(startResult = { frames: { timelapse: 10, broll: 5 } }) {
    super();
    this.startResult = startResult;
    this.requests = [];
  }

  request(message) {
    this.requests.push(message);

    return this.startResult instanceof Error ? Promise.reject(this.startResult) : Promise.resolve(this.startResult);
  }
}

const tick = () => new Promise((resolve) => setImmediate(resolve));

describe("runRender", () => {
  it("starts the job with its id and resolves when the sketch says it's done", async () => {
    const sketch = new FakeSketch();
    const progress = [];
    const run = runRender({ sketch, jobId: "j1", params: { name: "42", steps: [] }, onProgress: (data) => progress.push(data) });

    await tick();
    sketch.emit("message", { type: "render-progress", data: { id: "other", frame: 1 } });
    sketch.emit("message", { type: "render-progress", data: { id: "j1", phase: "timelapse", frame: 4, total: 10 } });
    sketch.emit("message", { type: "render-done", data: { id: "j1", ok: true, files: ["42/timelapse.mp4"] } });

    await expect(run).resolves.toMatchObject({ files: ["42/timelapse.mp4"] });
    expect(sketch.requests.map(({ command }) => command)).toEqual(["render-start"]);
    expect(sketch.requests[0]).toMatchObject({ command: "render-start", jobId: "j1", name: "42" });
    expect(progress.map(({ phase }) => phase)).toEqual(["started", "timelapse"]);
    expect(sketch.listenerCount("message")).toBe(0);
    expect(sketch.listenerCount("close")).toBe(0);
  });

  it("rejects with the sketch's error when the job stops", async () => {
    const sketch = new FakeSketch();
    const run = runRender({ sketch, jobId: "j1", params: {} });

    await tick();
    sketch.emit("message", { type: "render-done", data: { id: "j1", ok: false, error: "Cancelled." } });

    await expect(run).rejects.toThrow("Cancelled.");
  });

  it("rejects if the sketch disconnects mid-render", async () => {
    const sketch = new FakeSketch();
    const run = runRender({ sketch, jobId: "j1", params: {} });

    await tick();
    sketch.emit("close");

    await expect(run).rejects.toThrow("disconnected");
    expect(sketch.listenerCount("message")).toBe(0);
  });

  it("rejects when the sketch refuses to start and leaves nothing listening", async () => {
    const sketch = new FakeSketch(new Error("Busy: a render is running"));

    await expect(runRender({ sketch, jobId: "j1", params: {} })).rejects.toThrow("Busy");
    expect(sketch.listenerCount("message")).toBe(0);
  });
});

describe("chunkSteps", () => {
  const steps = Array.from({ length: 1000 }, (_, index) => ({ op: "set", property: "x", type: "int", value: index }));

  it("splits steps into pieces under the size limit and keeps their order", () => {
    const chunks = chunkSteps(steps, 5000);

    expect(chunks.length).toBeGreaterThan(5);
    chunks.forEach((chunk) => expect(JSON.stringify(chunk).length).toBeLessThanOrEqual(5100));
    expect(chunks.flat()).toEqual(steps);
  });

  it("is a single piece for a short list and empty for none", () => {
    expect(chunkSteps(steps.slice(0, 3))).toHaveLength(1);
    expect(chunkSteps([])).toEqual([]);
  });

  it("sends the steps before the job starts", async () => {
    const sketch = new FakeSketch();
    const run = runRender({ sketch, jobId: "j2", params: { name: "n", steps } });

    await new Promise((resolve) => setTimeout(resolve, 20));
    sketch.emit("message", { type: "render-done", data: { id: "j2", ok: true } });
    await run;

    const commands = sketch.requests.map(({ command }) => command);

    expect(commands.slice(0, -1).every((command) => command === "render-steps")).toBe(true);
    expect(commands[commands.length - 1]).toBe("render-start");
    expect(sketch.requests.filter(({ command }) => command === "render-steps").flatMap(({ steps: piece }) => piece)).toEqual(steps);
    expect(sketch.requests[sketch.requests.length - 1].steps).toBeUndefined();
  });
});
