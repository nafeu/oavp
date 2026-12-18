// Headless check for render jobs (src/render.pde). Needs the sketch running with ffmpeg (./oavp headless) and the
// repo's renders/ folder, which is where the sketch writes.
//
//   1. rebuild: a saved sketch is "drawn" by the step interpreter without recording, then exported and compared with
//      the original (the golden test: steps -> same scene as load)
//   2. busy: other commands are refused while a render runs
//   3. cancel: a render can be cancelled and the sketch is usable again
//   4. record: a short timelapse + b-roll becomes two videos with the right size and frame counts
//   5. package: PackageJob builds a whole package from a small sketch (scratch folders for packages)
//
// usage: node headless-checks/render.mjs [exports-dir] [id]     (default 10_sketch)
import fs from "fs";
import os from "os";
import path from "path";
import { spawnSync } from "child_process";

import { config, redactSketchUrl } from "../config.mjs";
import SketchClient from "../services/sketch-client/index.mjs";
import ExportStore from "../services/export-store/index.mjs";
import PackageJob from "../services/package-job/index.mjs";
import { requestExport } from "../services/export-store/export-sketch.mjs";
import { runRender, cancelRender } from "../services/render-job/index.mjs";
import { generateTimelapseSteps, buildBrollPresets } from "../services/editor-sequence-generator/index.mjs";
import { compare } from "./compare.mjs";
import { RENDERS_DIR } from "../constants.mjs";

const [, , exportsDir = "../../exports", id = "10_sketch"] = process.argv;
const original = JSON.parse(fs.readFileSync(path.join(exportsDir, `${id}.json`), "utf8"));
const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "oavp-render-check-"));
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl, log: () => {} });
const checks = [];

const check = async (name, fn) => {
  const started = Date.now();

  try {
    const detail = await fn();

    console.log(`ok   ${name}${detail ? ` (${detail})` : ""} [${((Date.now() - started) / 1000).toFixed(1)}s]`);
    checks.push(true);
  } catch (error) {
    console.log(`FAIL ${name}: ${error.message}`);
    checks.push(false);
  }
};

const probe = (file) => {
  const result = spawnSync("ffprobe", [
    "-v", "error", "-count_frames", "-select_streams", "v:0",
    "-show_entries", "stream=width,height,nb_read_frames,r_frame_rate,codec_name,pix_fmt", "-of", "json", file,
  ]);

  if (result.status !== 0) {
    throw new Error(`ffprobe failed on ${file}: ${result.stderr}`);
  }

  return JSON.parse(result.stdout).streams[0];
};

sketch.start();

for (let waited = 0; !sketch.connected; waited += 200) {
  if (waited > 20000) {
    console.log("FAIL the sketch didn't connect");
    process.exit(1);
  }

  await sleep(200);
}

const state = (await sketch.request({ command: "get-state" }));
const small = {
  ...original,
  objects: original.objects.filter((object, index) => index < 6 || ["background", "camera"].includes(object.name)),
};

await check("rebuild: steps draw the saved sketch (no recording)", async () => {
  const { steps } = generateTimelapseSteps({ sketchDataObject: original, seed: 1, fps: 5 });
  const done = await runRender({
    sketch,
    params: { name: "check-rebuild", fps: 5, seed: original.seed, steps, broll: [], record: false },
  });

  const store = new ExportStore({ dir: path.join(scratch, "exports"), log: () => {} });
  const { sketchDataObject } = await requestExport({ sketch, store });
  const problems = compare(original, sketchDataObject, { colors: false });

  if (problems.length) {
    throw new Error(`${problems.length} differences, e.g. ${problems.slice(0, 5).join("; ")}`);
  }

  return `${done.frames.timelapse} frames, ${sketchDataObject.objects.length} objects, ${(done.frames.timelapse / done.seconds).toFixed(1)} frames/s`;
});

await check("busy: commands are refused while rendering, and get-state still works", async () => {
  const { steps } = generateTimelapseSteps({ sketchDataObject: small, seed: 1, fps: 5 });
  const render = runRender({ sketch, params: { name: "check-busy", fps: 5, steps, broll: [], record: false } });

  await sleep(500);

  const refused = await sketch.request({ command: "regenerate", objects: [], seed: 1 }).then(() => false, (error) => error.message);
  const second = await sketch.request({ command: "render-start", jobId: "second", name: "second", steps: [] }).then(() => false, (error) => error.message);
  const running = (await sketch.request({ command: "get-state" })).rendering;

  await render;

  if (!/Busy/.test(refused)) throw new Error(`regenerate wasn't refused: ${refused}`);
  if (!/Busy/.test(second)) throw new Error(`a second render wasn't refused: ${second}`);
  if (running !== true) throw new Error("get-state didn't say rendering");

  const after = await sketch.request({ command: "get-state" });
  if (after.rendering !== false) throw new Error("still rendering after done");
});

await check("cancel: a render stops and the sketch works again", async () => {
  const { steps } = generateTimelapseSteps({ sketchDataObject: original, seed: 1, fps: 5 });
  const render = runRender({ sketch, params: { name: "check-cancel", fps: 5, steps, broll: [], record: false } });
  const outcome = render.then(() => "finished", (error) => error.message);

  await sleep(1500);
  await cancelRender(sketch);

  const message = await outcome;

  if (!/Cancelled/.test(message)) throw new Error(`unexpected outcome: ${message}`);

  await sketch.request({ command: "reset" });
});

await check("record: a timelapse and b-roll become two videos", async () => {
  const fps = 10;
  const brollFps = 20;
  const { steps, frames } = generateTimelapseSteps({ sketchDataObject: small, seed: 7, fps });
  const broll = buildBrollPresets({ sketchDataObject: small, seconds: 1, fps: brollFps }).slice(0, 2);
  const progress = [];
  const done = await runRender({
    sketch,
    params: { name: "check-record", fps, brollFps, seed: small.seed, steps, broll },
    onProgress: (data) => progress.push(data),
  });
  const dir = path.join(RENDERS_DIR, "check-record");
  const timelapse = probe(path.join(dir, "timelapse.mp4"));
  const brollVideo = probe(path.join(dir, "broll.mp4"));
  const size = `${state.width}x${state.height}`;

  if (`${timelapse.width}x${timelapse.height}` !== size) throw new Error(`timelapse is ${timelapse.width}x${timelapse.height}`);
  if (Number(timelapse.nb_read_frames) !== frames) throw new Error(`timelapse has ${timelapse.nb_read_frames} frames, expected ${frames}`);
  if (Number(brollVideo.nb_read_frames) !== 2 * brollFps) throw new Error(`broll has ${brollVideo.nb_read_frames} frames, expected ${2 * brollFps}`);
  if (timelapse.r_frame_rate !== `${fps}/1` || brollVideo.r_frame_rate !== `${brollFps}/1`) throw new Error("wrong frame rates");
  if (timelapse.codec_name !== "h264" || timelapse.pix_fmt !== "yuv420p") throw new Error("unexpected codec");
  if (!progress.some(({ phase }) => phase === "timelapse") || done.files.length !== 2) throw new Error("missing progress or files");

  return `${size}, ${timelapse.nb_read_frames}+${brollVideo.nb_read_frames} frames`;
});

await check("package: PackageJob builds the videos, files and manifest", async () => {
  const store = new ExportStore({ dir: path.join(scratch, "package-exports"), log: () => {} });

  fs.mkdirSync(store.dir, { recursive: true });
  fs.writeFileSync(path.join(store.dir, "1_sketch.json"), JSON.stringify(small));

  const job = new PackageJob({
    sketch,
    store,
    dirs: { renders: RENDERS_DIR, packages: path.join(scratch, "packages"), font: "unused", waifu2x: path.join(scratch, "no-waifu2x") },
    onProgress: () => {},
  });
  const { packageDir, files } = await job.run({
    sketchDataObject: { id: "check-package", name: "check package" },
    exportId: "1_sketch",
    socialText: "hello",
    options: { fps: 10, brollFps: 20, speed: 5 },
  });
  const promo = probe(path.join(packageDir, "check-package_promo.mp4"));

  for (const file of ["raw-timelapse.mp4", "timelapse.mp4", "timelapse-vertical.mp4", "broll.mp4", "promo.mp4", "sketch.pde", "sketchDataObject.json", "social.txt", "render.json"]) {
    if (!files.includes(`check-package_${file}`)) throw new Error(`missing check-package_${file}`);
  }

  const vertical = probe(path.join(packageDir, "check-package_timelapse-vertical.mp4"));
  const manifest = JSON.parse(fs.readFileSync(path.join(packageDir, "check-package_render.json"), "utf8"));

  return `${files.length} files, promo ${promo.nb_read_frames} frames, vertical ${vertical.width}x${vertical.height}, seed ${manifest.seed}`;
});

sketch.stop();
fs.rmSync(scratch, { recursive: true, force: true });
for (const name of ["check-rebuild", "check-busy", "check-cancel", "check-record", "check-package"]) {
  fs.rmSync(path.join(RENDERS_DIR, name), { recursive: true, force: true });
}

const failed = checks.filter((passed) => !passed).length;

console.log(`${checks.length - failed}/${checks.length} render checks passed`);
process.exit(failed ? 1 : 0);
