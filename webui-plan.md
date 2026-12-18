# oavp webui plan

Status: **proposal, nothing implemented yet.** Written 2026-12-17 after the headless Docker spike
(see `docker/README.md`) and the Regenerate crash fix (`1b96a9a`).

## Decisions made

- **Retire `exports/*.txt` as a format.** Verified on 2026-12-17: for all 24 saved exports (each has a `.txt`,
  `.json` and `.png`), parsing the `.txt` with the current `buildSketchDataObject` gives exactly the same objects,
  properties, colors and seed as the `.json`. The `.json` is a superset (it also holds `name`, `id`, `tags`,
  `generatorObject`, print offsets) and uses only properties known to `OAVP_OBJECT_PROPERTIES`, so it can rebuild a
  scene on its own (the `load` command already does, and the spike rendered `10_sketch.json` faithfully). The `.txt`
  survives only as input to a one-off conversion, and node generates any `.pde` text from the JSON when needed.
- **Sandbox concept map moves into the UI**, and the file watch is deleted.
- **Idle timings:** 60 s soft idle (`noLoop`), 10 min hard idle (`docker stop`), both configurable.
- **The timelapse/package pipeline stops rewriting `src/sketch.pde`.** Node sends the steps to the running sketch
  as a JSON payload over the websocket and triggers frame recording there. See "Render jobs" below.
- **Nothing outside this repo reads `export.txt`, `target.txt` or `default.txt`**, so they can all go.
- **Render throughput is not a constraint.** A 30 minute render is fine. What matters is that it runs as a
  background job with progress, cancel and no timeouts, not how fast it is.
- **The timelapse is reproducible from a seed** (same sketch + same seed = same steps = same video).
- **Raw frames are piped into ffmpeg**, and the **speed-up stays an ffmpeg filter** (`setpts`), not baked into the steps.
- **The broll speed bug is fixed** (see below), with tests. The full visual check happens in phase 5.

## Goals

1. Rename the "commander" to **webui**. It never opens a window on its own. `--webui` (and `./oavp webui`)
   serves the web app on a configurable port.
2. Reach it at `https://oavp.nafeu.com` (Cloudflare tunnel + Access with Google login). It talks to the
   headless sketch container and the node app on the Mac mini.
3. The headless container must not hog resources: pause when idle, stop when unused, bounded memory.
4. Replace the file-dump hand-offs between the sketch and node with a proper websocket protocol.

Constraint (unchanged): stay inside what the Processing (PDE) environment allows. `.java` tabs are fine
(`src/OavpAni.java` already exists), but no conversion to a plain Java project.

## Progress

- **Phase 1 (rename and serve): done on branch `feature/webui`.** The directory is `tools/webui`, the flag is
  `--webui`, `./oavp webui` serves it standalone, there is no webview, the browser uses one same-origin `/ws`, the
  webui binds `127.0.0.1`, the sketch port is published on `127.0.0.1` only, the webui retries until the sketch is
  up, the websocket rejects cross-site pages, `save-sketch` is path-safe and `/api/package` is local-only with
  validated ids. Verified against the headless container (see `tools/webui/headless-checks/webui.mjs`) and with the
  real page in headless Chrome. `preset-builder-result` is now sent to the browsers (it used to go to the sketch).
- **Sketch websocket token: done.** The websockets library can't check Origin or headers, so the secret is the
  websocket path, `/commands/<token>` (`src/token.pde`, `tools/webui/services/sketch-token`). Source: env
  `OAVP_SKETCH_TOKEN`, else `.oavp-token` in the repo root (created by `./oavp`, or by the sketch from the IDE).
  A wrong or missing token gets a 404. The webui re-reads it on every reconnect and never logs it (Jetty's INFO log,
  which printed the path, is turned down). A container that doesn't mount the repo (phase 6) must get
  `OAVP_SKETCH_TOKEN` through `docker run -e`.

- **Phase 2 (protocol and `SketchClient`): done.** Requests keep the existing shape, `{ command, id?, ...params }`
  (a simplification of the `type`-based envelope proposed below, since renaming every command bought nothing). The
  sketch replies with `{ v: 1, type: "result", id, command, ok, data | error }` once the command was applied, tags the
  screenshot it triggers with the same `id` and a `reason`, and emits `hello`, `state` and `pong` events
  (`src/protocol.pde`). `SketchClient.request()` returns a promise for the result (timeouts, errors, disconnects reject),
  keeps the latest `hello`/`state` for pages that connect late, and reconnects a sketch that stops answering pings.
  `/api/command` now waits for the sketch's result before answering, and fails with 502 instead of reporting success
  for a command the sketch refused. Pages get hello, state and results for their own ids. Bugs found and fixed on the
  way: the sketch exited on any failing command (`debugError()` calls `exit()`), and 4 of 1009 palettes aren't 5
  colors long, which crashed `shuffleAccents()` (see `docker/README.md`). Checks: `headless-checks/protocol.mjs`,
  `regenerate.mjs`, `webui.mjs`.
- **Phase 3 (exports over the socket): done.** The `export` command makes the sketch answer with
  `{ snapshot, image }` (the scene as data built by `OavpEditor.buildSnapshot`, plus the frame as a png data url); Ctrl+S
  in edit mode sends the same as an `export` event. Nothing is written to disk by the sketch any more. The webui's
  `ExportStore` (`services/export-store`) numbers and writes `exports/<n>_sketch.json` + `.png` atomically, one write at a
  time; `POST /api/export` (the Export button) and Ctrl+S both go through it and pages get `export-saved` (never the
  payload). The generator's last objects live in memory (`services/session`) instead of `genobj.json` and are stored in the
  saved json as `generatorObject`, and loading a sketch makes its own `generatorObject` current. The `.txt` format is gone:
  `sketchDataObjectToPde` (`services/sketch-data/pde.mjs`) regenerates the Processing source from the json for packaging
  (`package.sh` no longer copies `<n>_sketch.txt`). Verified: all 24 local exports regenerate to identical source
  (`headless-checks/pde-roundtrip.mjs`), and all 24 survive load → export in the container with the same seed, colors,
  objects and properties (`headless-checks/export.mjs`; the camera's w/h and the background's stroke/fill are ignored
  because load doesn't apply them and they're never drawn). `webui.mjs` also covers `/api/export`, the served picture and
  the viewer when started with `OAVP_EXPORTS_DIR` pointing at a scratch directory. Not covered by a check: Ctrl+S itself
  (needs a window), and running `/api/package` end to end (needs ffmpeg and the old Processing flow).
  Still to do from this phase's original list: the legacy `.txt` → json parser (`buildSketchDataObject`) stays in
  `filewatch-event-handlers` only for old exports, to be removed with that service in phase 4.
  Update: the parser moved to `services/sketch-data/legacy-text.mjs`, only used by `npm run migrate-exports`.
- **Phase 4 (prefab dump and sandbox over the socket, filewatch deleted): done.** `dump-prefab` now returns the sketch's
  objects in its result instead of writing `target.txt`; `POST /api/prefab-dump` (the Dump Prefab button) turns them
  into presets (`services/prefab`, diffing against `OAVP_OBJECT_PROPERTIES` defaults, so `default.txt` is gone) and keeps
  the prefab editor text in memory (`GET /api/preset-dump`, no `preset-dump.txt`). Pages get one `preset-builder-result`
  holding every preset (it used to be one message per preset, so the data panel only ever showed the last). The
  sandbox is a page (`/sandbox`: textarea, kept in the browser's localStorage, Ctrl/Cmd+Enter runs it) that posts the
  concept map to `POST /api/sandbox`; a map that doesn't parse is a 400 with the reason instead of an exception. The
  whole `filewatch-event-handlers` service, `fs.watch`, `compareFiles` and the `diff` dependency are deleted, and the
  sketch's keyboard dumps (X, comma) only print and copy to the clipboard. `/api/sandbox` is refused for proxied
  requests: concept map values are `eval`ed, so it stays local until a safe expression evaluator replaces `eval`
  (needed before `oavp.nafeu.com` can offer it, phase 7). The same `eval` runs in the generator, but only on the
  repo's own concept maps. Verified in the container with `headless-checks/webui.mjs` (prefab dump, sandbox, broken map).
  `concept-maps-sandbox.txt` is no longer read; paste its content into the Sandbox page.
- **Phase 5 (render jobs): done, except the container's own `renders/` mount (phase 6).** `/api/package` no longer
  rewrites `src/sketch.pde` or runs `package.sh` (deleted). The sketch has a step interpreter (`src/render.pde`) that
  runs on the draw thread at the start of each frame, one frame at a time, so a render doesn't depend on speed, and
  pipes raw frames (captured after the editor overlay, like the old `saveFrame`) into an `ffmpeg` it starts itself.
  Names only ever travel as data. `render-steps` (chunks, because the websocket library drops messages over 64 KB),
  `render-start`, `render-cancel`; events `render-progress` and `render-done`; `get-state` reports `rendering`. While a
  job runs other commands are refused ("Busy"), and a job nobody is pinging for 60 s stops itself (a first dead-man
  switch for phase 6). The generator (`editor-sequence-generator`) is now seeded (`seedrandom`, no `Math.random`, no
  module-level counter) and returns data steps with pauses counted in frames at the job's fps; the b-roll is sent as
  parameters and the sketch computes the easing. `PackageJob` (`services/package-job`) replaces `package.sh`: render,
  speed-up, vertical, promo (ffmpeg through `spawn` argument arrays, the watermark label escaped for all three
  parsers and checked against real ffmpeg), the package folder with the generated `.pde`, json, social text and a
  `_render.json` manifest (seed and settings), then optional print sizes when waifu2x exists. `POST /api/package`
  answers 202 and streams `package-progress` / `package-done` over the websocket; `POST /api/package/cancel`.
  Verified in the container (`headless-checks/render.mjs`): the steps rebuild a saved sketch exactly (the golden test,
  2762 frames at ~126 frames/s without recording), commands are refused while rendering, cancel works, a recording
  comes out as two h264 videos with the right size, frame counts and frame rates, and a whole package is built.
  I also looked at frames from a real render (create menu, editor with overlay, b-roll without it).
  Bugs found on the way (all in the old generator, all fixed, with tests): b-roll speed tags had no effect (fixed
  earlier); `i` counted by 2 and stopped one short of an even target (videos ended on i=29 for a saved 30); `*ModType`
  properties were walked as numbers and became the string "NaN"; a property missing from the saved sketch was "set" to
  `undefined`.
  Not done / notes: `size` must match the sketch's window (a job reports the mismatch; it can't resize, so 4K means
  starting oavp at 4K); a render replaces the scene (nothing is restored afterwards); a shape whose creation opens a
  modal fails the job instead of hanging; the container still gets the repo mounted at `/work`, so `renders/` is
  `/work/renders` (the dedicated mount came with phase 6, `--sealed`); the first two image builds stalled on the registry lookup; a retry built the image from the Dockerfile and
  the checks pass on it (ffmpeg 6.1.1); waifu2x print sizes weren't run (the binary exists on the Mac, the check skips it).
  The pause lengths (30 ms / 500 ms / 1250 ms / 5 s) became 1 / 15 / 38 / 150 frames at 30 fps, so timelapses should
  look like the old ones; the b-roll is 10 s per preset at 60 fps as before, but from reading the old generated code it
  recorded about 599 frames per preset (not measured) and this one records 600.

- **Phase 6 (supervisor and idle): done.**
  Sketch (`src/idle.pde`, flags `--idle-pause=S` and `--idle-exit=S`, both off unless given, so a desktop window never
  pauses or quits): soft idle stops drawing after S seconds without a command (pings don't count, a render job, pending
  export/screenshot or queued command blocks it); a command from the websocket thread wakes it under a lock so it can't
  be queued after the pause; state events carry `paused`, and a state is sent on resume. `noLoop()` alone left the
  container at 140% CPU (the GL surface still presents every animator tick), so it also calls `surface.pauseThread()` /
  `resumeThread()`: ~1.5% CPU paused, wake in ~90 ms. Dead-man: a daemon thread exits the sketch when nothing at all was
  heard for S seconds (clock starts when the websocket comes up) and halts the JVM 10 s later if the exit stalls.
  Launcher: `./oavp headless` now defaults to `--memory 3g` (swap capped to the same), `--cpus 2`, `-Xmx2g`
  (`JAVA_TOOL_OPTIONS`), `--idle-pause 60`, `--idle-exit 300` (all overridable by flag or env). `--sealed` builds
  `oavp-headless-sealed` (`docker/Dockerfile.sealed`: `src/` and the required libraries baked in, rebuilt when a hash
  of `src/` changes) and mounts only `renders/`; the token goes in with `-e OAVP_SKETCH_TOKEN`. Webui
  (`services/supervisor`, enabled by `./oavp webui --supervise [--idle-stop S] [--headless-args "..."]`): states
  stopped / starting / running / stopping / failed; a page connecting to a stopped container wakes it, a failed start
  is retried only by the page's Wake button; hard idle (default 600 s) when no page is connected and no render or
  package job is active; adopts an already running container; notices it vanishing; fails fast when the container
  exits while starting (compile error) or never says hello; stops the container when the webui shuts down. The page
  gets `supervisor-status` messages and Wake/Sleep buttons (`wake`/`sleep` commands are handled by the hub, never sent
  to the sketch). Checks: `headless-checks/idle.mjs`, `supervise.mjs` and render.mjs/protocol.mjs against the sealed
  image all pass; jest 17 suites / 135 tests.
  Not done / notes: no periodic recycle (every hard idle already restarts the JVM); the hard idle counts open pages,
  so a forgotten tab keeps a (paused, ~600 MB) container alive; the token is visible in `docker inspect` for the sealed
  container; adopting a container started by hand with different options keeps those options; the supervisor only
  talks to the local docker CLI.

## Where we are today (before phase 1)

```
Browser ──ws://localhost:6287──▶ sketch            (commands, direct)
Browser ──ws://localhost:3002──▶ node relay ◀──ws── sketch  (screenshots, relayed)
Browser ──http://localhost:3001─▶ node (express)   (UI + /api/*)
node    ◀── fs.watch on tools/webui/* ── sketch writes files there
```

### File-based hand-offs (the tech debt)

| File | Written by | Read by | What it really is |
|-|-|-|-|
| `export.txt` | sketch `exportSketchToFile()` | node `handleExportFileEvent` | the scene serialised as **Processing source code** (`objects.add(...).set(...)`) |
| `export.png` | sketch `save()` | node `handleExportImageEvent` | the screenshot for that export |
| `genobj.json` | node (`emitGeneratedSketchToServer`) | node (same event) | "the last generated objects", kept as state **in a file** and glued onto the export as `//GENOBJ:` |
| `exports/N_sketch.txt/.png/.json` | node (copies, after 100s of ms debounce) | node `getSketchDataObjects` / viewer | the library of saved sketches. The `.json` is built by **regex-parsing the Processing source back** (`buildSketchDataObject`) |
| `target.txt` + `default.txt` | sketch `exportObjectData()` / `exportAllObjectData()` | node `compareFiles` (line diff) | "dump the selected object". It diffs the file against a default to find what changed, then formats a preset line |
| `preset-dump.txt` | node | node `GET /api/preset-dump` | prefab text for the prefab editor |
| `concept-maps-sandbox.txt` | you, by hand | node `fs.watch` → emits a `sandbox` command | a live-coding loop for concept maps |

Other hacks found while reading the code:

- `setupFilewatchEventHandlers(ws)` receives `ws`, the node-to-**sketch** client socket, not the set of
  browser clients. So `preset-builder-result` messages appear to be sent to the sketch, which logs
  "command not recognized". The page's data panel listens for them on `:3002`. Needs verifying.
- The export "protocol" is a timer: debounce, `countFiles(...) + 1`, then copy. Two exports close together can
  race or collide on a filename.
- `fs.watch` over a Colima bind mount is untested, and it requires the container to mount the repo
  read-write. It also stops working if the sketch and node ever run on different machines.
- The browser opens a socket straight to the sketch (`main.js`), so none of this can work through a tunnel.

### Security findings (must be fixed before anything is exposed, even behind Access)

- `POST /api/save-sketch` writes `../../exports/${filename}.json` with `filename` from the request body. That is
  path traversal.
- `POST /api/package` overwrites `src/sketch.pde` with generated Processing code, launches the whole app to
  record it, then spawns `package.sh`. The generated code interpolates object names straight into source
  (`objects.add("${args.name}", ...)`), so a crafted name is code injection into a sketch that then runs on the host.
  `package.sh` also passes the sketch name to `ffmpeg drawtext` through the shell. Replaced by render jobs (below).
- `./oavp headless` publishes `-p 6287:6287`, which binds all interfaces. Anyone on the LAN can drive the sketch
  with no auth. (The Processing websockets library binds all interfaces for a local run too.)
- The express server has no auth of its own.

## Target architecture

```
Browser ──https/wss──▶ Cloudflare Access (Google) ──▶ cloudflared (Mac mini)
                                                            │
                                                     webui (node, 127.0.0.1:3001)
                                                     ├─ static UI + REST (/api/*)
                                                     ├─ ONE browser websocket (/ws)
                                                     ├─ SketchClient  ──ws──▶ 127.0.0.1:6287
                                                     ├─ ExportStore (exports on disk, atomic writes)
                                                     └─ Supervisor (docker CLI: start/stop the container)
                                                            │
                                                     oavp-headless container (no repo mount needed)
```

- The browser only ever talks to webui, on the same origin, with relative URLs. Port 3002 disappears.
- No filesystem coupling between sketch and node. Everything is a message.
- Webui works the same whether the sketch is a local Processing window (`./oavp run --webui`) or the container.
  The only difference is whether the supervisor is enabled.

## Sketch ⇄ node protocol (replaces the file dumps)

Today the socket carries ad-hoc JSON (`{command, ...}` in, `{type: "screenshot", data}` out). Proposal: one small,
versioned envelope in both directions.

```jsonc
// node → sketch (request)
{ "v": 1, "id": "k3f9", "type": "export.request", "params": { "includeImage": true } }

// sketch → node (result of that request, or an error)
{ "v": 1, "id": "k3f9", "type": "export.result", "ok": true,
  "data": { "snapshot": { ... }, "image": "data:image/png;base64,..." } }

// sketch → node (unsolicited events)
{ "v": 1, "type": "screenshot", "reason": "regenerate", "id": "…", "data": "data:image/png;base64,..." }
{ "v": 1, "type": "state", "data": { "loaded": true, "editMode": false, "objectCount": 37, "size": [1920,1080], "fps": 27.8 } }
```

### What the sketch returns

**`snapshot`**, a structured JSON scene, built in Java from `OavpVariable` instead of formatted as source code:

```jsonc
{ "date": "…", "seed": 42, "palette": "#aaa,#bbb,…",
  "colors": { "background": {"int": -1, "value": "#FFFFFF"}, "accentA": {…}, … },
  "objects": [ { "name": "Rectangle_horizon_…", "shape": "Rectangle",
                 "properties": [ {"property":"x","value":0}, … ] } ] }   // same shape as exports/*.json today
```

That is already the shape of `exports/*.json`, so the viewer, `load`, `reseed` and `package` keep working. The only
thing that goes away is node regex-parsing Processing code to get there.

| Today | Replacement |
|-|-|
| `export-sketch` → `export.txt` + `export.png` → debounce → copy | `export.request` → one `export.result` containing `snapshot` + PNG. Node saves `exports/N.json` + `N.png` itself, atomically, with a counter it owns. No timers. |
| `genobj.json` glued on as `//GENOBJ:` | webui keeps the last generator output in memory (and stores it in the saved JSON as `generatorObject`, as today) |
| `dump-prefab` → `target.txt` diffed against `default.txt` | `selection.request {scope: "active" \| "all"}` → `selection.result` with the snapshot of those objects. Node formats the preset line from JSON, diffing against `OAVP_OBJECT_PROPERTIES` defaults, which it already does. `default.txt`/`target.txt` are deleted |
| `preset-dump.txt` | webui writes it itself, or returns it in the HTTP response and skips the file |
| `concept-maps-sandbox.txt` `fs.watch` | a "Sandbox" panel in the UI (textarea → `POST /api/sandbox`). The file watch is deleted. (Keep a `--watch-sandbox` dev flag only if you still want to edit it in a text editor) |
| `//DATE:` / `//PALETTE:` / `//SEED:` comments | plain JSON fields |

The `.pde`-format sketch text (`void setupSketch() { objects.add(...) }`) is still useful for running a saved
sketch inside Processing. Node already generates one for `package` (`generateTimelapse`), so node can produce it from
the JSON. The sketch no longer needs to know that format.

### Correlation and acks

- Every request carries an `id`. The sketch echoes it on the result and on the screenshot it triggers. The UI can show
  a spinner until the screenshot for *its* command arrives, instead of guessing (today `/api/command` returns
  before the sketch has done anything).
- Commands are already applied on the draw thread since `1b96a9a`. The `ack` is sent after the command ran and
  the frame drew, so the order is deterministic.
- Errors become messages (`{ok: false, error}`) instead of a log line and a hung UI.
- Keep `ping`, and add a `hello` with `{protocol: 1, app: "oavp", version}` on connect so webui can detect a
  mismatched sketch.

### Backwards compatibility

For one phase the sketch accepts both the old `{command: ...}` messages and the new envelope. The old file outputs
stay behind a flag until webui no longer reads them, so each phase leaves a working app.

## Render jobs: timelapse and packaging over the socket

### How it works today (`/api/package`)

1. Node's `generateTimelapse` turns a saved sketch JSON into a list of **macros**
   (`create`, `create-default`, `switch-tool`, `set {property, value}`, `delay {ms}`), then stringifies them into
   Processing source: one function per object full of `editor.externalDirectEdit(...)` and `delay(ms)` calls,
   plus the broll camera-animation arrays (600 floats per preset, written out as literals).
2. That text overwrites `src/sketch.pde`, then `package.sh` launches the whole app (`processing-java --run`).
3. In the app, a background thread plays the macros in **wall-clock time** while `draw()` calls `saveFrame()` every
   frame into `package-export-files/timelapse-######.png` (and later `broll-######.png`), then `closeApplication()`.
4. `package.sh` stitches the PNGs with ffmpeg: speed-up (`setpts=0.1*PTS`), a 9:16 vertical version, concatenates
   timelapse + broll into `_promo.mp4`. It then copies the export files, upscales with `waifu2x-ncnn-vulkan`,
   crops the print sizes, watermarks them, and `open`s the folder in Finder.

The macro list is already structured data, and the only step that turns it into Processing code is
`getEditorMacrosFromSortedSteps`. So the change is to stop at the list and send it.

### Proposed

```jsonc
// node → sketch
{ "v": 1, "id": "r17", "type": "render.start",
  "params": {
    "kind": "timelapse",
    "fps": 30, "size": [1920, 1080],
    "seed": 42,
    "steps": [
      { "op": "create-default", "name": "background" },
      { "op": "create", "shape": "Rectangle", "name": "Rectangle_horizon_…" },
      { "op": "switch-tool", "tool": 3 },
      { "op": "set", "property": "y", "type": "int", "value": 40000 },
      { "op": "hold", "frames": 2 }
      // …
    ],
    "broll": [ { "preset": "…", "frames": 600, "easing": "easeOutCubic", "orientation": "forward", "modValue": 1000 } ]
  } }

// sketch → node
{ "v": 1, "id": "r17", "type": "render.progress", "data": { "phase": "timelapse", "frame": 840, "total": 3100 } }
{ "v": 1, "id": "r17", "type": "render.done", "ok": true, "data": { "files": ["timelapse.mp4", "broll.mp4"], "frames": 3700 } }
// node → sketch: { "type": "render.cancel", "id": "r17" }
```

- **Steps become data, not code.** The sketch has a small interpreter that maps each `op` onto the same editor calls
  the generated code made (`objects.add`, `editor.toggleCreateMode`, `setCreateModeSelectionIndex`,
  `handleExternalCreateModeSelection`, `switchTool`, `externalDirectEdit`). Names are never spliced into source,
  which closes the injection hole.
- **Deterministic timing.** The interpreter runs on the **draw thread**, one step per frame, with `hold` counted in
  frames. The wall-clock `delay(ms)` calls go away, so the video no longer depends on how fast the renderer is
  (software GL at 1080p will not match a Mac GPU). A `delay` of N ms becomes `N / (1000 / fps)` frames when the
  steps are generated. The speed-up is **not** baked in: the sketch records at the natural pace and the host
  applies `setpts` in the packaging step, as `package.sh` does today. It becomes a `speed` option on the job (default 10x).
- **Seeded.** `render.start` carries a `seed`. Node's generator takes a seeded RNG (the `seedrandom` package is
  already a dependency and the tests already use it) in place of its 11 `Math.random()` calls, and the module-level
  `approxTotalTimeMs` counter moves into the generator's return value. The same sketch JSON and seed always produce
  the same step list. The seed is stored in the package alongside the sketch JSON so a video can be re-rendered
  exactly. Reproducing the *frames* also relies on the sketch's own `setSketchSeed(seed)`, which `render.start` sets first.
- **Recording.** Frames are captured after `editor.drawIfEditMode()`, because the timelapse deliberately shows the
  editor UI being used. That is the opposite of commander screenshots, which are captured *before* the overlay.
  Edit mode must be on for the job (the job toggles it, as the old generated code did).
- **Broll** (`isAnimatingBroll`, the `brollInterpolation*` arrays) is sent as parameters (`frames`, `easing`,
  `orientation`, per-object `zMod`). The sketch computes the interpolation, since `linear`, `easeInQuad` and
  `easeOutCubic` are one-liners. The first version can render the timelapse only and add the broll job right after.
  - **Bug found and fixed (2026-12-17):** the old generator destructured each object's `zModValue` (the preset's
    `modValue` times the speed multiplier for tags like `camera^slowest` = 0.25, `fastest` = 5) and then wrote the
    preset's unscaled `modValue` instead, so the speed tags had **no effect** on broll videos. It now writes
    `zModValue` (`editor-sequence-generator/index.mjs`). `index.spec.mjs` has tests for every preset: a tagged object
    gets `modValue * multiplier`, `camera` gets the unscaled value, untagged objects are untouched. They failed before
    the fix (`-2000` instead of `-500`) and pass now. `Stationary` is 0 so it is unaffected. Broll videos
    rendered before this fix moved tagged objects at the unscaled speed, so re-rendering one will look different.
  - **Test plan for the rewrite (phase 5):** (1) keep these unit tests, pointed at the JSON `broll` params instead of
    generated code; (2) a golden test that, for one real saved sketch, the final object tree after the new step
    interpreter equals the tree after `load`; (3) render the broll for a sketch with a `camera^slowest` and a
    `camera^fastest` object and check by eye that the fast one moves faster; (4) compare `brollValue` per frame between
    the old arrays (`brollInterpolation*`) and the sketch's computed values for all 5 presets.
- **Stitching.** Two options:
  - *(recommended)* The sketch pipes raw frames into an `ffmpeg` child process **inside the container**
    (`-f rawvideo -pix_fmt rgba -s WxH -r fps -i - …`), so there are no thousands of PNGs to write and delete, and no PNG
    encode per frame (which is the slow part of `save()` at 1080p). Add `ffmpeg` to the image.
  - Keep PNG frames (`--keep-frames` debug flag) for when you want to inspect individual frames.
- **Getting the video out.** Videos are too big for websocket messages, so the container gets one narrow read-write
  mount, `OAVP_DATA_DIR/renders:/renders` (the repo no longer has to be mounted). `render.done` names the files, and
  webui serves them for download. If the sketch ever runs on another machine, webui fetches them over HTTP instead.
- **One job at a time**, gated by a state machine in the sketch (`idle → rendering → idle`). While a job runs:
  soft-idle `noLoop` is disabled, the container is not eligible for the hard-idle stop, commander screenshots and
  edits are rejected with a "busy" error, and `render.cancel` aborts cleanly (kill ffmpeg, restore scene).

### Packaging splits in two

| Part | Where | Notes |
|-|-|-|
| Timelapse and broll video | sketch in the container (`render.start`) | deterministic frames, ffmpeg inside the container |
| Speed-up, 9:16 vertical, concat into `_promo.mp4` | webui on the host, `ffmpeg` | pure video filters on the files in `renders/` |
| Print sizes, watermark, `waifu2x` upscale | webui on the host | needs the host's ffmpeg and the Vulkan `waifu2x` binary in `tools/lib`, so it only runs where those exist |
| `_sketch.pde`, `_sketchDataObject.json`, `_original.png` copied into the package | webui | the `.pde` is **generated from the JSON** now that `.txt` is retired |
| `open` the folder in Finder | removed | the UI lists the package's files for download instead |

`package.sh` becomes a node `PackageJob` that runs `ffmpeg` through `spawn` with argument arrays (never a shell string),
validates ids with `/^[\w-]+$/`, and keeps every path inside the data dir. Progress and errors stream to the UI
instead of only the terminal.

### Open questions for this part

- **Throughput** is not a constraint (see "Decisions made"). We should still log the achieved frames/second per job so
  the progress ETA is honest, and run jobs with no HTTP timeout (the express server's 15 min `setTimeout` goes away
  because the UI follows progress over the websocket).
- **Frame rate and size**: 30 fps timelapse and 60 fps broll as today, at 1920x1080 (which also matches the 9:16
  vertical crop that `package.sh` builds from a 16:9 source). Since speed doesn't matter, a 4K option is just a
  `size` parameter.

## Node-side standards (keeping it proportionate)

The goal is "less hacky", not a rewrite into a framework.

- **`config.mjs`**: one place for ports, host, sketch URL, data dir and timeouts, from env vars and CLI flags.
  Replaces cwd-relative paths like `"./"`, `"../../exports"` (which break unless node starts in `tools/webui`).
- **`SketchClient`** (an `EventEmitter`): connect with reconnect and backoff, `request(type, params, {timeout})`
  returning a promise, and `status` events (`connecting`, `ready`, `closed`). Replaces the module-global `ws` that
  is passed around and never reconnects.
- **One HTTP server**, with the browser websocket attached to it at `/ws` (the `ws` package already supports this).
  Heartbeat to the browser every ~30 s so Cloudflare doesn't drop idle sockets.
- **Routers by area** (`/api/sketch`, `/api/exports`, `/api/generate`, `/api/package`), not one 150-line file.
- **`ExportStore`**: the only code that touches `exports/`. Sanitised names, atomic temp-file + rename, an
  incrementing id guarded by a mutex. Fixes the path traversal and the filename race.
- **Validation** of incoming bodies and socket messages (e.g. `zod`) and **structured logging** (e.g. `pino`)
  replacing the `[ oavp-commander:... ]` printfs. Both are optional, so small PRs can add them later.
- **Graceful shutdown**: close sockets and servers on SIGINT/SIGTERM.
- **Tests** (jest is already configured): a fake sketch websocket server so `SketchClient`, the export flow and
  the supervisor can be tested without Processing. The `headless-checks/*.mjs` scripts become real integration tests.
- **Data dir**: `exports/`, `genobj` state, `preset-dump` etc. live under `OAVP_DATA_DIR` (default
  `./data`), not inside the repo tree. That matters for the Mac mini.

Not proposed: TypeScript, a bundler, or a frontend framework. The browser rewrite is a separate decision.

## Lifecycle and idle behaviour

Webui owns the policy, because only it can start the container again.

1. **Soft idle (default 60 s with no commands):** the sketch `noLoop()`s and redraws only on demand
   (`redraw()` when a command or screenshot request arrives). Idle CPU drops to about zero, since today the sketch
   renders continuously on llvmpipe. Animations freeze while paused, which suits static exports.
2. **Hard idle (default 10 min with no browser connected):** webui runs `docker stop`. The JVM exits and all of its
   memory is returned, so leaks can't accumulate. The next visit shows "waking up" while webui starts the
   container, waits for `hello`, then loads the scene.
3. **Safety nets:**
   - `docker run --rm --memory=2g --cpus=N`, plus a JVM `-Xmx` cap via `JAVA_TOOL_OPTIONS`.
   - The sketch exits on its own if no ping arrives for a couple of minutes (webui died). Node already pings every second.
   - Webui reconciles orphan `oavp-headless` containers on start (adopt or kill).
   - Optional recycle: stop and restart after N hours of cumulative uptime.
4. The Colima VM keeps a baseline of RAM. Cap it (`colima start --memory 4`). A Linux mini PC avoids the VM.

Cold start is **unmeasured**. The container's entrypoint compiles the sketch on every start, so it is probably a few
seconds on top of the ~0.9 s JVM-to-first-frame. If that is too slow, precompile into the image.

Shutdown note from the spike: `docker stop` exits the container, but the "Shutting down" hook log was never
observed. That is harmless today (nothing needs flushing), but verify it before relying on a graceful stop.

## Exposure (Cloudflare)

- `cloudflared` on the Mac mini maps `oavp.nafeu.com` to `http://127.0.0.1:3001`. Cloudflare Access policy: your
  Google account only. Websockets pass through Access and the tunnel.
- Webui binds to `127.0.0.1` only. In webui, also verify the `Cf-Access-Jwt-Assertion` JWT (defence in depth).
- The sketch port is published as `127.0.0.1:6287:6287`, never to the LAN.
- Remote-unsafe endpoints (anything that writes outside the data dir or spawns a shell) are removed or gated behind a
  local-only flag. After phase 5 `/api/package` is safe to expose: it sends data to the sketch and runs `ffmpeg`
  with argument arrays on validated ids.
- Run webui, `cloudflared` and Colima as launchd services.

## Phases

Each phase leaves a working app and can ship on its own.

1. **Rename and serve.** `commander` → `webui`, drop the `webview` dependency, `--webui` flag and `./oavp webui`
   command, configurable host/port, same-origin `/ws`, browser stops talking to `:6287` and `:3002`. Bind the
   sketch port to loopback. Fix the `save-sketch` traversal and disable `/api/package` until phase 5 replaces it
   (until then you can still package locally with the old flow from the Mac).
2. **Protocol + `SketchClient`.** Envelope, `hello`, request ids, acks, `state` event, reconnect. Old commands
   still accepted. Fake-sketch tests.
3. **Exports over the socket.** `export.request`/`result`, `ExportStore`, one-off migration of existing
   `exports/*.txt` into JSON (using the current regex parser one last time). Delete the `export.*` / `genobj.json`
   watchers and the sketch's file writes.
4. **Selection/prefab + sandbox over the socket/UI.** Delete `target.txt`, `default.txt`, `preset-dump.txt`
   plumbing and the whole `filewatch-event-handlers` service.
5. **Render jobs.** `render.start/progress/done/cancel`, the step interpreter and frame-stepped recording in the
   sketch, ffmpeg in the image, the `renders/` mount, node `PackageJob` replacing `package.sh`, `/api/package`
   rewritten on top of it. First measure frame throughput on one real sketch. Timelapse first, broll after.
6. **Supervisor and idle.** Docker lifecycle in webui, the status/wake UI, soft pause in the sketch, dead-man
   switch, memory caps. A running render job blocks soft and hard idle. The container no longer needs the repo
   mounted, only `renders/`.
7. **Cloudflare + launchd** on the Mac mini, Access policy, JWT check, heartbeat tuning.
8. **Cleanup.** Remove compatibility shims, update the README, decide on the browser UI rewrite.

## Still to confirm

- The sketch's local-window mode: keep `./oavp run --webui` as the way to get the UI there too? (Assumed yes.)
- Default render size/fps: 1080p at 30 fps (timelapse) and 60 fps (broll) as today, unless you want 4K by default.

## Unverified

- Whether the `preset-builder-result` panel works at all today (see "Other hacks").
- `fs.watch` behaviour over Colima mounts, which moot-points itself once the file hand-offs are gone.
- Container cold-start time end to end.
- Websocket behaviour through Cloudflare Access for long-lived sessions.
- Whether the editor-overlay frames look right under software GL (see "Render jobs"). Throughput itself no longer matters.
- Whether a deterministic one-step-per-frame replay looks as natural as the wall-clock replay does today. The
  hold lengths will need tuning by eye.
