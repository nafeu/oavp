import { OAVP_OBJECT_PROPERTIES } from "../../constants.mjs";
import { formatFloat } from "../sketch-data/pde.mjs";

// Turns the objects the sketch reports (`dump-prefab`: [{ name, shape, properties: [{ property, value }] }]) into
// prefab presets for the prefab editor, e.g. `Pyramid|x:-10799;xr:90;w:150.0;i:5;`. Only properties that differ from
// the property's default are listed.

const PREFAB_NAME_MACRO = "{prefab_name}";
const NOT_PREFABS = ["camera", "background"];

const propertyDefinitions = OAVP_OBJECT_PROPERTIES.reduce((mapping, definition) => ({ ...mapping, [definition.property]: definition }), {});

const differsFromDefault = ({ property, value }) => {
  const definition = propertyDefinitions[property];

  if (!definition) {
    return true; // a custom attribute
  }

  if (definition.type === "String") {
    return String(value) !== String(definition.defaultValue);
  }

  return Number(value) !== Number(definition.defaultValue);
};

const formatValue = ({ property, value }) => {
  const definition = propertyDefinitions[property];

  if (typeof value === "string") {
    return value;
  }

  return definition?.type === "float" ? formatFloat(Number(value)) : String(value);
};

export const buildPreset = ({ shape, properties }) => (
  `${shape}|${properties.filter(differsFromDefault).map((entry) => `${entry.property}:${formatValue(entry)};`).join("")}`
);

export const buildPresets = (objects) => (
  objects.filter(({ name }) => !NOT_PREFABS.includes(name)).map(buildPreset)
);

// The text the prefab editor edits: a header listing the variants, then one section per preset.
export const buildPrefabDump = (presets) => {
  if (presets.length === 0) {
    return "";
  }

  const variants = presets.map((preset, index) => ({
    name: `${PREFAB_NAME_MACRO}_${String.fromCharCode(97 + index)}`, // a, b, c...
    preset,
  }));

  const header = `#${PREFAB_NAME_MACRO}\n${variants.map(({ name }) => `[${name}]`).join("&")}\n\n`;

  const sections = variants.map(({ name, preset }) => {
    const [shape, properties] = preset.split("|");

    return `#${name}\n${shape}_${PREFAB_NAME_MACRO}|${properties}\n`;
  });

  return header + sections.join("\n");
};
