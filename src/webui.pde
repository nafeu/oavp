// Lifecycle of the optional webui (tools/webui), started with --webui.

Process webuiProcess;

void startWebui() {
  try {
    println("[ oavp ] Starting the webui (node)...");
    ProcessBuilder pb = new ProcessBuilder("node", "index.mjs");
    pb.directory(new File(sketchPath("../tools/webui")));
    pb.redirectErrorStream(true);
    webuiProcess = pb.start();

    // Forward the process output to the sketch console
    final BufferedReader processOutput = new BufferedReader(new InputStreamReader(webuiProcess.getInputStream()));
    new Thread(new Runnable() {
      public void run() {
        String line;
        try {
          while ((line = processOutput.readLine()) != null) {
            println(line);
          }
        } catch (IOException e) {
          // Stream closed, process terminated
        }
      }
    }).start();

    println("[ oavp ] Webui started.");
  } catch (IOException e) {
    System.err.println("[ oavp ] Failed to start the webui");
    debugError(e);
  }
}

final Object webuiLock = new Object();

// Safe to call from any thread and more than once.
void stopWebui() {
  Process process;
  synchronized (webuiLock) {
    process = webuiProcess;
    webuiProcess = null;
  }
  if (process == null) {
    return;
  }

  try {
    println("[ oavp ] Stopping the webui...");
    process.destroy();
    if (!process.waitFor(2, java.util.concurrent.TimeUnit.SECONDS)) {
      process.destroyForcibly();
    }
    println("[ oavp ] Webui stopped.");
  } catch (Exception e) {
    System.err.println("[ oavp ] Error stopping the webui");
    process.destroyForcibly();
  }
}
