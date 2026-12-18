import java.util.Base64;
import java.io.File;

// Flag to indicate when a screenshot should be captured (must be done on main thread)
volatile boolean shouldCaptureScreenshot = false;
volatile String screenshotRequestId = null;
volatile String screenshotReason = null;

// Encodes an image as PNG bytes in memory (no temp file).
byte[] encodePng(PImage image) throws IOException {
  image.loadPixels();
  java.awt.image.BufferedImage buffered = new java.awt.image.BufferedImage(
    image.width, image.height, java.awt.image.BufferedImage.TYPE_INT_ARGB
  );
  buffered.setRGB(0, 0, image.width, image.height, image.pixels, 0, image.width);

  java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream();
  javax.imageio.ImageIO.write(buffered, "png", out);
  return out.toByteArray();
}

// Captures the current frame as a PNG data URL (null if it fails). Must run on the draw thread.
String captureScreenshotDataUrl() {
  try {
    return "data:image/png;base64," + Base64.getEncoder().encodeToString(encodePng(get()));
  } catch (Exception e) {
    println("[ oavp ] Error capturing a screenshot: " + e.getMessage());
    logError(e);
    return null;
  }
}

void sendScreenshotMessage(String dataUrl) {
  try {
    JSONObject screenshotMessage = new JSONObject();
    screenshotMessage.setInt("v", PROTOCOL_VERSION);
    screenshotMessage.setString("type", "screenshot");
    screenshotMessage.setString("data", dataUrl);
    screenshotMessage.setString("reason", screenshotReason != null ? screenshotReason : "update");
    if (screenshotRequestId != null) {
      screenshotMessage.setString("id", screenshotRequestId);
    }
    screenshotRequestId = null;
    screenshotReason = null;

    server.sendMessage(screenshotMessage.toString());
  } catch (Exception e) {
    println("[ oavp ] Error sending screenshot: " + e.getMessage());
    e.printStackTrace();
  }
}

void queueScreenshot() {
  // Tag it with the command that caused it (if any), so the receiver can match picture to request.
  screenshotRequestId = currentRequestId;
  screenshotReason = currentRequestCommand;
  // Set flag to capture screenshot on next draw() call
  shouldCaptureScreenshot = true;
}

void queueScreenshot(String reason) {
  queueScreenshot();
  screenshotReason = reason;
}

// Commands arrive on a Jetty thread, but they rebuild objects and touch the editor and ControlP5,
// all of which the draw thread is using. noLoop() doesn't stop a frame that's already running, so
// commands are queued here and applied on the draw thread at the start of the next frame.
final java.util.concurrent.ConcurrentLinkedQueue<JSONObject> pendingSocketCommands =
  new java.util.concurrent.ConcurrentLinkedQueue<JSONObject>();

void webSocketServerEvent(String msg) {
  JSONObject message = parseJSONObject(msg);

  if (message == null || message.getString("command") == null) {
    println("[ oavp ] Ignoring malformed socket message");
    return;
  }

  String command = message.getString("command");
  lastSocketMessageMillis = millis();

  if (command.equals("ping")) {
    // Answered right away so the webui can tell a dead connection from an idle one.
    sendProtocolMessage(PONG_MESSAGE);
    return;
  }

  println("[ oavp ] Socket command received: " + command);
  pendingSocketCommands.add(message);
}

// A command handler can put data here to have it returned in the command's result (draw thread only).
JSONObject socketResultData = null;

// Set by a handler that will send its own result later (the export waits for the frame).
boolean socketResultDeferred = false;

// Runs on the draw thread, before the frame is updated.
void runPendingSocketCommands() {
  JSONObject message;

  while ((message = pendingSocketCommands.poll()) != null) {
    String command = message.getString("command");
    String id = message.getString("id", null);

    currentRequestId = id;
    currentRequestCommand = command;

    socketResultData = null;
    socketResultDeferred = false;

    if (isRendering() && !isAllowedWhileRendering(command)) {
      if (id != null) {
        sendResult(id, command, false, null, "Busy: a render is running (" + renderJob.id + ").");
      }
      currentRequestId = null;
      currentRequestCommand = null;
      continue;
    }

    try {
      boolean handled = handleSocketCommand(message);

      if (id != null && !socketResultDeferred) {
        sendResult(id, command, handled, socketResultData, handled ? null : "Command not recognized: " + command);
      }
    } catch (Exception e) {
      // A bad command is reported to the caller, it must not take the sketch down (debugError would exit).
      println("[ oavp ] Error handling socket command: " + command);
      logError(e);

      if (id != null) {
        sendResult(id, command, false, null, String.valueOf(e));
      }
    } finally {
      currentRequestId = null;
      currentRequestCommand = null;
    }
  }
}

// Returns false for a command it doesn't know.
boolean handleSocketCommand(JSONObject message) {
  String command = message.getString("command");
  boolean handled = true;

  if (command.equals("write-objects")) {
    JSONArray receivedOavpObjects = message.getJSONArray("objects");

    objects.removeAll();
    objects.resetBackground();
    objects.resetCamera();
    handleReceivedOavpObjects(receivedOavpObjects);
    queueScreenshot();
  }

  else if (command.equals("reset")) {
    objects.removeAll();
    objects.resetBackground();
    objects.resetCamera();
    resetPaletteToDefaults();
    queueScreenshot();
  }

  else if (command.equals("dump-prefab")) {
    // The webui turns these into prefab presets (see tools/webui/services/prefab).
    JSONObject dump = new JSONObject();
    dump.setJSONArray("objects", objects.buildSnapshotObjects());
    socketResultData = dump;
  }

  else if (command.equals("randomize-palette")){
    randomizePalette();
    randomizeAllColors();
    queueScreenshot();
  }

  else if (command.equals("randomize-colors")) {
    randomizeAllColors();
    queueScreenshot();
  }

  else if (command.equals("regenerate")) {
    JSONArray receivedOavpObjects = message.getJSONArray("objects");
    int seed = message.getInt("seed");

    objects.removeAll();
    setSketchSeed(seed);
    handleReceivedOavpObjects(receivedOavpObjects);
    randomizePalette();
    randomizeAllColors();
    queueScreenshot();
  }

  else if (command.equals("sandbox")) {
    JSONArray receivedOavpObjects = message.getJSONArray("objects");

    objects.removeAll("sandbox");
    handleReceivedOavpObjects(receivedOavpObjects);
    randomizeAllColors();
    queueScreenshot();
  }

  else if (command.equals("load")) {
    JSONArray receivedOavpObjects = message.getJSONArray("objects");
    int seed = message.getInt("seed");
    JSONObject colors = message.getJSONObject("colors");
    String paletteArrayString = message.getString("paletteArrayString");

    println("[ oavp ] Removing all objects...");
    objects.removeAll();
    println("[ oavp ] Setting seed value...");
    setSketchSeed(seed);
    println("[ oavp ] Setting color palette values...");
    editor.setPaletteByArrayString(paletteArrayString);
    editor.setBackgroundColor(colors.getInt("background"));
    editor.setAccentA(colors.getInt("accentA"));
    editor.setAccentB(colors.getInt("accentB"));
    editor.setAccentC(colors.getInt("accentC"));
    editor.setAccentD(colors.getInt("accentD"));
    println("[ oavp ] Inserting new objects...");
    handleReceivedOavpObjects(receivedOavpObjects);
    queueScreenshot();
  }

  else if (command.equals("reseed")) {
    JSONArray receivedReseedObjects = message.getJSONArray("reseedObjects");
    int seed = message.getInt("seed");

    println("[ oavp ] Setting seed value...");
    setSketchSeed(seed);
    println("[ oavp ] Updating existing objects with reseed values...");
    handleReceivedReseedObjects(receivedReseedObjects);
    queueScreenshot();
  }

  else if (command.equals("direct-edit")) {
    String propertyName = message.getString("name");
    String propertyType = message.getString("type");

    if (propertyType.equals("String")) {
      String propertyValue = message.getString("value");

      editor.externalDirectEdit(propertyName, propertyValue);
    } else if (propertyType.equals("int")) {
      int propertyValue = message.getInt("value");

      editor.externalDirectEdit(propertyName, propertyValue);
    } else if (propertyType.equals("float")) {
      float propertyValue = message.getFloat("value");

      editor.externalDirectEdit(propertyName, propertyValue);
    } else if (propertyType.equals("color")) {
      color propertyValue = message.getInt("value");

      editor.externalDirectEdit(propertyName, propertyValue);
    }
    queueScreenshot();
  }

  else if (command.equals("preview-edit")) {
    String propertyName = message.getString("name");
    String propertyType = message.getString("type");

    if (propertyType.equals("String")) {
      String propertyValue = message.getString("value");

      println("[ oavp ] Error: cannot preview-edit String");
    } else if (propertyType.equals("int")) {
      int propertyValue = message.getInt("value");

      editor.previewEdit(propertyName, propertyValue); editor.commitEdit(propertyName);
    } else if (propertyType.equals("float")) {
      float propertyValue = message.getFloat("value");

      editor.previewEdit(propertyName, propertyValue); editor.commitEdit(propertyName);
    } else if (propertyType.equals("color")) {
      color propertyValue = message.getInt("value");

      editor.previewEdit(propertyName, propertyValue); editor.commitEdit(propertyName);
    }
    queueScreenshot();
  }

  else if (command.equals("toggle-edit")) {
    editor.toggleEditMode();
    queueScreenshot();
    sendState();
  }

  else if (command.equals("hello")) {
    sendEvent("hello", buildHello());
    sendState();
  }

  else if (command.equals("get-state")) {
    JSONObject state = buildState();

    sendEvent("state", state);
    socketResultData = state; // also returned in the result, for callers awaiting the answer
  }

  else if (command.equals("next-object")) {
    objects.nextActiveVariable();
    updateEditorVariableMeta();
    queueScreenshot();
  }

  else if (command.equals("prev-object")) {
    objects.prevActiveVariable();
    updateEditorVariableMeta();
    queueScreenshot();
  }

  else if (command.equals("export")) {
    // The result carries the scene and the frame that shows it, so it is sent after this frame is drawn.
    pendingExports.add(new PendingExport(message.getString("id", null), editor.buildSnapshot()));
    queueScreenshot();
    socketResultDeferred = true;
  }

  else if (command.equals("request-screenshot")) {
    if (!isRendering()) {
      queueScreenshot();
    }
  }

  else if (command.equals("render-steps")) {
    stageRenderSteps(message);
  }

  else if (command.equals("render-start")) {
    socketResultData = startRenderJob(message);
  }

  else if (command.equals("render-cancel")) {
    cancelRenderJob();
  }

  else {
    println("[ oavp ] Command not recognized: " + command);
    handled = false;
  }

  return handled;
}

void handleReceivedOavpObjects(JSONArray oavpObjects) {
  if (oavpObjects == null) {
    println("[ oavp ] oavpObjects JSONArray could not be parsed");
  } else {
    for (int i = 0; i < oavpObjects.size(); i++) {
      JSONObject receivedOavpObject = oavpObjects.getJSONObject(i);

      String objectClassName = receivedOavpObject.getString("oavpObject");

      String objectId = receivedOavpObject.getString("id");
      JSONArray objectParams = receivedOavpObject.getJSONArray("params");

      OavpVariable activeEditorVariable = objects.add(objectId, objectClassName);

      if (objectParams == null) {
        println("[ oavp ] objectParams JSONArray could not be parsed");
      } else {
        for (int j = 0; j < objectParams.size(); j++) {
          JSONObject objectParam = objectParams.getJSONObject(j);

          String paramId = objectParam.getString("property");
          String paramType = objectParam.getString("type");

          if (paramType.equals("String")) {
            String paramValue = objectParam.getString("value");

            if (paramId.contains("variation")) {
              activeEditorVariable.set(paramId, activeEditorVariable.getVariationIndex(paramValue));
            } else {
              activeEditorVariable.set(paramId, paramValue);
            }

          } else if (paramType.equals("int")) {
            int paramValue = objectParam.getInt("value");

            activeEditorVariable.set(paramId, paramValue);
          } else if (paramType.equals("float")) {
            float paramValue = objectParam.getFloat("value");

            activeEditorVariable.set(paramId, paramValue);
          } else if (paramType.equals("color")) {
            color paramValue = objectParam.getInt("value");

            activeEditorVariable.set(paramId, paramValue);
          }
        }
      }
    }
  }
}

void handleReceivedReseedObjects(JSONArray reseedObjects) {
  if (reseedObjects == null) {
    println("[ oavp ] reseedObjects JSONArray could not be parsed");
  } else {
    for (int i = 0; i < reseedObjects.size(); i++) {
      JSONObject receivedReseedObject = reseedObjects.getJSONObject(i);

      String objectId = receivedReseedObject.getString("id");
      JSONArray objectParams = receivedReseedObject.getJSONArray("params");

      OavpVariable activeEditorVariable = objects.get(objectId).getVariable();

      if (objectParams == null) {
        println("[ oavp ] objectParams JSONArray could not be parsed");
      } else {
        for (int j = 0; j < objectParams.size(); j++) {
          JSONObject objectParam = objectParams.getJSONObject(j);

          String paramId = objectParam.getString("id");
          String paramType = objectParam.getString("type");

          // Note: Potentially add support for reseeding strings?
          if (paramType.equals("int")) {
            int paramValue = objectParam.getInt("value");

            activeEditorVariable.set(paramId, paramValue);
          } else if (paramType.equals("float")) {
            float paramValue = objectParam.getFloat("value");

            activeEditorVariable.set(paramId, paramValue);
          }
        }
      }
    }
  }
}

// Note: the websockets library bundled with Processing only calls webSocketServerEvent(String). It has no connect
// or disconnect callbacks, so the sketch can't greet a new connection itself. The webui sends a "hello" command
// when it connects (see protocol.pde), and asks for a screenshot when a page opens.
