// Application loading. loadApplication() runs on its own thread (started from
// setup() via thread()) while draw() shows the loading screen.

final long BOOT_START_MILLIS = System.currentTimeMillis();
long bootLastMillis = BOOT_START_MILLIS;

// Logs time since the previous boot stage and since JVM start (when available).
void bootLog(String stage) {
  long now = System.currentTimeMillis();
  String sinceJvm = "";
  try {
    long jvmStart = java.lang.management.ManagementFactory.getRuntimeMXBean().getStartTime();
    sinceJvm = " | " + (now - jvmStart) + "ms since JVM start";
  } catch (Throwable t) {
    // management module unavailable, skip the JVM-relative timing
  }
  println("[ oavp ] boot: " + stage + " +" + (now - bootLastMillis) + "ms" + sinceJvm);
  bootLastMillis = now;
}

boolean launchStateApplied = false;

// Runs once, on the first frame drawn after loading completes (main thread).
void onFirstLoadedFrame() {
  if (launchStateApplied) {
    return;
  }
  launchStateApplied = true;
  bootLog("first sketch frame");

  // Edit mode is on by default; pass --no-edit to start with it hidden.
  if (!hasFlag(FLAG_NO_EDIT) && !editor.isEditMode) {
    editor.toggleEditMode();
  }
}

void loadApplication() {
  bootLog("loader thread started");

  loadLibraries();
  bootLog("libraries (config, input, minim, ani)");
  loadEntities();
  bootLog("entities, objects, palette");
  loadAnalysis();
  bootLog("audio analysis (file or line-in)");
  loadVisualizers();
  bootLog("visualizers, emitters, shapes");
  autoloadAssets();
  bootLog("data assets");

  runSketchSetup();
  bootLog("sketch setup (sketch.pde)");

  loadEditor();
  bootLog("editor + fonts");
  startWebsocketServer();
  bootLog("websocket server");
  setupSketchPostEditor();

  if (hasFlag(FLAG_COMMANDER)) {
    startNodeServer();
    bootLog("node commander launched");
  }

  println("[ oavp ] Initialization complete.");
  loaded = true;
  bootLog("load complete");
}

void loadLibraries() {
  oavp = new OavpConfig();
  input = new OavpInput();
  minim = new Minim(context);
  Ani.init(context);
}

void loadEntities() {
  entityPosition = new OavpPosition(0, 0);
  entities = new OavpEntityManager(context, minim);
  objects = new OavpObjectManager();

  if (oavp.ENABLE_ORTHO) {
    ortho();
  }

  palette = new OavpPalette(oavp);
}

void loadAnalysis() {
  analysis = new OavpAnalysis(minim, oavp);
}

void loadVisualizers() {
  visualizers = new OavpVisualizer(analysis, entityPosition, entities);
  emitters = new OavpEmitter(analysis, entities);
  shapes = new OavpShape();
  muqarnasBuilder = new OavpMuqarnasBuilder();
}

// Loads every svg / image / movie found in the sketch's data folder.
void autoloadAssets() {
  File[] files = new File(dataPath("")).listFiles();

  for (File file : files) {
    String name = file.getName();
    long assetStart = System.currentTimeMillis();

    switch (getFileExtension(file)) {
      case "svg":
        println("[ oavp ] Loading svg: " + name);
        entities.addSvg(name);
        break;
      case "jpg":
      case "png":
        println("[ oavp ] Loading image: " + name);
        entities.addImg(name);
        break;
      case "mov":
        println("[ oavp ] Loading movie: " + name);
        entities.addMovie(name);
        break;
      default:
        continue;
    }
    println("[ oavp ]   " + name + " loaded in " + (System.currentTimeMillis() - assetStart) + "ms");
  }
}

void runSketchSetup() {
  setupPreSketchDefaults();
  setupSketch();
  setupPostSketchDefaults();
}

void loadEditor() {
  text = new OavpText(oavp, entityPosition);
  editor = new OavpEditor(input, objects, text);
}

void startWebsocketServer() {
  server = new WebsocketServer(context, oavp.WEBSOCKET_PORT, "/commands");
}
