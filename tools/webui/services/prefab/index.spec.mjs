import { buildPreset, buildPresets, buildPrefabDump } from "./index.mjs";

const object = (name, shape, properties) => ({ name, shape, properties: properties.map(([property, value]) => ({ property, value })) });

describe("buildPreset", () => {
  it("lists only the properties that differ from their defaults", () => {
    const preset = buildPreset(object("a", "Pyramid", [
      ["x", -10799], ["xMod", 0], ["xModType", "none"], ["xIter", 500], ["xr", 90], ["y", 0], ["w", 150], ["i", 5],
    ]));

    expect(preset).toBe("Pyramid|x:-10799;xIter:500.0;xr:90;w:150.0;i:5;");
  });

  it("keeps string values and custom attributes", () => {
    const preset = buildPreset(object("a", "Terrain", [["xModType", "sine"], ["variation", "trees"], ["xMod", 2.5]]));

    expect(preset).toBe("Terrain|xModType:sine;variation:trees;xMod:2.5;");
  });

  it("is just the shape when nothing changed", () => {
    expect(buildPreset(object("a", "Circle", [["x", 0], ["xModType", "none"]]))).toBe("Circle|");
  });
});

describe("buildPresets", () => {
  it("skips the camera and the background", () => {
    const presets = buildPresets([
      object("background", "OavpObject", [["x", 5]]),
      object("camera", "OavpObject", [["x", 5]]),
      object("Box_x", "Box", [["x", 5]]),
    ]);

    expect(presets).toEqual(["Box|x:5;"]);
  });
});

describe("buildPrefabDump", () => {
  it("is empty without presets", () => {
    expect(buildPrefabDump([])).toBe("");
  });

  it("lists the variants and one section per preset", () => {
    expect(buildPrefabDump(["Box|x:5;", "Circle|y:2;"])).toBe([
      "#{prefab_name}",
      "[{prefab_name}_a]&[{prefab_name}_b]",
      "",
      "#{prefab_name}_a",
      "Box_{prefab_name}|x:5;",
      "",
      "#{prefab_name}_b",
      "Circle_{prefab_name}|y:2;",
      "",
    ].join("\n"));
  });
});
