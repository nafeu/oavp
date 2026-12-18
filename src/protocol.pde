// Messages the sketch sends over the websocket, and the bookkeeping for request ids.
//
//   webui -> sketch   { "command": "regenerate", "id": "abc", ...params }       (id is optional)
//   sketch -> webui   { "v": 1, "type": "result", "id": "abc", "command": "regenerate", "ok": true, "data": {...} }
//                     { "v": 1, "type": "screenshot", "data": "data:image/png;base64,...", "reason": "regenerate", "id": "abc" }
//                     { "v": 1, "type": "hello" | "state", "data": {...} }
//                     { "v": 1, "type": "pong" }
//
// There is no connect callback in the websockets library, so a client announces itself with `{ "command": "hello" }`
// and gets `hello` and `state` events back (the webui does this every time it connects).
//
// A `result` is sent right after the command was applied (on the draw thread, at the start of a frame). The
// screenshot that command triggers carries the same `id`, so the frame that shows the change can be matched to it.
// Commands without an id behave exactly as before (no result is sent).

final int PROTOCOL_VERSION = 1;
final String PONG_MESSAGE = "{\"v\":1,\"type\":\"pong\"}";

// The command being handled on the draw thread, so queueScreenshot() can tag the screenshot it triggers.
volatile String currentRequestId = null;
volatile String currentRequestCommand = null;

void sendEvent(String type, JSONObject data) {
  JSONObject message = new JSONObject();
  message.setInt("v", PROTOCOL_VERSION);
  message.setString("type", type);
  if (data != null) {
    message.setJSONObject("data", data);
  }
  sendProtocolMessage(message.toString());
}

void sendResult(String id, String command, boolean ok, JSONObject data, String error) {
  JSONObject message = new JSONObject();
  message.setInt("v", PROTOCOL_VERSION);
  message.setString("type", "result");
  message.setString("id", id);
  message.setString("command", command);
  message.setBoolean("ok", ok);
  if (data != null) {
    message.setJSONObject("data", data);
  }
  if (error != null) {
    message.setString("error", error);
  }
  sendProtocolMessage(message.toString());
}

void sendProtocolMessage(String text) {
  if (server == null) {
    return;
  }
  try {
    server.sendMessage(text);
  } catch (Exception e) {
    println("[ oavp ] Could not send a websocket message: " + e.getMessage());
  }
}

JSONObject buildHello() {
  JSONObject hello = new JSONObject();
  hello.setString("app", "oavp");
  hello.setInt("protocol", PROTOCOL_VERSION);
  return hello;
}

// Read on the draw thread.
JSONObject buildState() {
  JSONObject state = new JSONObject();
  state.setBoolean("loaded", loaded);
  state.setBoolean("editMode", editor != null && editor.isEditModeOn());
  state.setInt("objectCount", objects != null ? objects.getCount() : 0);
  state.setInt("width", width);
  state.setInt("height", height);
  state.setFloat("fps", frameRate);
  state.setInt("seed", SEED);
  state.setBoolean("rendering", isRendering());
  state.setBoolean("paused", idlePaused);
  if (isRendering()) {
    state.setString("renderId", renderJob.id);
  }
  return state;
}

void sendState() {
  sendEvent("state", buildState());
}
