// Application loading. loadApplication() runs on its own thread (started from
// setup() via thread()) while draw() shows the loading screen.

final long BOOT_START_MILLIS = System.currentTimeMillis();

// "+Nms" is measured per thread (main/animation thread vs loader thread), since
// the two run concurrently and their stages would otherwise skew each other.
final java.util.Map<String, Long> bootLastByThread = new java.util.concurrent.ConcurrentHashMap<String, Long>();

// Logs time since this thread's previous boot stage and since JVM start (when available).
void bootLog(String stage) {
  long now = System.currentTimeMillis();
  Long last = bootLastByThread.put(Thread.currentThread().getName(), now);
  long delta = now - (last == null ? BOOT_START_MILLIS : last);
  String sinceJvm = "";
  try {
    long jvmStart = java.lang.management.ManagementFactory.getRuntimeMXBean().getStartTime();
    sinceJvm = " | " + (now - jvmStart) + "ms since JVM start";
  } catch (Throwable t) {
    // management module unavailable, skip the JVM-relative timing
  }
  println("[ oavp ] boot: " + stage + " +" + delta + "ms" + sinceJvm);
}

// Scanning the installed system fonts is slow (hundreds of ms) and is triggered by
// the first createFont() call, which would otherwise block the editor GUI build.
// Start it in the background as early as possible so it overlaps window creation.
void preloadSystemFonts() {
  new Thread(new Runnable() {
    public void run() {
      long start = System.currentTimeMillis();
      try {
        PFont.loadFonts();
      } catch (Throwable t) {
        // createFont() will just do the scan itself later
      }
      println("[ oavp ] boot: system fonts scanned in " + (System.currentTimeMillis() - start) + "ms (background)");
    }
  }, "oavp-font-preload").start();
}

// Released once setupEditorGui() has finished. Anything that touches the editor
// GUI (objects.add updates a GUI label, the editor constructor) must wait for it.
final java.util.concurrent.CountDownLatch editorGuiReady = new java.util.concurrent.CountDownLatch(1);

void awaitEditorGui() {
  long start = System.currentTimeMillis();
  try {
    editorGuiReady.await();
  } catch (InterruptedException e) {
    Thread.currentThread().interrupt();
  }
  bootLog("waited " + (System.currentTimeMillis() - start) + "ms for editor gui");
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

  awaitEditorGui();
  runSketchSetup();
  bootLog("sketch setup (sketch.pde)");

  loadEditor();
  bootLog("editor");
  startWebsocketServer();
  bootLog("websocket server");
  setupIdleBehaviour();
  setupSketchPostEditor();

  if (hasFlag(FLAG_WEBUI)) {
    startWebui();
    bootLog("webui launched");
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
  analysis = new OavpAnalysis(minim, oavp, hasFlag(FLAG_NO_AUDIO));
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
  text = new OavpText(entityPosition);
  editor = new OavpEditor(input, objects, text);
}

void startWebsocketServer() {
  // Jetty logs the path it serves at, which contains the token (see token.pde). Keep INFO out of the console.
  System.setProperty("org.slf4j.simpleLogger.log.org.eclipse.jetty", "warn");
  server = new WebsocketServer(context, oavp.WEBSOCKET_PORT, websocketPath());
}
