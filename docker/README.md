# Headless oavp in a container

Runs the real oavp sketch (Processing P3D) on a virtual display (Xvfb) with Mesa software OpenGL, so it
needs no monitor and no desktop session. The sketch's websocket is published on `localhost:6287`, which is
exactly where the commander (and its browser UI) already look, so the commander works unchanged.

```
brew install colima docker && colima start      # any Docker runtime works
./oavp headless                                 # foreground, Ctrl+C to stop
./oavp headless --size 3840x2160 --smooth 2 --detach
./oavp headless stop
```

The repo is mounted at `/work` (the sketch writes `../tools/commander/export.txt` etc.) and your Processing
sketchbook `libraries/` folder is mounted read-only, so nothing is baked into the image except Processing.

## Checks

With a headless container running (`tools/commander` needs `npm ci` once):

```
cd tools/commander
node headless-checks/screenshot.mjs /tmp/a.png                       # request a screenshot over the forwarded port
node headless-checks/load.mjs ../../exports/10_sketch.json /tmp/b.png # load a saved export with the commander's own helper
node headless-checks/relay.mjs /tmp/c.png                            # commander Node relay (:3002) forwards the screenshot
node headless-checks/regenerate.mjs 40 250 /tmp/d.png                # 40 "Regenerate" commands 250ms apart, must not crash
```

## What was proven (Apple M4 Pro, Colima aarch64 VM)

- P3D creates an OpenGL 4.5 context on Mesa llvmpipe under Xvfb and renders correctly.
- A real saved export (`exports/10_sketch.json`) renders to the same composition and palette as the PNG
  rendered on the Mac.
- A screenshot request through the published port returns a valid PNG in ~130-230 ms.
- The commander's Node services connect to the containerised sketch and relay screenshots to their clients.
- Boot to first frame: ~0.9 s after JVM start.

Software rendering speed on that machine, real scene (`10_sketch`), `--profile` numbers:

| Canvas | Smoothing | Rate |
|-|-|-|
| 1080x864 | 8 | ~27.7 fps |
| 3840x2160 | 2 | ~10.6 fps |

## Things that bit us (and why the setup looks the way it does)

- **Socket commands must run on the draw thread.** The websocket library calls `webSocketServerEvent` on a
  Jetty thread. `regenerate`/`load`/etc. rebuild `objects` and touch ControlP5 while the draw thread is mid-frame
  (`noLoop()` doesn't stop a running frame), which threw `ConcurrentModificationException` and shut the sketch
  down after a few clicks of Regenerate. Commands are now queued and applied at the start of the next frame
  (`runPendingSocketCommands` in `src/websockets.pde`). `headless-checks/regenerate.mjs` reproduces the crash on
  the old code (the socket dies after ~5 commands).

- **Processing must be 4.4+.** 4.2/4.3 bundle JOGL 2.4, which segfaults (`glXQueryDrawable` via a null
  function pointer) while creating its first GLX context against Mesa 25. 4.4+ bundles JOGL 2.5, which works.
- **Processing 4.4's preprocessor rejects any `.to(` call** (`Ani.to(...)` failed with "Missing name near").
  All `Ani.to` calls go through `src/OavpAni.java`, a plain `.java` tab that skips the preprocessor. Processing
  4.2 on the Mac builds the same code.
- **PID 1 matters.** `xvfb-run` waits for a SIGUSR1 from Xvfb that PID 1 drops, so the container hung with no
  output. `tini -g` fixes it and forwards `docker stop` to the whole process group.
- **No audio device** in the container: oavp falls back to a silent analysis (`--no-audio` forces it).
- **Colima only mounts your home directory** (and `/tmp/colima`). Mount paths elsewhere silently come up empty.
- A JVM crash writes a ~1 GB core file into the mounted repo, so the entrypoint sets `ulimit -c 0`.
- The `video` library has no linux-aarch64 natives ("does not run on this architecture"). That is harmless
  unless a `.mov` is in `src/data`.

## Not verified

- The commander's *browser UI* was not loaded against the container. Its JavaScript hardcodes
  `ws://localhost:6287/commands` and `ws://localhost:3002`, so it works on one machine, but it will need a
  gateway/relative URLs before it can be served from another host.
- That `docker stop` runs oavp's shutdown hook (the container exits within a second, but the hook's log lines
  never show up). Nothing needs flushing in the container today.
- The `amd64` build path (`TARGETARCH=amd64`, for an x86 homelab box) is written but has never been built.
- Processing 4.4 on macOS: the Mac still runs 4.2. oavp compiles on both, but runtime behaviour on 4.4 was
  only exercised in the container.
