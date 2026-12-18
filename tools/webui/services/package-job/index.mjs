import fs from "fs/promises";
import { spawn } from "child_process";
import path from "path";

import {
  PRINT_SIZES, speedUpArgs, verticalArgs, concatListText, concatArgs, cropArgs, watermarkArgs, upscaleArgs,
} from "./ffmpeg.mjs";
import { generateTimelapseSteps, buildBrollPresets } from "../editor-sequence-generator/index.mjs";
import { sketchDataObjectToPde } from "../sketch-data/pde.mjs";
import { runRender, cancelRender } from "../render-job/index.mjs";
import { isSafeId } from "../express-server/security.mjs";

// Turns a saved sketch into a package: the timelapse and b-roll are recorded by the sketch (render job), then the
// speed-up, the vertical version and the promo are made here with ffmpeg, the print sizes are cropped and watermarked,
// and everything is collected in packages/<id>/. Every external program is started with an argument list, never a shell.

const run = (command, args, { cwd, track } = {}) => new Promise((resolve, reject) => {
  const child = spawn(command, args, { cwd, stdio: ["ignore", "ignore", "pipe"] });
  let errors = "";

  track?.(child);
  child.stderr.on("data", (chunk) => { errors = (errors + chunk).slice(-2000); });
  child.on("error", (error) => reject(new Error(`Could not run ${path.basename(command)}: ${error.message}`)));
  child.on("close", (code, signal) => (
    code === 0 ? resolve() : reject(new Error(`${path.basename(command)} failed (${signal || `exit ${code}`}): ${errors.trim()}`))
  ));
});

const exists = (file) => fs.access(file).then(() => true, () => false);

export default class PackageJob {
  constructor({ sketch, store, dirs, ffmpeg = process.env.OAVP_FFMPEG || "ffmpeg", onProgress = () => {} }) {
    this.sketch = sketch;
    this.store = store;
    this.dirs = dirs; // { renders, packages, font, waifu2x }
    this.ffmpeg = ffmpeg;
    this.onProgress = onProgress;
    this.children = new Set();
    this.cancelled = false;
  }

  report(phase, message, extra = {}) {
    this.onProgress({ phase, message, ...extra });
  }

  async cancel() {
    this.cancelled = true;
    this.children.forEach((child) => child.kill());
    await cancelRender(this.sketch).catch(() => {}); // fine if nothing is rendering (yet)
  }

  checkNotCancelled() {
    if (this.cancelled) {
      throw new Error("Cancelled.");
    }
  }

  tool(command, args, options) {
    return run(command, args, { ...options, track: (child) => this.children.add(child) }).finally(() => this.children.clear());
  }

  /**
   * @param sketchDataObject  the saved sketch's metadata from the page: { id, name, print-offset-*, ... }
   * @param exportId          the saved sketch to package (exports/<exportId>.json is the scene)
   * @param socialText        the text for <id>_social.txt
   * @param options           { seed, fps, brollFps, speed, size }
   */
  async run({ sketchDataObject, exportId, socialText = "", options = {} }) {
    const { id } = sketchDataObject;

    if (!isSafeId(id) || !isSafeId(exportId)) {
      throw new Error("Invalid sketch or export id.");
    }

    const scene = await this.store.read(exportId);
    const { fps = 30, brollFps = 60, speed = 10, size, seed = scene.seed } = options;
    const renderDir = path.join(this.dirs.renders, id);

    // 1. The sketch plays the steps and records.
    this.report("render", "Generating the timelapse steps...");
    const { steps } = generateTimelapseSteps({ sketchDataObject: scene, seed, fps });
    const broll = buildBrollPresets({ sketchDataObject: scene, fps: brollFps });

    await fs.mkdir(this.dirs.renders, { recursive: true });
    await runRender({
      sketch: this.sketch,
      params: { name: id, fps, brollFps, seed: scene.seed, size, steps, broll },
      onProgress: (data) => this.report("render", `${data.phase} ${data.frame}/${data.total}`, { progress: data }),
    });
    this.checkNotCancelled();

    // 2. Video: speed-up, vertical, promo.
    this.report("video", "Speeding up the timelapse...");
    const rawTimelapse = path.join(renderDir, "timelapse.mp4");
    const timelapse = path.join(renderDir, "timelapse-fast.mp4");
    const vertical = path.join(renderDir, "timelapse-vertical.mp4");
    const promo = path.join(renderDir, "promo.mp4");
    const list = path.join(renderDir, "video-list.txt");
    const brollVideo = path.join(renderDir, "broll.mp4");

    await this.tool(this.ffmpeg, speedUpArgs({ input: rawTimelapse, output: timelapse, speed }));
    this.report("video", "Making the vertical version...");
    await this.tool(this.ffmpeg, verticalArgs({ input: timelapse, output: vertical }));
    this.report("video", "Joining the timelapse and the b-roll...");
    await fs.writeFile(list, concatListText([path.basename(timelapse), path.basename(brollVideo)]));
    await this.tool(this.ffmpeg, concatArgs({ list, output: promo }), { cwd: renderDir });
    this.checkNotCancelled();

    // 3. The package folder.
    this.report("package", "Collecting files...");
    const packageDir = await this.createPackageDir(id);
    const copy = (from, name) => fs.copyFile(from, path.join(packageDir, `${id}_${name}`));

    await copy(rawTimelapse, "raw-timelapse.mp4");
    await copy(timelapse, "timelapse.mp4");
    await copy(vertical, "timelapse-vertical.mp4");
    await copy(brollVideo, "broll.mp4");
    await copy(promo, "promo.mp4");
    await fs.writeFile(path.join(packageDir, `${id}_sketch.pde`), sketchDataObjectToPde(scene));
    await fs.writeFile(path.join(packageDir, `${id}_sketchDataObject.json`), JSON.stringify(scene, null, 2));
    await fs.writeFile(path.join(packageDir, `${id}_social.txt`), String(socialText));
    // Everything needed to render the same video again.
    await fs.writeFile(path.join(packageDir, `${id}_render.json`), JSON.stringify({
      exportId, seed, sketchSeed: scene.seed, fps, brollFps, speed, size: size || null, steps: steps.length,
    }, null, 2));

    const original = path.join(this.store.dir, `${exportId}.png`);

    if (await exists(original)) {
      await copy(original, "original.png");
      await this.makePrints({ sketchDataObject, packageDir, id });
    }

    this.report("done", `Package ready: ${packageDir}`);

    return { packageDir, files: await fs.readdir(packageDir) };
  }

  async createPackageDir(id) {
    await fs.mkdir(this.dirs.packages, { recursive: true });

    for (let suffix = 0; ; suffix += 1) {
      const dir = path.join(this.dirs.packages, suffix === 0 ? id : `${id}_${suffix}`);

      try {
        await fs.mkdir(dir);

        return dir;
      } catch (error) {
        if (error.code !== "EEXIST") {
          throw error;
        }
      }
    }
  }

  // Upscaled print sizes with a watermark. Needs the Vulkan upscaler that lives in tools/lib, so it only runs where
  // that binary exists (the Mac), and is skipped everywhere else.
  async makePrints({ sketchDataObject, packageDir, id }) {
    const upscaler = path.join(this.dirs.waifu2x, "waifu2x-ncnn-vulkan");

    if (!(await exists(upscaler))) {
      this.report("print", "Skipping print sizes (waifu2x isn't installed here).");
      return;
    }

    const label = sketchDataObject.name ? `${id}_${sketchDataObject.name.toLowerCase().split(" ").join("_")}` : id;
    const file = (name) => path.join(packageDir, `${id}_${name}.png`);

    this.report("print", "Upscaling the original image...");
    await this.tool(upscaler, upscaleArgs({ input: file("original"), output: file("original-2x") }), { cwd: this.dirs.waifu2x });
    await this.tool(upscaler, upscaleArgs({ input: file("original-2x"), output: file("print") }), { cwd: this.dirs.waifu2x });
    this.checkNotCancelled();

    this.report("print", "Cropping and watermarking print sizes...");
    await this.tool(this.ffmpeg, watermarkArgs({ input: file("print"), output: file("print-watermark"), label, fontFile: this.dirs.font }));

    for (const { name, width, offsetKey } of PRINT_SIZES) {
      const offset = sketchDataObject[offsetKey];

      if (!Number.isFinite(Number(offset))) {
        continue;
      }

      await this.tool(this.ffmpeg, cropArgs({ input: file("print"), output: file(`print-${name}`), width, offset }));
      await this.tool(this.ffmpeg, watermarkArgs({
        input: file(`print-${name}`), output: file(`print-${name}-watermark`), label, fontFile: this.dirs.font,
      }));
    }
  }
}
