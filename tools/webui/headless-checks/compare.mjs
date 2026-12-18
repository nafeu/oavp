// Compares a saved sketch with the sketch exported after loading or rebuilding it: seed, colors, objects, properties.
// Returns a list of differences (empty when they match).
// The camera isn't drawn and the background is a blank shape, so those few properties are ignored.
// `colors: false` skips the editor's own colors (a rendered timelapse sets every object's colors, not the editor's).
export const compare = (original, exported, { colors = true } = {}) => {
  const problems = [];

  if (original.seed !== exported.seed) problems.push(`seed ${original.seed} -> ${exported.seed}`);

  for (const key of colors ? Object.keys(original.colors) : []) {
    if (original.colors[key].int !== exported.colors[key].int) {
      problems.push(`color ${key} ${original.colors[key].int} -> ${exported.colors[key].int}`);
    }
  }

  const byName = (objects) => Object.fromEntries(objects.map((object) => [object.name, object]));
  const before = byName(original.objects);
  const after = byName(exported.objects);

  if (Object.keys(before).length !== Object.keys(after).length) {
    problems.push(`${Object.keys(before).length} objects -> ${Object.keys(after).length}`);
  }

  for (const [name, object] of Object.entries(before)) {
    const other = after[name];

    if (!other) {
      problems.push(`missing object ${name}`);
      continue;
    }

    if (other.shape !== object.shape) problems.push(`${name} shape ${object.shape} -> ${other.shape}`);

    const values = Object.fromEntries(other.properties.map(({ property, value }) => [property, value]));

    for (const { property, value } of object.properties) {
      // The camera isn't drawn; load skips default values, so it keeps the sketch's own 100x100 instead of 0x0.
      if (name === "camera" && (property === "w" || property === "h")) continue;

      // The background is a blank shape: its stroke and fill are never drawn (older saves kept other values).
      if (name === "background" && (property === "strokeColor" || property === "fillColor")) continue;

      const got = values[property];
      const same = typeof value === "number" ? Math.abs(value - got) < 1e-3 : value === got;

      if (!same) problems.push(`${name}.${property} ${value} -> ${got}`);
    }
  }

  return problems;
};
