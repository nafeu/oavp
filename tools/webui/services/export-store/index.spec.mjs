import fs from "fs/promises";
import os from "os";
import path from "path";

import ExportStore from "./index.mjs";

const PNG = "data:image/png;base64,iVBORw0KGgo=";

describe("ExportStore", () => {
  let dir;
  let store;

  beforeEach(async () => {
    dir = await fs.mkdtemp(path.join(os.tmpdir(), "oavp-exports-"));
    store = new ExportStore({ dir, log: () => {} });
  });

  afterEach(() => fs.rm(dir, { recursive: true, force: true }));

  it("numbers saved sketches one after the other, counting leftovers of any kind", async () => {
    await fs.writeFile(path.join(dir, "7_sketch.txt"), "old");

    expect(await store.save({ sketchDataObject: { a: 1 }, image: PNG })).toBe("8_sketch");
    expect(await store.save({ sketchDataObject: { a: 2 }, image: PNG })).toBe("9_sketch");
  });

  it("never gives two simultaneous exports the same number", async () => {
    const ids = await Promise.all([1, 2, 3, 4, 5].map((a) => store.save({ sketchDataObject: { a }, image: PNG })));

    expect(new Set(ids).size).toBe(5);
    expect((await store.readAll())[ids[0]]).toBeDefined();
  });

  it("writes the json and the png, and leaves no temporary files", async () => {
    const id = await store.save({ sketchDataObject: { seed: 3 }, image: PNG });

    expect((await fs.readdir(dir)).sort()).toEqual([`${id}.json`, `${id}.png`]);
    expect(await store.read(id)).toEqual({ seed: 3 });
    expect((await fs.readFile(path.join(dir, `${id}.png`))).length).toBe(8);
  });

  it("saves without a picture", async () => {
    const id = await store.save({ sketchDataObject: {} });

    expect(await fs.readdir(dir)).toEqual([`${id}.json`]);
  });

  it("rejects an image that isn't a png data url", async () => {
    await expect(store.save({ sketchDataObject: {}, image: "data:text/html;base64,AAAA" })).rejects.toThrow();
  });

  it("keeps saving after a failed save", async () => {
    await expect(store.save({ sketchDataObject: {}, image: "nope" })).rejects.toThrow();

    expect(await store.save({ sketchDataObject: {}, image: PNG })).toBe("1_sketch");
  });

  it("updates a sketch and refuses unsafe ids", async () => {
    const id = await store.save({ sketchDataObject: { name: "a" }, image: PNG });

    await store.update(id, { name: "b" });

    expect(await store.read(id)).toEqual({ name: "b" });
    await expect(store.update("../escape", {})).rejects.toThrow();
    await expect(store.read("../escape")).rejects.toThrow();
  });

  it("reads every sketch and skips unreadable ones", async () => {
    await fs.writeFile(path.join(dir, "1_sketch.json"), '{"seed":1}');
    await fs.writeFile(path.join(dir, "2_sketch.json"), "{not json");
    await fs.writeFile(path.join(dir, "3_sketch.txt"), "txt only");

    expect(await store.readAll()).toEqual({ "1_sketch": { seed: 1 } });
  });

  it("treats a missing directory as empty", async () => {
    const missing = new ExportStore({ dir: path.join(dir, "nope"), log: () => {} });

    expect(await missing.readAll()).toEqual({});
    expect(await missing.save({ sketchDataObject: {}, image: PNG })).toBe("1_sketch");
  });
});
