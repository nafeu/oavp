import {
  PRINT_SIZES, speedUpArgs, verticalArgs, concatListText, concatArgs, cropArgs, escapeDrawtext, watermarkArgs,
} from "./ffmpeg.mjs";

describe("ffmpeg arguments", () => {
  it("speeds a recording up by the setpts factor", () => {
    expect(speedUpArgs({ input: "a.mp4", output: "b.mp4", speed: 10 })).toEqual(
      expect.arrayContaining(["-i", "a.mp4", "-vf", "setpts=0.1*PTS", "-an", "b.mp4"]),
    );
    expect(speedUpArgs({ input: "a", output: "b", speed: 4 })).toContain("setpts=0.25*PTS");
  });

  it("builds the vertical version from one video", () => {
    const args = verticalArgs({ input: "t.mp4", output: "v.mp4" });

    expect(args.slice(-1)).toEqual(["v.mp4"]);
    expect(args.join(" ")).toContain("overlay=(main_w-overlay_w)/2:(main_h-overlay_h)/2");
  });

  it("lists files for concat and refuses names that could break the list", () => {
    expect(concatListText(["a.mp4", "b.mp4"])).toBe("file 'a.mp4'\nfile 'b.mp4'\n");
    expect(() => concatListText(["it's.mp4"])).toThrow();
    expect(() => concatListText(["a\nfile '/etc/passwd'"])).toThrow();
    expect(concatArgs({ list: "l.txt", output: "o.mp4" })).toEqual(expect.arrayContaining(["-f", "concat", "-c", "copy", "o.mp4"]));
  });

  it("crops print sizes at the saved offset", () => {
    expect(cropArgs({ input: "p.png", output: "o.png", width: 2880, offset: "2400" })).toContain("crop=2880:4320:2400:0");
    expect(PRINT_SIZES.map(({ name }) => name)).toEqual(["1x1", "2x3", "3x4", "4x5", "11x14", "international"]);
  });

  it("escapes a label for the drawtext, option and filtergraph levels", () => {
    expect(escapeDrawtext("it's: 100%, x;")).toBe(String.raw`it\\\'s\\: 100\\\\%\, x\;`);
    expect(escapeDrawtext(String.raw`a\b`)).toBe(String.raw`a\\\\b`);
    expect(escapeDrawtext("a\nb")).toBe("a b");
  });

  it("puts a watermark label into one filter argument", () => {
    const args = watermarkArgs({ input: "i.png", output: "o.png", label: "sky'; rm -rf", fontFile: "/f.otf" });
    const filter = args[args.indexOf("-vf") + 1];

    expect(args.filter((arg) => arg.includes("drawtext"))).toHaveLength(1);
    expect(filter).toContain(String.raw`sky\\\'\; rm -rf`);
  });
});
