import { buildSketchDataObjectFromSnapshot, PRINT_OFFSETS } from "./index.mjs";
import { sketchDataObjectToPde, formatFloat } from "./pde.mjs";

const snapshot = {
  date: "Wed May 15 12:39:35 EDT 2024",
  palette: "#244242,#51BD9C,#A3E3B1,#FFE8B3,#FF2121",
  seed: 84,
  colors: { background: -6036559, accentA: -5965, accentB: -11420260, accentC: -14400958, accentD: -57055 },
  objects: [
    {
      name: "Arc_trail_nofill_accenta_M1zbywziGn",
      shape: "Arc",
      properties: [
        { property: "x", value: -2359 },
        { property: "xModType", value: "none" },
        { property: "w", value: 64 },
        { property: "zIter", value: -200 },
        { property: "wMod", value: 0.25 },
      ],
    },
    {
      name: "Circle_horizon_water_x1",
      shape: "Circle",
      properties: [{ property: "i", value: 30 }],
    },
  ],
};

describe("buildSketchDataObjectFromSnapshot", () => {
  const generatorObject = [{ oavpObject: "Arc", params: [], id: "Arc_trail_nofill_accenta_M1zbywziGn" }];
  const result = buildSketchDataObjectFromSnapshot({ snapshot, generatorObject });

  it("keeps the snapshot's metadata and the generator object", () => {
    expect(result).toMatchObject({ date: snapshot.date, palette: snapshot.palette, seed: 84, generatorObject });
  });

  it("describes every object with its properties", () => {
    expect(result.objects.map(({ name, shape }) => [name, shape])).toEqual([
      ["Arc_trail_nofill_accenta_M1zbywziGn", "Arc"],
      ["Circle_horizon_water_x1", "Circle"],
    ]);
    expect(result.objects[0].properties).toContainEqual({ property: "x", value: -2359 });
    expect(Array.isArray(result.objects[0].animations)).toBe(true);
  });

  it("turns color ints into hex", () => {
    expect(result.colors.background).toEqual({ int: -6036559, value: "#A3E3B1" });
    expect(result.colors.accentD).toEqual({ int: -57055, value: "#FF2121" });
  });

  it("collects the valid tags from object names, sorted and unique", () => {
    expect(result.tags).toEqual([...result.tags].sort());
    expect(new Set(result.tags).size).toBe(result.tags.length);
    expect(result.tags).toEqual(expect.arrayContaining(["trail", "horizon", "water"]));
    expect(result.tags).not.toContain("M1zbywziGn");
  });

  it("includes the print offsets", () => {
    expect(result).toMatchObject(PRINT_OFFSETS);
  });

  it("leaves generatorObject out when there isn't one", () => {
    expect("generatorObject" in buildSketchDataObjectFromSnapshot({ snapshot })).toBe(false);
  });
});

describe("sketchDataObjectToPde", () => {
  const pde = sketchDataObjectToPde(buildSketchDataObjectFromSnapshot({ snapshot }));
  const lines = pde.split("\n");

  it("starts with the metadata and seed", () => {
    expect(lines.slice(0, 4)).toEqual([
      `//DATE:${snapshot.date}`,
      `//PALETTE:${snapshot.palette}`,
      "//SEED:84",
      "void setupSketch() {",
    ]);
    expect(pde).toContain("setSketchSeed(84);");
  });

  it("writes ints, floats and strings by the property's type", () => {
    const arc = lines.find((line) => line.startsWith('objects.add("Arc_trail'));

    expect(arc).toContain('.set("x",-2359)');
    expect(arc).toContain('.set("w",64.0)');
    expect(arc).toContain('.set("xModType","none")');
    expect(arc).toContain('.set("wMod",0.25)');
    expect(arc).toContain('.set("zIter",-200.0)');
  });

  it("sets the palette and colors afterwards", () => {
    expect(pde).toContain('editor.setPaletteByArrayString("#244242,#51BD9C,#A3E3B1,#FFE8B3,#FF2121");');
    expect(pde).toContain("editor.setBackgroundColor(-6036559);");
    expect(pde).toContain("editor.setAccentD(-57055);");
  });
});

describe("formatFloat", () => {
  it.each([[1, "1.0"], [0.5, "0.5"], [-200, "-200.0"], [1e-7, "1.0E-7"], [1.5e-7, "1.5E-7"], [1e21, "1.0E21"]])(
    "%p -> %s", (value, text) => expect(formatFloat(value)).toBe(text),
  );
});
