# Headless oavp in a container

Runs the real oavp sketch (Processing P3D) on a virtual display (Xvfb) with Mesa software OpenGL, so it
needs no monitor and no desktop session. The sketch's websocket is published on `localhost:6287`, which is
exactly where the webui (`./oavp webui`) looks. The container only publishes it on `127.0.0.1`.

```
brew install colima docker && colima start      # any Docker runtime works
./oavp headless                                 # foreground, Ctrl+C to stop
./oavp headless --size 3840x2160 --smooth 2 --detach
./oavp headless stop
```

By default the repo is mounted at `/work` (exports are sent over the websocket and saved by the webui, not written by the sketch) and your Processing
sketchbook `libraries/` folder is mounted read-only, so nothing is baked into the image except Processing.

`./oavp headless --sealed` runs `oavp-headless-sealed` instead (`Dockerfile.sealed`, built `FROM oavp-headless`): `src/` and the
required libraries are copied in, `OAVP_SRC` points the entrypoint at them, the websocket token goes in with `-e OAVP_SKETCH_TOKEN`
(visible to `docker inspect` on that machine) and the only mount is `renders/` at `/renders` (`OAVP_RENDERS_DIR`). The image is
rebuilt when a hash of `src/` differs from its `oavp.src` label; after changing a library or `docker/entrypoint.sh` use `--rebuild`
(which also rebuilds the base image).

Resource limits and idle behaviour (all in `./oavp headless --help`): `--memory`/`--cpus`/`--heap`, the sketch's soft idle
(`--idle-pause`, `src/idle.pde`) and its dead-man switch (`--idle-exit`). The webui's hard idle (`docker stop` when no page is connected) is
`./oavp webui --supervise`, see `tools/webui/services/supervisor`.

## Checks

With a headless container running (`tools/webui` needs `npm ci` once):

```
cd tools/webui
node headless-checks/screenshot.mjs /tmp/a.png                       # request a screenshot over the forwarded port
node headless-checks/load.mjs ../../exports/10_sketch.json /tmp/b.png # load a saved export with the webui's own helper
node headless-checks/webui.mjs /tmp/c.png                            # needs `./oavp webui` running: connect, Regenerate, a socket command, Dump Prefab and the Sandbox through the webui, like the page does
node headless-checks/regenerate.mjs 40 250 /tmp/d.png                # 40 "Regenerate" commands 250ms apart, each must get an ok result
node headless-checks/export.mjs                                      # load every saved sketch, export it back and compare (saved into a temp dir, not exports/)
node headless-checks/render.mjs                                      # render jobs: golden rebuild, busy, cancel, recording (ffprobe), a whole package
node headless-checks/idle.mjs                                        # start with `./oavp headless --detach --idle-pause 5 --idle-exit 25`: soft pause (CPU), wake, dead-man exit
node headless-checks/supervise.mjs                                   # with `./oavp webui --supervise --idle-stop 20` and no container: a page wakes it, leaving stops it
node headless-checks/protocol.mjs                                    # hello, state, results with ids, tagged screenshots, pong, errors
```

## Things that bit us (idle)

- `noLoop()` alone doesn't idle the sketch: Processing's GL surface still presents a frame on every animator tick, which on llvmpipe
  cost 140% of a core at 1080p while "paused". The sketch also calls `surface.pauseThread()` (and `resumeThread()` on wake), which
  brought the paused container to ~1.5% CPU.
- Pings aren't activity (the webui pings every second), otherwise nothing would ever go idle; they do feed the dead-man switch.

## What was proven (Apple M4 Pro, Colima aarch64 VM)

- P3D creates an OpenGL 4.5 context on Mesa llvmpipe under Xvfb and renders correctly.
- A real saved export (`exports/10_sketch.json`) renders to the same composition and palette as the PNG
  rendered on the Mac.
- A screenshot request through the published port returns a valid PNG in ~130-230 ms.
- The webui connects to the containerised sketch (even if it starts first, or the container restarts) and relays screenshots to the browser.
- Boot to first frame: ~0.9 s after JVM start.

Software rendering speed on that machine, real scene (`10_sketch`), `--profile` numbers:

| Canvas | Smoothing | Rate |
|-|-|-|
| 1080x864 | 8 | ~27.7 fps |
| 3840x2160 | 2 | ~10.6 fps |

## Things that bit us (and why the setup looks the way it does)

- **`./oavp build` on the Mac is not enough to know the container compiles.** The Mac builds with Processing 4.2, the
  container with 4.4.10, whose newer Java made `boolean record;` a syntax error (`record` is a Java keyword now):
  the container exited right after start with "Syntax Error ... near boolean record". Run the container after
  touching the sketch.
- **The websocket library refuses messages over 64 KB** (Jetty's default text message limit, "Frame is too large",
  and the sketch then logs "Ignoring malformed socket message"). Render steps are therefore sent in pieces
  (`render-steps`, see `src/render.pde`). Anything else that can get big must do the same.
- **ffmpeg is in the image** (`apt install ffmpeg`, for render jobs). If `docker build` stalls on "load metadata for
  docker.io/library/ubuntu:24.04" and ends with `DeadlineExceeded`, it's the registry lookup, not the Dockerfile (a retry later worked): retry,
  or `docker exec oavp-headless apt-get install -y ffmpeg` and `docker commit` as a stopgap.

- **A failing command used to shut the whole sketch down.** `debugError()` prints an exception and then calls
  `exit()`, and the socket command loop used it, so one exception in any command exited the app (container exit
  code 0, "Shutting down" in the log, nothing else). The loop now uses `logError()`, reports the failure to the caller
  in the command's `result`, and keeps running.
- **Four palettes are not 5 colors long** (10, 10, 19 and 20 of 1009). `shuffleAccents()` copied the active palette
  into a fixed `color[5]`, so picking one of them (about 0.4% of Regenerates) threw `ArrayIndexOutOfBoundsException`.
  Fixed by sizing the buffer to the palette. This, plus the item above, is the "Regenerate sometimes kills the
  sketch" bug. `randomize-palette` x1200 now succeeds every time.
- **The bundled websockets library (2015) only calls `webSocketServerEvent(String)`.** `webSocketConnectEvent` and
  `webSocketDisconnectEvent` were never called (they were dead code), so the sketch can't greet a new connection.
  The webui sends `{ "command": "hello" }` when it connects instead.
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

- The webui page was loaded in headless Chrome against the container (it connected, showed the sketch as
  connected and rendered the screenshot), but a person has not clicked through every control.
- The sketch websocket's secret path (`/commands/<token>`) was tested for 404 without or with a wrong token and a
  working connection with the right one. The token is in `.oavp-token` in the mounted repo, so with a container
  that doesn't mount the repo you need to pass `OAVP_SKETCH_TOKEN` as an environment variable instead.
- That `docker stop` runs oavp's shutdown hook (the container exits within a second, but the hook's log lines
  never show up). Nothing needs flushing in the container today.
- The `amd64` build path (`TARGETARCH=amd64`, for an x86 homelab box) is written but has never been built.
- Processing 4.4 on macOS: the Mac still runs 4.2. oavp compiles on both, but runtime behaviour on 4.4 was
  only exercised in the container.
