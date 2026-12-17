import java.util.Base64;
import java.io.File;

// Flag to indicate when a screenshot should be captured (must be done on main thread)
volatile boolean shouldCaptureScreenshot = false;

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

void sendScreenshot() {
  try {
    // Capture the current frame and encode it as a base64 data URL
    String base64Image = Base64.getEncoder().encodeToString(encodePng(get()));

    JSONObject screenshotMessage = new JSONObject();
    screenshotMessage.setString("type", "screenshot");
    screenshotMessage.setString("data", "data:image/png;base64," + base64Image);

    server.sendMessage(screenshotMessage.toString());
  } catch (Exception e) {
    println("[ oavp ] Error sending screenshot: " + e.getMessage());
    e.printStackTrace();
  }
}

void queueScreenshot() {
  // Set flag to capture screenshot on next draw() call
  shouldCaptureScreenshot = true;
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

  if (command.equals("ping")) {
    return;
  }

  println("[ oavp ] Socket command received: " + command);
  pendingSocketCommands.add(message);
}

// Runs on the draw thread, before the frame is updated.
void runPendingSocketCommands() {
  JSONObject message;

  while ((message = pendingSocketCommands.poll()) != null) {
    try {
      handleSocketCommand(message);
    } catch (Exception e) {
      println("[ oavp ] Error handling socket command: " + message.getString("command"));
      debugError(e);
    }
  }
}

void handleSocketCommand(JSONObject message) {
  String command = message.getString("command");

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
    objects.exportAllObjectData();
    queueScreenshot();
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

  else if (command.equals("export-sketch")) {
    editor.queueExportSketchToFile();
    queueScreenshot();
  }

  else if (command.equals("request-screenshot")) {
    queueScreenshot();
  }

  else {
    println("[ oavp ] Command not recognized: " + command);
  }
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

void webSocketConnectEvent(String uid, String ip) {
  println("[ oavp ] New websocket connection", uid, ip);
  // Queue a screenshot to be sent immediately upon connection
  queueScreenshot();
}

void webSocketDisconnectEvent(String uid, String ip) {
  println("[ oavp ] A websocket client disconnected", uid, ip);
}
