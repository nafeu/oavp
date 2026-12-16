// Lifecycle of the optional node commander (tools/commander).

Process nodeServerProcess;

void startNodeServer() {
  try {
    println("[ oavp ] Starting Node.js server...");
    ProcessBuilder pb = new ProcessBuilder("node", "index.mjs");
    pb.directory(new File(sketchPath("../tools/commander")));
    pb.redirectErrorStream(true);
    nodeServerProcess = pb.start();

    // Forward the process output to the sketch console
    final BufferedReader processOutput = new BufferedReader(new InputStreamReader(nodeServerProcess.getInputStream()));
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

    println("[ oavp ] Node.js server started.");
  } catch (IOException e) {
    System.err.println("[ oavp ] Failed to start Node.js server");
    debugError(e);
  }
}

final Object nodeServerLock = new Object();

// Safe to call from any thread and more than once.
void stopNodeServer() {
  Process process;
  synchronized (nodeServerLock) {
    process = nodeServerProcess;
    nodeServerProcess = null;
  }
  if (process == null) {
    return;
  }

  try {
    println("[ oavp ] Stopping Node.js server...");
    process.destroy();
    if (!process.waitFor(2, java.util.concurrent.TimeUnit.SECONDS)) {
      process.destroyForcibly();
    }
    println("[ oavp ] Node.js server stopped.");
  } catch (Exception e) {
    System.err.println("[ oavp ] Error stopping Node.js server");
    process.destroyForcibly();
  }
}
