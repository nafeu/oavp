import fs from "fs/promises";
import os from "os";
import path from "path";

import ExportStore from "./index.mjs";
import { requestExport, saveExport } from "./export-sketch.mjs";

const snapshot = {
  date: "today",
  palette: "#000000,#111111,#222222,#333333,#444444",
  seed: 5,
  colors: { background: -1, accentA: -2, accentB: -3, accentC: -4, accentD: -5 },
  objects: [{ name: "camera", shape: "Camera", properties: [{ property: "x", value: 1 }] }],
};

describe("export-sketch", () => {
  let store;

  beforeEach(async () => {
    store = new ExportStore({ dir: await fs.mkdtemp(path.join(os.tmpdir(), "oavp-export-sketch-")), log: () => {} });
  });

  afterEach(() => fs.rm(store.dir, { recursive: true, force: true }));

  it("saves an export the sketch sent by itself, with the generator object", async () => {
    const generatorObject = [{ oavpObject: "Arc", params: [], id: "a" }];
    const { id, sketchDataObject } = await saveExport({
      store,
      data: { snapshot, image: "data:image/png;base64,iVBORw0KGgo=" },
      generatorObject,
    });

    expect(id).toBe("1_sketch");
    expect(await store.read(id)).toEqual(sketchDataObject);
    expect(sketchDataObject.generatorObject).toEqual(generatorObject);
    expect(sketchDataObject.colors.background.int).toBe(-1);
  });

  it("asks the sketch for an export and saves the answer", async () => {
    const sketch = { request: jest.fn().mockResolvedValue({ snapshot, image: "data:image/png;base64,iVBORw0KGgo=" }) };

    const { id } = await requestExport({ sketch, store });

    expect(sketch.request).toHaveBeenCalledWith({ command: "export" }, expect.any(Object));
    expect(id).toBe("1_sketch");
  });

  it("saves nothing when the sketch fails", async () => {
    const sketch = { request: jest.fn().mockRejectedValue(new Error("The sketch isn't connected.")) };

    await expect(requestExport({ sketch, store })).rejects.toThrow("isn't connected");
    expect(await store.ids()).toEqual([]);
  });
});
