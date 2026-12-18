<img src="https://nafeu.github.io/oavp/oavp-logo-banner.png"/>

A custom editor with scriptable objects to help build audio visualizers and generative art. Built with [Processing Java](https://processing.org), along with the Minim, Ani and ControlP5 libraries.

# Setup and Installation

1. Download and install the [Processing IDE](https://processing.org/download/).
2. In the Processing IDE, go to `Tools` > `Install "processing-java"`.

   <img src="https://nafeu.github.io/oavp/oavp-install-processing-java.png"/>

3. Go to `Sketch` > `Import Library` and install the following libraries:
   - [`Ani`](http://www.looksgood.de/libraries/Ani/)
   - [`Minim`](https://code.compartmental.net/minim/)
   - [`ControlP5`](https://sojamo.de/libraries/controlP5/)
   - [`Video`](https://processing.org/reference/libraries/video/index.html)
   - [`webSockets`](https://github.com/alexandrainst/processing_websockets)

   <img src="https://nafeu.github.io/oavp/oavp-add-library.png"/>

4. Clone the repo and check that everything is in place:

   ```
   git clone https://github.com/nafeu/oavp.git
   cd oavp
   ./oavp doctor
   ```

The first `./oavp run` creates `src/sketch.pde` from `sample-sketch.txt` for you. That file is your own sketch, so edit it freely.

## Running

`./oavp` wraps `processing-java`:

```
./oavp                          # launch the sketch
./oavp run --display 2          # fullscreen on display 2 (default is 1)
./oavp run --size 3840x2160     # fixed-size window instead of fullscreen (e.g. 4K exports)
./oavp run --smooth 4           # anti-aliasing samples (default 8, 0 turns it off)
./oavp run --no-edit            # start with the editor hidden (edit mode is on by default)
./oavp run --no-audio           # don't open the audio input (no mic prompt)
./oavp run --webui              # also serve the web app (off by default)
./oavp run --profile            # print per-frame timings every 5s
./oavp build                    # compile check only, no window
./oavp webui                    # serve the web app for a sketch that is already running
./oavp doctor                   # check processing-java, libraries and node
./oavp export                   # export a standalone macOS app
./oavp help                     # full option list
```

Quit with `cmd + q` or `ctrl + c`. Both shut the sketch (and the webui, if it was started) down cleanly. Set `OAVP_DRY_RUN=1` to print the underlying `processing-java` command instead of running it.

You can also open `src` in the Processing IDE and run it from there, or use [`processing-sublime`](https://github.com/b-g/processing-sublime) or this [vscode plugin](https://marketplace.visualstudio.com/items?itemName=Tobiah.language-pde).

### The webui

The webui is a node app (see `.node-version`) that serves the web app in `tools/webui` (controls, viewer, prefab editor). It generates sketches, loads saved exports and shows screenshots from the sketch. It never opens a window itself, just open the URL in a browser. Saved sketches live in `exports/` as `<n>_sketch.json` (everything needed to rebuild the sketch) and `<n>_sketch.png`; the Export button and Ctrl+S in edit mode both save through the webui (the sketch itself writes no files). The Sandbox page runs a concept map you write in the browser, and Dump Prefab turns the sketch's objects into presets for the Prefab Editor; both go over the websocket too.

```
./oavp run --webui                    # the sketch window, plus the webui at http://127.0.0.1:3001
./oavp webui                          # only the webui, for a sketch that is already running (or the headless container)
./oavp webui --port 4000              # other port (or OAVP_WEBUI_PORT)
./oavp webui --sketch-url ws://127.0.0.1:6287/commands   # where the sketch is (or OAVP_SKETCH_URL)
```

- The first run installs its npm dependencies.
- The browser only talks to the webui, over one websocket on the same origin (`/ws`). The webui passes commands on to the sketch and sends screenshots back.
- The webui can start before the sketch and keeps retrying until it is up, and it reconnects if the sketch restarts. The page shows whether the sketch is connected (add `?options=all` to see the status lines).
- The sketch's websocket is only reachable at `/commands/<token>`, where the token is the contents of `.oavp-token` (created by `./oavp`, or by the sketch if you start it from the Processing IDE; git-ignored, keep it private). Web pages you visit can open websockets to `localhost`, and the sketch's websocket library can't check who connects, so the secret lives in the path. Set `OAVP_SKETCH_TOKEN` to override it.
- The webui listens on `127.0.0.1` only. To expose it, set `OAVP_WEBUI_HOST` deliberately, and put authentication in front of it (the plan is a Cloudflare tunnel with Access, see `webui-plan.md`).
- Packaging a sketch from the viewer (`/api/package`) only works for requests made directly on this machine, not through a proxy or tunnel.

### Packaging

The viewer's Package button asks the running sketch (a local window or `./oavp headless`) to "draw" the saved sketch again, step by step, the way you would in the editor, and records it: a timelapse (30 fps, with the editor showing) and the camera b-roll (60 fps). The sketch pipes raw frames into `ffmpeg`, so it needs `ffmpeg` on its PATH (it is in the headless image). The webui then speeds the timelapse up (10x), makes the vertical version, joins timelapse and b-roll into `promo.mp4`, and collects everything in `packages/<id>/`, together with the Processing source (`<id>_sketch.pde`, generated from the saved json), the json, the social text and `<id>_render.json` (the seed and settings, so the same video can be rendered again). If `tools/lib/waifu2x-ncnn-vulkan` exists the original image is also upscaled, cropped to the print sizes and watermarked.

- The recording never depends on how fast the machine is: it plays steps frame by frame, so the same sketch and seed give the same video.
- The sketch window must be the size you want to record (1920x1080 by default in headless, `./oavp run --size 3840x2160` for 4K).
- A render replaces whatever is in the sketch, and the sketch refuses other commands until it is done (cancel with the Package button's `/api/package/cancel`). A render nobody follows for a minute stops by itself.
- Videos are written to `renders/<id>/` (`OAVP_RENDERS_DIR` to change it), packages to `packages/` (`OAVP_PACKAGES_DIR`).
- The websocket only accepts pages from its own origin, so other websites can't drive your sketch through it. Set `OAVP_WEBUI_ALLOWED_ORIGINS` (comma separated) to allow another.

## Headless mode (no display)

`./oavp headless` runs the real sketch inside a Linux container on a virtual display with software OpenGL. It needs no monitor or desktop session, so it also works on a server. The sketch's websocket is published on `127.0.0.1:6287` (this machine only), which is where the webui looks by default.

```
brew install colima docker && colima start   # once; any Docker runtime works
./oavp headless                              # foreground, ctrl + c to stop
./oavp headless --size 3840x2160 --smooth 2 --detach
./oavp headless stop                         # stop a detached container
```

- The first run builds the `oavp-headless` image (it downloads Processing, about 250MB). Pass `--rebuild` to rebuild it.
- Options: `--size WxH` (default 1920x1080, 16:9), `--smooth N` (default 8, 2 to 4 is faster with software rendering) and `--profile`.
- The sketch runs with `--no-audio --no-edit`, so there's no editor overlay and the audio analysis stays silent.
- The repo is mounted into the container and your Processing `libraries` folder is mounted read-only. With `--sealed` nothing of the repo is mounted: the sketch and its libraries are baked into a second image (`oavp-headless-sealed`, rebuilt automatically when `src/` changes) and only `renders/` is shared, which is what you want on a server.
- Unattended defaults: the container is capped at `--memory 3g` (swap included, so a leak ends in an out-of-memory kill rather than a slow machine), `--cpus 2` and a JVM heap of `--heap 2g`; the sketch stops drawing after `--idle-pause 60` seconds without commands (CPU drops to about 1%; any command wakes it, a running render never pauses) and exits after `--idle-exit 300` seconds without hearing from the webui. `0` turns the last two off. These can also be set with `OAVP_HEADLESS_MEMORY`, `OAVP_HEADLESS_CPUS`, `OAVP_HEADLESS_HEAP`, `OAVP_IDLE_PAUSE` and `OAVP_IDLE_EXIT`.
- `./oavp webui --supervise` lets the webui own the container: opening the page starts it ("waking up" on the page), and with no page connected for `--idle-stop` seconds (default 600, and never during a render or a package build) it stops it. A running container is adopted, and it is stopped when the webui exits. Options for the container go in `--headless-args "--size 3840x2160 --sealed"`. The page has Wake and Sleep buttons.
- To drive it, run `./oavp webui` on the host and open `http://127.0.0.1:3001`. The protocol checks in `tools/webui/headless-checks/` talk to the container too. The webui can start before the container or restart without it.
- Software rendering is much slower than a GPU. On an Apple M4 Pro, a real scene ran at about 28 fps at 1080x864 (smoothing 8) and about 11 fps at 3840x2160 (smoothing 2). That's plenty for static exports and slow for heavy 3D animation.

More detail and known caveats are in [`docker/README.md`](docker/README.md).

## Creating & Running Sketches

Edit mode is on by default once the sketch has loaded (use `--no-edit` to start without it). Press `e` to toggle it. Refer to the keybindings table below for usage instructions:

| Key | Description | Usage |
|-|-|-|
| `e` | Toggle edit mode |  |
| `n` | Create new object | `↕` then `enter` to select an object to create |
| `[` | Select previous object in list |  |
| `]` | Select next object in list |  |
| `d` | Duplicate selected object |  |
| `w` | Delete selected object (cannot delete special objects like `Camera` or `Background`) |  |
| `q` | Toggle snap grid intensity | toggle between *low*, *medium*, *high* or *disabled* |
| `m` | Select Move Tool: Move object origin in xyz dimensions | `↔` to move in **x** dimension<br />`↕` to move in **y** dimension<br />`↕` + `shift` to move in **z** dimension |
| `s` | Select Resize Tool: Resize the object (only applies to a few objects, use **transform** option otherwise) | `↕` to change **s** value |
| `t` | Select Transform Tool: Transform object width, height or length | `↔` to change **w**<br />`↕` to change **h**<br />`↕` + `shift` to change **l** |
| `r` | Select Rotate Tool: Rotate object around xyz dimensions | `↔` to change **xr**<br />`↕` to change **yr**<br />`↕` + `shift` to change **zr** |
| `c` | Select Colour Tool: Change object stroke and fill colours | `↔` to change selected colour<br />`↕` to change selected palette<br />`enter` to apply selection to stroke<br />`shift` + `enter` to apply selection to fill<br />`ctrl` + `enter` to apply selection to stroke and fill<br />`delete/backspace` to remove stroke<br />`shift` + `delete/backspace` to remove fill<br />`ctrl` + `delete/backspace` reset colours<br />`backslash` to select random palette<br />`shift` + `backslash` to apply random stroke and fill combination from selected palette |
| `b` | Select Weight Tool: Change object's stroke weight | `↕` to change **strokeWeight** |
| `z` | Select Modifiers Tool: Augment or animate object properties with different modifier types | `↕` to select an object property<br />`↔` to change value<br />`enter` to select modifier type |
| `v` | Select Variation Tool: Select different object variation | `↕` to change object variation (only applies to some objects) |
| `p` | Select Params Tool: Change additional object parameters (only applies to some objects) | `↕` to select an object parameter<br />`↔` to change value |
| `o` | Select Mod Delay Tool: Change frame delay for modifiers (animations or augmentations) | `↕` to change **modDelay** |
| `a` | Select Iter Count Tool: Change number of object iterations being drawn | `↕` to change **i** |
| `i` | Select Iterations Tool: Augment object properties based on which iteration is being drawn with an iteration function | `↕` to select an object property<br />`↔` to change value<br />`enter` to select iteration function |
| `x` | Export sketch to console |  |
| `y` | Take screenshot | _\*only works if not in edit mode_ |

# Documentation

Check out the full guide and docs available [at the repo's wiki here](https://github.com/nafeu/oavp/wiki). Documentation is a still a huge work-in-progress and I would greatly appreciate if anyone was interested in helping out. PRs are welcome!

*The wiki docs are outdated and due for an overhaul. Prefer this README for setup and CLI usage.*

## Presets

Presets are triggered from numbers `1-9` on the keyboard outside of edit mode.

To activate editor sequences like the `queueFauxTimelapse` function, add `thread("queueFauxTimelapse");` in the `setupSketchPostEditor` function body in your `sketch.pde` file:

```
void setupSketchPostEditor() {
  thread("queueFauxTimelapse");
}
```

## Credits

Nafeu Nasir

## License

MIT
