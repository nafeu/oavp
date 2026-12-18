# oavp refactor plan

> Historical. The commander was later renamed the **webui** (`--commander` is now `--webui`, `tools/commander` is
> `tools/webui`). See `webui-plan.md`.

Goals: a cleaner and more manageable `src.pde`, a smoother CLI workflow, and a faster boot.
Constraint: stay inside what the Processing (PDE) environment allows. No conversion to plain `.java` projects.

## Decisions (confirmed)

1. The deprecated video-render path is **deleted**.
2. The fullscreen display selection moves to a **CLI flag**, with a default (display 1).
3. The Node commander is **not launched by default**. It only launches with a CLI flag.
4. Converting the `.pde` tabs to real `.java` classes is **out of scope**.

## Verification approach

- `processing-java --sketch=$PWD/src --output=<scratch dir> --force --build` is a headless compile check. It takes about 2s and needs no display.
- Runtime checks (window opens, editor works) need a human look at the real window.
- Each phase is one commit.

## Findings (baseline, before any changes)

- `src.pde` (~600 lines) mixed imports, globals, `setup`/`draw`, the video-render path, boot, key handling, default entities, camera and background, and the Node server lifecycle.
- `src.pde` must keep its name. The sketch folder is `src`, and Processing requires the main tab to match.
- `loadApplication` held `synchronized(this)` during a `delay(500)`, and `draw()` is `synchronized`, so the UI froze for 500ms on purpose.
- Node started only after loading finished, and the commander's websocket client (`tools/webui/index.mjs`) has no reconnect. Starting Node earlier needs a reconnect first.
- Boot also creates three 64pt fonts, builds the whole ControlP5 GUI, autoloads every `.png/.jpg/.svg/.mov` in `src/data`, and runs `smooth(8)` on a fullscreen P3D window.
- `processing-java --run` starts a JVM for the Commander, then preprocesses and compiles, then starts a second JVM for the sketch.
- The default-entity list was duplicated in `setupPreSketchDefaults` and `setGlobalDurations`.
- `isInitializing` and `loadingDelay` were dead or wasteful state.
- Nothing in `tools/webui` depends on the `DISPLAY_SETTINGS_START/END` comment markers in `src.pde`.

---

## Phase 0: baseline (measure first)

- Add a small boot timer that logs `[ oavp ] boot: <stage> +Nms`.
- Record current numbers for: JVM start, window shown, load finished, Node ready.
- Every later speed-up is judged against these numbers.
- Status: the timer itself is added in Phase 1 (`boot.pde`). Baseline numbers need a real run on your display.

## Phase 1: refactor `src.pde` (no intended behavior change)

**Status: code done, headless build passes. Needs a runtime check on your display (see "Runtime check" below).**

`src.pde` keeps only the imports, core globals, `settings`, `setup`, `draw` and the fatal-error helper. The rest moves out:

| New home | Contents |
|-|-|
| `boot.pde` | `loadApplication` split into stages, asset autoload, boot timer |
| `defaults.pde` | data-driven default entities, `setGlobalDurations`, `updateSketchDefaults`, `drawSketchDefaults`, post-sketch defaults |
| `camera.pde` | `drawCamera` and `drawBackground` |
| `events.pde` | `keyPressed`, mouse callbacks, `movieEvent`, `handleEvents` |
| `nodeServer.pde` | start, stop, shutdown |

Also in this phase:
- Delete the video-render path: the `draw()` branch, `reader`, `videoExport`, `firstRender`, `ENABLE_VIDEO_RENDER`, the `updateEntities(config, ...)` overload, `analysis.readAnalysis` and the `com.hamoid` import.
- Remove the 500ms `delay` and the lock around it. `loaded` becomes `volatile`.
- One `fatal(where, e)` helper replaces the repeated `debugError; stopNodeServer; exit`.
- Remove dead state (`isInitializing`, `loadingDelay`, the unused `cameraVariable`).
- `fullScreen` and `smooth` move into an explicit `settings()`.

## Phase 2: smoother CLI

**Status: launcher, `--display` and `--commander` are done and the build passes. The two timing items at the end (the direct-JVM fast path and rebuild skipping) are deferred until Phase 0 numbers exist. Needs a runtime check, see below.**

A root-level `./oavp` launcher:

- `./oavp run [--display N] [--commander]` launches the sketch.
  - `--display N` selects the fullscreen display. The default is 1.
  - `--commander` starts the Node commander. By default it does not start.
  - Flags reach the sketch as `args` through `processing-java --run`, and `settings()` reads them.
- `./oavp doctor` reports what is missing.
- `./oavp build` runs a headless compile.
- `./oavp export` wraps `tools/scripts/export-app.sh`.
- First-run checks:
  - Create `src/sketch.pde` from `sample-sketch.txt` if it is missing.
  - Run `npm ci` in `tools/webui` if `node_modules` is missing and `--commander` is used.
  - Check that `processing-java` and the libraries exist.
- Update the README to use the new commands.
- Fast path (optional, measured before it is kept):
  - Build once, then start the bundled JDK 17 directly on the compiled classes.
  - Skip the rebuild when a hash of the `.pde` files is unchanged.

## Phase 3: boot-time wins (each measured against Phase 0)

**Status (partial):**
- Done: `--smooth=N` (default unchanged at 8), and per-stage and per-asset boot timings in the console.
- Baseline from a real run (`./oavp run --display 2`, smooth 8): JVM to window about 1.1s, editor GUI build 837ms, loader about 390ms (mic open 207ms, image decode 92ms, websocket 64ms), first frame at about 2.36s since JVM start. A `--smooth 4` run was about 1.8s, but every stage was faster in that run (including ones smooth can't affect), so that is mostly warm caches and not proof of a smooth effect.
- Done after that baseline: a background system-font scan started from `settings()` (`createFont` scans all system fonts on first use, which is the suspected cause of the slow GUI build), and the loader's GUI-independent stages now run while the main thread builds the editor GUI (a latch gates `runSketchSetup` and the editor). Both need to be confirmed with fresh timings.
- Deferred until timings are collected: lazy asset loading (`src/data` currently only has two PNGs, so there is little to gain), the JVM CDS archive (`processing-java --run` can't pass JVM flags, so it would need the direct-JVM launch path from Phase 2), and the commander reconnect. The commander now only runs with `--commander` and already starts at the end of loading, so starting it earlier gains little.

1. Lazy or opt-in asset autoload. A `.mov` is the likely worst case.
2. Configurable `smooth()`.
3. Defer the ControlP5 GUI build and the font creation until edit mode is first used, or move them into the loader thread.
4. Add a reconnect to the commander's websocket client, so Node can start in parallel with loading when `--commander` is used.
5. JVM CDS archive (`-XX:ArchiveClassesAtExit`), kept only if it measures as a win.

## Phase 4: runtime performance (profile first)

**Status (partial):**
- Done: `OavpVariable.val()` no longer does 3-5 reflective `getDeclaredField` lookups plus string concatenation on every call. The `Field` handles are cached per property. A standalone benchmark on the bundled JDK measured about 100ns per call before and 24ns after (about 4x). That is only noticeable in scenes with many thousands of `val()` calls per frame, for example high iteration counts.
- Done: `./oavp run --profile` prints the average `update`, `draw` and `editor` time per frame, the worst frame, and fps every 5s. Use it on a real scene to decide what to optimize next.
- Checked and not worth doing: the per-frame string-keyed `HashMap` lookups (`entities.getPulser("beat-pulser")`, `objects.get("camera")`) cost about tens of nanoseconds each, so caching them gains little.
- Done: screenshots sent to the commander are encoded in memory instead of through `temp_screenshot.png` (the PNG round trip was checked in a standalone harness).
- Static export support: `./oavp run --size WxH` opens a fixed-size window (for example `3840x2160` for 4K) instead of fullscreen. It replaces the commented-out 4K line in `settings()` that had to be edited by hand.
- Performance is fine for now, since the focus is static exports. Revisit the items below when the 3D animation logic is reworked. They depend on `--profile` numbers from a heavy scene: retained-mode `PShape` for static geometry and asynchronous `saveFrame` recording.

Candidates:
- Cache the string-keyed lookups that run every frame, like `entities.getPulser("beat-pulser")` and `objects.get("camera")`.
- Pre-parse the palette hex strings instead of calling `unhex("FF"+substring)` per frame.
- Use retained-mode `PShape` for static geometry (muqarnas, shapes).
- Make `saveFrame` recording asynchronous.
- Send screenshots without writing a temp file.

## Added on request (on branch `refactor/src-cleanup`)

- Graceful shutdown (`shutdown.pde`): a JVM shutdown hook plus a `dispose()` override. Cmd+Q, Ctrl+C, `exit()` and fatal errors all stop the node commander (with a 2s timeout, then a forced kill) and stop Minim.
- Edit mode is on by default at launch, and the `--no-edit` flag starts with it hidden (`cli.pde`). Run it with `processing-java --sketch=src --run --no-edit`.
- Phase 2 note: Processing's own `--display=N` is a `PApplet.main()` option, and `processing-java --run` only forwards sketch arguments, so the sketch parses its own `--display=N` (`cli.pde`).

## Removed on request

- The `Lyrics` object and all FiraCode font registration (`FONT_REGULAR`, `FONT_BOLD`, `FONT_THIN`, `FONT_SIZE`, `FONT_SCALE`, the `weight*()` methods and the three `createFont` calls). They never loaded on a clean install, and nothing used Bold or Thin. `OavpText` itself stays, using Processing's default font.

## Headless / container runtime (spike branch)

See `docker/README.md`. Summary: oavp runs headlessly in a Linux container (Xvfb + Mesa llvmpipe, Processing 4.4.10),
the commander talks to it unchanged over a published port 6287, and screenshots come back through the commander's own code
paths. Sketch changes it required: a silent-analysis fallback when there is no audio device (`--no-audio`), `Ani.to` calls
routed through `OavpAni.java` (Processing 4.4's preprocessor rejects `.to(`), and screenshots captured before the editor
overlay is drawn (previews no longer include the editor UI).

## Out of scope

Converting the `.pde` tabs to `.java` classes (the old Phase 5). Possibly later, if oavp is ever made substantially more portable.

## Follow-ups noted during Phase 1

- Done: the `ANALYZE_AUDIO` pipeline (`analyzeAudioFile`, the `.deep-analysis.txt` writer, MIDI parsing, `OavpEvent` and the `isEventOn`/`isEventOff`/`getEvent` API, and the related config fields) was removed. Its only consumer was the video-render path. It needs a rewrite if offline analysis is ever wanted again.
- Done: the `quantized-*` default entities, `analysis.isQuantizedOnset()` and the commented-out quantized modifier code were removed. They never fired, because nothing set `isQuantizedOnset` in live mode.

## Runtime check for Phase 1 (needs a human)

Run the sketch and confirm:
- The loading screen appears, then the sketch loads, and the console shows the `[ oavp ] boot: ...` timings.
- `e` enters edit mode, and `1`-`4` and the spacebar still respond outside edit mode.
- `y` saves a screenshot, and the camera and background behave as before.
- The node commander still starts (it is still unconditional until Phase 2).
- Edit mode is already on when the first frame appears, and `--no-edit` hides it.
- Cmd+Q closes the window, and the console shows `Shutting down...` then `Shutdown complete.`. No `node` process is left behind (`pgrep -fl index.mjs`).

## Runtime check for Phase 2 (needs a human)

- `./oavp` launches. The node commander does **not** start (`pgrep -fl index.mjs` is empty).
- `./oavp run --commander` starts the commander, and Cmd+Q stops it.
- `./oavp run --display 2` opens on the second display, and an invalid display falls back to the default.
- `./oavp run --no-edit` starts with the editor hidden.
