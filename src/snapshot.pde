// Exporting the scene over the websocket.
//
// An export is { snapshot, image }: the scene as data (see OavpEditor.buildSnapshot) and the frame that shows it,
// with the webui's overlay-free screenshot rules. The webui saves it into exports/ (nothing is written to disk here).
//
//   webui -> sketch   { "command": "export", "id": "abc" }
//   sketch -> webui   { "type": "result", "id": "abc", "command": "export", "ok": true,
//                       "data": { "snapshot": {...}, "image": "data:image/png;base64,..." } }
//
// Ctrl+S in edit mode does the same without a request, and sends an { "type": "export", "data": {...} } event.

class PendingExport {
  String id;
  JSONObject snapshot;

  PendingExport(String id, JSONObject snapshot) {
    this.id = id;
    this.snapshot = snapshot;
  }
}

// Draw thread only.
ArrayList<PendingExport> pendingExports = new ArrayList<PendingExport>();

// Updated by every websocket message (the webui pings once a second), to tell whether anyone is listening.
volatile int lastSocketMessageMillis = -100000;

// Ctrl+S in the editor.
void requestExport() {
  if (millis() - lastSocketMessageMillis > 5000) {
    println("[ oavp ] Nothing is connected to receive the export. Start the sketch with --webui to save exports.");
  }

  pendingExports.add(new PendingExport(null, editor.buildSnapshot()));
  queueScreenshot("export");
}

// Called after the frame was captured (dataUrl is null if capturing failed).
void completePendingExports(String dataUrl) {
  if (pendingExports.isEmpty()) {
    return;
  }

  ArrayList<PendingExport> exports = pendingExports;
  pendingExports = new ArrayList<PendingExport>();

  for (PendingExport pending : exports) {
    JSONObject data = new JSONObject();
    data.setJSONObject("snapshot", pending.snapshot);
    if (dataUrl != null) {
      data.setString("image", dataUrl);
    }

    if (pending.id != null) {
      sendResult(pending.id, "export", dataUrl != null, dataUrl != null ? data : null,
        dataUrl != null ? null : "Could not capture the frame for the export.");
    } else {
      sendEvent("export", data);
    }
  }
}
