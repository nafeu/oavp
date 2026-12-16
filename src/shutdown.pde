// Graceful shutdown.
//
// Every way the app can quit ends up in shutdownApplication():
//   - Cmd+Q / window close / exit()  -> Processing calls dispose() and/or the JVM exits
//   - Ctrl+C / SIGTERM / System.exit -> JVM shutdown hook
// It is idempotent, so being reached from several paths is fine. It must not call
// exit() itself because it can run inside the JVM shutdown hook.

final Object shutdownLock = new Object();
boolean shutdownDone = false;
boolean sketchDisposed = false;

void registerShutdownHook() {
  Runtime.getRuntime().addShutdownHook(new Thread(new Runnable() {
    public void run() {
      shutdownApplication();
      // dispose() normally releases the websocket server (it is a registered
      // library method). If we got here without dispose() having run, do it now.
      if (!sketchDisposed && server != null) {
        try {
          server.dispose();
        } catch (Throwable t) {
          // already stopped
        }
      }
    }
  }, "oavp-shutdown"));
}

void shutdownApplication() {
  synchronized (shutdownLock) {
    if (shutdownDone) {
      return;
    }
    shutdownDone = true;
  }

  println("[ oavp ] Shutting down...");

  stopNodeServer();

  try {
    if (minim != null) {
      minim.stop(); // closes players / line-in and releases audio resources
    }
  } catch (Throwable t) {
    System.err.println("[ oavp ] Error stopping audio: " + t);
  }

  println("[ oavp ] Shutdown complete.");
}

// Overrides PApplet.dispose(), called by Processing when the sketch exits.
// super.dispose() must still run so Processing releases the renderer and
// disposes registered libraries (websocket server, Minim, ControlP5).
void dispose() {
  sketchDisposed = true;
  shutdownApplication();
  super.dispose();
}
