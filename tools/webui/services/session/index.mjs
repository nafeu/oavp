// What the webui remembers between requests (in memory only; nothing is written to disk).
//
// `generatorObject` is the list of objects the generator last sent to the sketch. A saved sketch keeps it so it can
// be re-seeded later (see reseedSketchOnServer).

let generatorObject = null;

export const setGeneratorObject = (objects) => {
  generatorObject = Array.isArray(objects) ? objects : null;
};

export const getGeneratorObject = () => generatorObject;
