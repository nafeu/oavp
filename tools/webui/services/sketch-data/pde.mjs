import { OAVP_OBJECT_PROPERTIES } from "../../constants.mjs";
import { COLOR_KEYS } from "./index.mjs";

// Turns a saved sketch (sketch data object) back into the Processing source the old export.txt contained, so a
// saved sketch can be run inside Processing (src/sketch.pde) or packaged. The json is the source of truth.

const propertyTypes = OAVP_OBJECT_PROPERTIES.reduce((mapping, { property, type }) => ({ ...mapping, [property]: type }), {});

// Java style floats (1.0E-4), so the text matches what the sketch used to write.
export const formatFloat = (value) => {
  const text = String(value);

  if (!text.includes("e")) {
    return Number.isInteger(value) ? `${value}.0` : text;
  }

  const [mantissa, exponent] = text.split("e");

  return `${mantissa.includes(".") ? mantissa : `${mantissa}.0`}E${exponent.replace("+", "")}`;
};

const formatValue = (property, value) => {
  const type = propertyTypes[property];

  if (typeof value === "string" || type === "String") {
    return JSON.stringify(String(value));
  }

  return type === "float" ? formatFloat(Number(value)) : String(Math.trunc(Number(value)));
};

const objectToPde = ({ name, shape, properties }) => (
  `objects.add(${JSON.stringify(name)}, ${JSON.stringify(shape)})`
  + properties.map(({ property, value }) => `.set(${JSON.stringify(property)},${formatValue(property, value)})`).join("")
  + ";"
);

export const sketchDataObjectToPde = (sketchDataObject) => {
  const { date, palette, seed, objects, colors } = sketchDataObject;

  const colorSetters = COLOR_KEYS.map(key => {
    const setter = key === "background" ? "setBackgroundColor" : `set${key[0].toUpperCase()}${key.slice(1)}`;

    return `editor.${setter}(${colors[key].int});`;
  });

  return [
    `//DATE:${date}`,
    `//PALETTE:${palette}`,
    `//SEED:${seed}`,
    "void setupSketch() {",
    `setSketchSeed(${seed});`,
    ...objects.map(objectToPde),
    "}",
    "void setupSketchPostEditor() {",
    `editor.setPaletteByArrayString(${JSON.stringify(palette)});`,
    ...colorSetters,
    "}",
    "void updateSketch() {}",
    "void drawSketch() {}",
    "",
  ].join("\n");
};
