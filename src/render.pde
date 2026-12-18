import java.io.BufferedOutputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;

// Render jobs: the sketch plays a list of steps that "draws" a saved sketch the way a person would in the editor
// (create an object, walk its properties to their values...), records every frame, and then animates the camera for
// the b-roll. Frames are piped to ffmpeg as raw video, so there are no image files.
//
//   webui -> sketch   { "command": "render-steps", "jobId": "r1", "steps": [ { "op": "hold", "frames": 38 }, ... ] }
//                       (as many times as needed: the websocket library refuses messages over 64 KB, so a long
//                       list of steps is sent in pieces and collected here)
//   webui -> sketch   { "command": "render-start", "id": "<request id>", "jobId": "r1", "name": "00042", "fps": 30,
//                       "brollFps": 60, "seed": 42, "size": [1920, 1080], "record": true,
//                       "broll": [ { "preset": "FixedForward", "frames": 600, "easing": "linear",
//                                    "orientation": "forward", "objects": { "camera": -2000 } } ] }
//                       (its own "steps" are used if there are no collected ones)
//   sketch -> webui   result for render-start right away: { "frames": { "timelapse": 6030, "broll": 3000 } }
//                     { "type": "render-progress", "data": { "id", "phase", "frame", "total", "fps" } }
//                     { "type": "render-done", "data": { "id", "ok", "error"?, "files": [...], "frames": {...}, "seconds" } }
//   webui -> sketch   { "command": "render-cancel" }
//
// Steps (see tools/webui/services/editor-sequence-generator):
//   hold { frames }                          nothing happens for this many frames (including the one the previous steps ran in)
//   edit-mode { on }                         create-default { name }                create-mode
//   select-shape { shape }                   create-object { name }                 switch-tool { tool }
//   set { property, type, value }
// Everything runs on the draw thread at the start of a frame, one frame at a time, so a render doesn't depend on how
// fast the machine is. Names only ever travel as data, they are never spliced into code.
//
// Videos are written to <renders dir>/<name>/timelapse.mp4 and broll.mp4. The renders dir is $OAVP_RENDERS_DIR,
// or ../renders next to src/. The speed-up, the vertical version and the promo are made by the webui afterwards.
// A job replaces the current scene. While it runs, other commands are refused (except hello, get-state and render-cancel).

final int RENDER_PHASE_STEPS = 0;
final int RENDER_PHASE_BROLL = 1;
final int RENDER_FRAME_RATE_UNLIMITED = 1000;
final int RENDER_DEFAULT_FRAME_RATE = 30;
final int RENDER_ORPHAN_TIMEOUT_MS = 60000;

class RenderJob {
  String id;
  String name;
  boolean shouldRecord;
  int fps;
  int brollFps;
  JSONArray steps;
  JSONArray broll;

  int phase = RENDER_PHASE_STEPS;

  int cursor = 0;
  int wait = 0;

  int brollPreset = -1;
  int brollFrame = 0;

  int timelapseFrames = 0;
  int brollFrames = 0;
  int timelapseTotal = 0;
  int brollTotal = 0;

  File outputDirectory;
  Process ffmpeg;
  OutputStream ffmpegInput;
  byte[] frameBytes;

  ArrayList<String> files = new ArrayList<String>();
  long startedAt;
  long phaseStartedAt;
  long lastProgressAt;
}

RenderJob renderJob = null; // draw thread only

// Steps received with render-steps, waiting for render-start.
String stagedRenderJobId = null;
JSONArray stagedRenderSteps = new JSONArray();
final int MAX_RENDER_STEPS = 1000000;

void stageRenderSteps(JSONObject message) {
  String jobId = message.getString("jobId", null);
  JSONArray steps = message.getJSONArray("steps");

  if (jobId == null || steps == null) {
    throw new RuntimeException("render-steps needs a jobId and steps.");
  }

  if (!jobId.equals(stagedRenderJobId)) {
    stagedRenderJobId = jobId;
    stagedRenderSteps = new JSONArray();
  }

  if (stagedRenderSteps.size() + steps.size() > MAX_RENDER_STEPS) {
    stagedRenderJobId = null;
    stagedRenderSteps = new JSONArray();
    throw new RuntimeException("Too many render steps.");
  }

  for (int i = 0; i < steps.size(); i++) {
    stagedRenderSteps.append(steps.getJSONObject(i));
  }
}

boolean isRendering() {
  return renderJob != null;
}

File renderRootDirectory() {
  String fromEnvironment = System.getenv("OAVP_RENDERS_DIR");

  if (fromEnvironment != null && fromEnvironment.length() > 0) {
    return new File(fromEnvironment);
  }

  return new File(sketchPath("") + "../renders");
}

boolean isAllowedWhileRendering(String command) {
  return command.equals("hello") || command.equals("get-state") || command.equals("render-cancel")
    || command.equals("request-screenshot");
}

// ---- starting ---------------------------------------------------------------------------------------------------

JSONObject startRenderJob(JSONObject message) {
  if (renderJob != null) {
    throw new RuntimeException("A render is already running (" + renderJob.id + ").");
  }

  String id = message.getString("jobId", message.getString("id", null));
  String name = message.getString("name", id);

  if (id == null || !isValidRenderName(name)) {
    throw new RuntimeException("A render needs an id and a name made of letters, numbers, - and _.");
  }

  JSONArray steps = message.getJSONArray("steps");

  if (steps == null && id.equals(stagedRenderJobId)) {
    steps = stagedRenderSteps;
  }

  stagedRenderJobId = null;
  stagedRenderSteps = new JSONArray();

  if (steps == null) {
    throw new RuntimeException("A render needs steps.");
  }

  JSONArray size = message.getJSONArray("size");

  if (size != null && (size.getInt(0) != width || size.getInt(1) != height)) {
    throw new RuntimeException("The sketch is " + width + "x" + height + ", not " + size.getInt(0) + "x" + size.getInt(1)
      + ". Start oavp with that size.");
  }

  if (pixelWidth != width || pixelHeight != height) {
    throw new RuntimeException("Rendering needs pixelDensity 1.");
  }

  RenderJob job = new RenderJob();
  job.id = id;
  job.name = name;
  job.shouldRecord = message.getBoolean("record", true);
  job.fps = constrain(message.getInt("fps", 30), 1, 240);
  job.brollFps = constrain(message.getInt("brollFps", 60), 1, 240);
  job.steps = steps;
  job.broll = message.getJSONArray("broll") != null ? message.getJSONArray("broll") : new JSONArray();
  job.timelapseTotal = countStepFrames(steps);

  for (int i = 0; i < job.broll.size(); i++) {
    job.brollTotal += job.broll.getJSONObject(i).getInt("frames");
  }

  if (job.shouldRecord) {
    job.outputDirectory = new File(renderRootDirectory(), name);
    job.outputDirectory.mkdirs();
    startRenderEncoder(job, "timelapse", job.fps);
  }

  // The job starts from a clean scene, like a fresh start.
  if (editor.isCreateMode) { editor.toggleCreateMode(); }
  if (editor.isEditModeOn()) { editor.toggleEditMode(); }
  objects.removeAll();
  objects.resetBackground();
  objects.resetCamera();
  resetPaletteToDefaults();
  setSketchSeed(message.getInt("seed", SEED));
  brollValue = 0;

  job.startedAt = millis();
  job.phaseStartedAt = job.startedAt;
  renderJob = job;
  frameRate(RENDER_FRAME_RATE_UNLIMITED);
  println("[ oavp ] Render " + id + " started: " + job.timelapseTotal + " + " + job.brollTotal + " frames"
    + (job.shouldRecord ? "" : " (not recording)"));
  sendState();

  JSONObject frames = new JSONObject();
  frames.setInt("timelapse", job.timelapseTotal);
  frames.setInt("broll", job.brollTotal);
  JSONObject data = new JSONObject();
  data.setJSONObject("frames", frames);

  return data;
}

boolean isValidRenderName(String name) {
  return name != null && name.length() > 0 && name.length() <= 64 && name.matches("[A-Za-z0-9_-]+");
}

// Frames a list of steps takes: the sum of its holds, plus the frame the trailing steps run in.
int countStepFrames(JSONArray steps) {
  int total = 0;
  boolean lastWasHold = false;

  for (int i = 0; i < steps.size(); i++) {
    JSONObject step = steps.getJSONObject(i);

    if (step.getString("op").equals("hold")) {
      total += max(1, step.getInt("frames"));
      lastWasHold = true;
    } else {
      lastWasHold = false;
    }
  }

  return lastWasHold ? total : total + 1;
}

// ---- running ----------------------------------------------------------------------------------------------------

// Start of every frame, after the socket commands.
void runRenderJobBeforeFrame() {
  RenderJob job = renderJob;

  if (job == null) {
    return;
  }

  // The webui pings every second. If nothing has been heard for a minute nobody is following this render
  // (the webui died or lost the connection), so don't keep a headless container busy for nothing.
  if (millis() - lastSocketMessageMillis > RENDER_ORPHAN_TIMEOUT_MS) {
    println("[ oavp ] Render " + job.id + " stopped: nothing connected to follow it.");
    finishRenderJob(job, false, "Nothing was connected to follow the render for a minute.");
    return;
  }

  try {
    if (job.phase == RENDER_PHASE_STEPS) {
      stepRenderTimelapse(job);
    }

    if (renderJob == job && job.phase == RENDER_PHASE_BROLL) {
      stepRenderBroll(job);
    }
  } catch (Exception e) {
    println("[ oavp ] Render " + job.id + " failed");
    logError(e);
    finishRenderJob(job, false, String.valueOf(e.getMessage() != null ? e.getMessage() : e));
  }
}

void stepRenderTimelapse(RenderJob job) throws Exception {
  if (job.wait > 0) {
    job.wait -= 1;
    return;
  }

  if (job.cursor >= job.steps.size()) {
    endRenderTimelapse(job);
    return;
  }

  while (job.cursor < job.steps.size()) {
    JSONObject step = job.steps.getJSONObject(job.cursor);
    job.cursor += 1;

    if (step.getString("op").equals("hold")) {
      job.wait = max(1, step.getInt("frames")) - 1;
      break;
    }

    applyRenderStep(step);
  }
}

void applyRenderStep(JSONObject step) {
  String op = step.getString("op");

  if (op.equals("edit-mode")) {
    if (editor.isEditModeOn() != step.getBoolean("on")) {
      editor.toggleEditMode();
    }
  }

  else if (op.equals("create-default")) {
    objects.replace(step.getString("name"), "OavpObject");
  }

  else if (op.equals("create-mode")) {
    editor.toggleCreateMode();
  }

  else if (op.equals("select-shape")) {
    String shape = step.getString("shape");
    int index = editor.selectableObjects.indexOf(shape);

    if (index < 0) {
      throw new RuntimeException("Unknown shape: " + shape);
    }

    editor.setCreateModeSelectionIndex(index);
  }

  else if (op.equals("create-object")) {
    String objectName = step.getString("name");

    editor.handleExternalCreateModeSelection(objectName);

    if (!objects.has(objectName)) {
      throw new RuntimeException("Could not create " + objectName + " (is the editor in create mode?)");
    }
  }

  else if (op.equals("switch-tool")) {
    editor.switchTool(step.getInt("tool"));
  }

  else if (op.equals("set")) {
    String property = step.getString("property");
    String type = step.getString("type");

    if (type.equals("String")) {
      editor.externalDirectEdit(property, step.getString("value"));
    } else if (type.equals("float")) {
      editor.externalDirectEdit(property, step.getFloat("value"));
    } else {
      editor.externalDirectEdit(property, step.getInt("value"));
    }
  }

  else {
    throw new RuntimeException("Unknown render step: " + op);
  }
}

void endRenderTimelapse(RenderJob job) throws Exception {
  closeRenderEncoder(job, "timelapse");
  sendRenderProgress(job, "timelapse", true);

  if (job.broll.size() == 0) {
    finishRenderJob(job, true, null);
    return;
  }

  job.phase = RENDER_PHASE_BROLL;
  job.phaseStartedAt = millis();

  if (job.shouldRecord) {
    startRenderEncoder(job, "broll", job.brollFps);
  }

  job.brollPreset = -1;
  job.brollFrame = 0;
  startRenderBrollPreset(job, 0);
}

void startRenderBrollPreset(RenderJob job, int index) {
  job.brollPreset = index;
  job.brollFrame = 0;

  JSONObject preset = job.broll.getJSONObject(index);
  JSONObject animated = preset.getJSONObject("objects");

  println("[ oavp ] Render " + job.id + ": b-roll " + preset.getString("preset"));

  if (animated != null) {
    for (Object key : animated.keys()) {
      String objectName = (String) key;

      if (objects.has(objectName)) {
        objects.get(objectName).getVariable().set("zMod", animated.getFloat(objectName)).set("zModType", "b-roll");
      }
    }
  }
}

void stepRenderBroll(RenderJob job) {
  JSONObject preset = job.broll.getJSONObject(job.brollPreset);

  if (job.brollFrame >= preset.getInt("frames")) {
    if (job.brollPreset + 1 >= job.broll.size()) {
      closeRenderEncoderQuietly(job);
      finishRenderJob(job, true, null);
      return;
    }

    startRenderBrollPreset(job, job.brollPreset + 1);
    preset = job.broll.getJSONObject(job.brollPreset);
  }

  setBrollValue(brollProgress(preset, job.brollFrame));
}

float brollEase(String easing, float t) {
  if (easing.equals("easeInQuad")) {
    return t * t;
  }

  if (easing.equals("easeOutCubic")) {
    t -= 1;
    return t * t * t + 1;
  }

  return t;
}

// The b-roll value for frame i of a preset (0..1 eased; a backward preset plays the same curve in reverse).
float brollProgress(JSONObject preset, int i) {
  int frames = preset.getInt("frames");
  int index = preset.getString("orientation", "forward").equals("backward") ? frames - 1 - i : i;
  float t = frames > 1 ? index / (float) (frames - 1) : 0;

  return brollEase(preset.getString("easing", "linear"), t);
}

// ---- recording --------------------------------------------------------------------------------------------------

void startRenderEncoder(RenderJob job, String fileName, int fps) {
  String ffmpeg = System.getenv("OAVP_FFMPEG") != null ? System.getenv("OAVP_FFMPEG") : "ffmpeg";
  File output = new File(job.outputDirectory, fileName + ".mp4");
  File log = new File(job.outputDirectory, "ffmpeg-" + fileName + ".log");

  ProcessBuilder builder = new ProcessBuilder(
    ffmpeg, "-hide_banner", "-loglevel", "error", "-y",
    "-f", "rawvideo", "-pix_fmt", "argb", "-video_size", width + "x" + height, "-framerate", str(fps), "-i", "-",
    "-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
    output.getAbsolutePath()
  );
  builder.redirectErrorStream(true);
  builder.redirectOutput(log);

  try {
    job.ffmpeg = builder.start();
  } catch (IOException e) {
    throw new RuntimeException("Could not start ffmpeg (" + ffmpeg + "): " + e.getMessage());
  }

  job.ffmpegInput = new BufferedOutputStream(job.ffmpeg.getOutputStream(), 1 << 20);
  job.frameBytes = new byte[width * height * 4];
  job.files.add(job.name + "/" + fileName + ".mp4");
}

void closeRenderEncoder(RenderJob job, String fileName) throws Exception {
  if (job.ffmpeg == null) {
    return;
  }

  Process ffmpeg = job.ffmpeg;
  job.ffmpeg = null;

  job.ffmpegInput.close();
  int exitCode = ffmpeg.waitFor();

  if (exitCode != 0) {
    throw new RuntimeException("ffmpeg failed (see ffmpeg-" + fileName + ".log in the render's folder).");
  }
}

void closeRenderEncoderQuietly(RenderJob job) {
  try {
    closeRenderEncoder(job, "broll");
  } catch (Exception e) {
    println("[ oavp ] " + e.getMessage());
    job.files.remove(job.files.size() - 1);
  }
}

// End of the frame, after the editor overlay (the timelapse shows the editor being used).
void captureRenderFrame() {
  RenderJob job = renderJob;

  if (job == null) {
    return;
  }

  try {
    if (job.shouldRecord) {
      loadPixels();
      ByteBuffer.wrap(job.frameBytes).asIntBuffer().put(pixels, 0, width * height);
      job.ffmpegInput.write(job.frameBytes);
    }
  } catch (Exception e) {
    println("[ oavp ] Render " + job.id + " could not write a frame");
    logError(e);
    finishRenderJob(job, false, "Could not write a frame to ffmpeg: " + e.getMessage());
    return;
  }

  boolean isBroll = job.phase == RENDER_PHASE_BROLL;

  if (isBroll) {
    job.brollFrames += 1;
    job.brollFrame += 1;
  } else {
    job.timelapseFrames += 1;
  }

  sendRenderProgress(job, isBroll ? "broll" : "timelapse", false);
}

void sendRenderProgress(RenderJob job, String phase, boolean force) {
  long now = millis();

  if (!force && now - job.lastProgressAt < 1000) {
    return;
  }

  job.lastProgressAt = now;

  boolean isBroll = phase.equals("broll");
  int frame = isBroll ? job.brollFrames : job.timelapseFrames;
  float seconds = max(0.001, (now - job.phaseStartedAt) / 1000.0);

  JSONObject data = new JSONObject();
  data.setString("id", job.id);
  data.setString("phase", phase);
  data.setInt("frame", frame);
  data.setInt("total", isBroll ? job.brollTotal : job.timelapseTotal);
  data.setFloat("fps", frame / seconds);
  sendEvent("render-progress", data);
}

// ---- finishing --------------------------------------------------------------------------------------------------

void cancelRenderJob() {
  if (renderJob == null) {
    throw new RuntimeException("No render is running.");
  }

  finishRenderJob(renderJob, false, "Cancelled.");
}

void finishRenderJob(RenderJob job, boolean ok, String error) {
  if (renderJob != job) {
    return;
  }

  renderJob = null;
  frameRate(RENDER_DEFAULT_FRAME_RATE);
  brollValue = 0;

  if (job.ffmpeg != null) {
    try {
      job.ffmpegInput.close();
    } catch (Exception e) {
      // already broken, nothing to flush
    }
    job.ffmpeg.destroy();
    job.ffmpeg = null;
  }

  JSONObject frames = new JSONObject();
  frames.setInt("timelapse", job.timelapseFrames);
  frames.setInt("broll", job.brollFrames);

  JSONArray files = new JSONArray();

  if (ok) {
    for (String file : job.files) {
      files.append(file);
    }
  }

  JSONObject data = new JSONObject();
  data.setString("id", job.id);
  data.setBoolean("ok", ok);
  if (error != null) {
    data.setString("error", error);
  }
  data.setJSONArray("files", files);
  data.setJSONObject("frames", frames);
  data.setFloat("seconds", (millis() - job.startedAt) / 1000.0);

  println("[ oavp ] Render " + job.id + (ok ? " done" : " stopped: " + error) + " (" + job.timelapseFrames + " + "
    + job.brollFrames + " frames)");
  sendEvent("render-done", data);
  sendState();
}
