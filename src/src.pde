// oavp main tab
//
// Processing requires the main tab to share the sketch folder's name, so this
// file must stay named `src.pde`. It only holds imports, core globals and the
// Processing entry points. Everything else lives in its own tab:
//
//   boot.pde        application loading + boot timing
//   defaults.pde    built-in entities and per-frame defaults
//   camera.pde      camera + background drawing
//   events.pde      keyboard / mouse / movie callbacks
//   webui.pde       webui (node) lifecycle
//   shutdown.pde    graceful shutdown (Cmd+Q, Ctrl+C, exit())
//   cli.pde         command line flags
//   profiler.pde    optional frame profiler (--profile)

import ddf.minim.analysis.*;
import ddf.minim.*;
import ddf.minim.spi.*;
import de.looksgood.ani.*;
import de.looksgood.ani.easing.*;
import processing.video.*;
import controlP5.*;
import websockets.*;

import java.awt.Toolkit;
import java.awt.datatransfer.Clipboard;
import java.awt.datatransfer.StringSelection;
import java.io.BufferedReader;
import java.io.File;
import java.io.IOException;
import java.io.InputStreamReader;
import java.lang.reflect.Field;
import java.util.Arrays;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.List;
import java.util.ListIterator;
import java.util.Map;
import java.util.Random;
import java.util.Set;
import java.util.UUID;

// Core application objects (created in boot.pde)
PApplet context;
OavpConfig oavp;
Minim minim;
OavpPosition entityPosition;
OavpCamera defaultCamera;
OavpAnalysis analysis;
OavpVisualizer visualizers;
OavpEmitter emitters;
OavpShape shapes;
OavpMuqarnasBuilder muqarnasBuilder;
OavpText text;
OavpPalette palette;
OavpEntityManager entities;
OavpObjectManager objects;
OavpInput input;
OavpEditor editor;
ControlP5 cp5;
WebsocketServer server;

// Lifecycle state. `loaded` is written by the loader thread and read by draw().
volatile boolean loaded = false;
boolean shouldExit = false;

// Rendering / recording state
int SCALE_FACTOR = 1;
String framePrefix = "frame";
boolean isRecording = false;
boolean isAnimatingBroll = false;

// Display settings must be declared before the window is created.
// Fullscreen by default; --size=WxH opens a fixed-size window instead (e.g. 4K exports).
// Pick the fullscreen display with --display=N (default 1) and the anti-aliasing
// level with --smooth=N (default 8, lower is faster to start and to draw), see cli.pde.
void settings() {
  preloadSystemFonts();

  int[] windowSize = flagSizeValue();
  if (windowSize != null) {
    size(windowSize[0], windowSize[1], P3D);
  } else {
    fullScreen(P3D, flagIntValue(FLAG_DISPLAY, DEFAULT_DISPLAY));
  }

  int smoothLevel = flagIntValue(FLAG_SMOOTH, DEFAULT_SMOOTH);
  if (smoothLevel > 0) {
    smooth(smoothLevel);
  } else {
    noSmooth();
  }
}

void setup() {
  context = this;
  noLoop();
  registerShutdownHook();
  setupProfiler();

  println("[ oavp ] github.com/nafeu/oavp");

  frameRate(30);
  surface.setTitle("oavp");
  bootLog("window created");

  // ControlP5 registers its Processing callbacks in its constructor, so create it
  // before the loader thread starts. The loader then runs its GUI-independent
  // stages while this thread builds the editor GUI (see awaitEditorGui in boot.pde).
  cp5 = new ControlP5(this);

  println("[ oavp ] Initializing app...");
  thread("loadApplication");

  try {
    setupEditorGui();
    bootLog("editor gui built");
  } finally {
    editorGuiReady.countDown();
  }

  loop();
}

void draw() {
  if (!loaded) {
    drawLoadingScreen();
    return;
  }

  try {
    onFirstLoadedFrame();
    runPendingSocketCommands();

    long t = profileNow();
    editor.handleKeyInputs();
    updateHelpers();
    updateEntities();
    t = profileLap(PROFILE_UPDATE, t);

    if (!editor.isCreateMode) {
      drawSketchDefaults();
      drawSketch();
      objects.draw();
    }
    t = profileLap(PROFILE_DRAW, t);

    // Capture before the editor overlay is drawn so webui previews show the sketch only.
    captureRequestedScreenshot();

    editor.drawIfEditMode();
    runPendingFrameTasks();
    profileLap(PROFILE_EDITOR, t);
    profileFrameDone();
  } catch (Exception e) {
    fatal("draw loop", e);
  }
}

void drawLoadingScreen() {
  background(0);
  textSize(20);
  fill(255);
  textAlign(CENTER, CENTER);
  text("[ oavp ] : github.com/nafeu/oavp\n\npress 'e' to enter edit mode", width * 0.5, height * 0.5);
}

void updateEntities() {
  try {
    input.update();
    entities.update();
    objects.update();
    analysis.forward();
    updateSketchDefaults();
    updateSketch();
  } catch (Exception e) {
    fatal("update loop", e);
  }
}

// Sends a screenshot to the webui if one was requested (must run on the draw thread).
void captureRequestedScreenshot() {
  if (shouldCaptureScreenshot) {
    shouldCaptureScreenshot = false;

    String dataUrl = captureScreenshotDataUrl();

    if (dataUrl != null) {
      sendScreenshotMessage(dataUrl);
    }
    completePendingExports(dataUrl); // exports wait for this frame, they carry its picture
  }
}

// Work that must run on the main (draw) thread after a frame has been drawn.
void runPendingFrameTasks() {
  if (shouldExit) {
    stopWebui();
    exit();
  }

  if (isRecording) {
    saveFrame("../package-export-files/" + framePrefix + "-######.png");
  }
}

// Report an unrecoverable error and shut down. exit() prevents the Java process
// from hanging around in the background after an exception.
void fatal(String where, Exception e) {
  println("[ oavp ] Error during " + where);
  debugError(e);
  stopWebui();
  exit();
}
