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

void stopNodeServer() {
  if (nodeServerProcess == null) {
    return;
  }

  try {
    println("[ oavp ] Stopping Node.js server...");
    nodeServerProcess.destroy();
    nodeServerProcess.waitFor();
    println("[ oavp ] Node.js server stopped.");
  } catch (Exception e) {
    System.err.println("[ oavp ] Error stopping Node.js server");
    debugError(e);
  }
  nodeServerProcess = null;
}

// Called by Processing when the sketch shuts down
void dispose() {
  stopNodeServer();
}
