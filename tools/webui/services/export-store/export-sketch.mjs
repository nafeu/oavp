import { buildSketchDataObjectFromSnapshot } from "../sketch-data/index.mjs";

// Asks the sketch for an export, or takes one the sketch sent by itself (Ctrl+S), and saves it into the store.
// Resolves with { id, sketchDataObject }.

export const saveExport = async ({ store, data, generatorObject }) => {
  const sketchDataObject = buildSketchDataObjectFromSnapshot({ snapshot: data.snapshot, generatorObject });
  const id = await store.save({ sketchDataObject, image: data.image });

  return { id, sketchDataObject };
};

export const requestExport = async ({ sketch, store, generatorObject }) => {
  const data = await sketch.request({ command: "export" }, { timeoutMs: 20000 });

  return saveExport({ store, data, generatorObject });
};
