// Idle behaviour for a sketch that runs unattended (the headless container). Both are off unless asked for with a flag,
// so a window on your desktop never pauses itself or quits.
//
//   --idle-pause=SECONDS   Soft idle: after this long without a command the sketch stops drawing (noLoop()), which takes
//                          the idle CPU to about zero. Any command except a ping starts it again. Never while a render
//                          job runs. The webui pings every second, so pings don't count as activity.
//   --idle-exit=SECONDS    Dead-man switch: if nothing at all (not even a ping) is heard for this long, the webui is gone,
//                          so the sketch exits. Hard idle (`docker stop` when nobody has the page open) belongs to the
//                          webui, see tools/webui/services/supervisor.

final String FLAG_IDLE_PAUSE = "--idle-pause";
final String FLAG_IDLE_EXIT = "--idle-exit";

// If a requested exit doesn't complete (a wedged draw thread), the process is killed after this long.
final int IDLE_EXIT_GRACE_MS = 10000;

// noLoop() isn't enough: with the GL surface Processing still presents a frame on every animator tick, which costs
// as much CPU as drawing on a software renderer (llvmpipe: >100% of a core at 1080p). The animator is paused as well,
// and resumed (from the websocket thread) when a command arrives.

int idlePauseMs = 0;
int idleExitMs = 0;

// Both are touched by the Jetty threads and the draw thread, always inside synchronized (idleLock).
final Object idleLock = new Object();
volatile boolean idlePaused = false;
volatile boolean resumeStatePending = false;
volatile int lastActivityMillis = 0;

// When the websocket came up, the dead-man's clock starts there (loading can take a while).
volatile int idleClockStartMillis = 0;

void setupIdleBehaviour() {
  idlePauseMs = max(0, flagIntValue(FLAG_IDLE_PAUSE, 0)) * 1000;
  idleExitMs = max(0, flagIntValue(FLAG_IDLE_EXIT, 0)) * 1000;
  lastActivityMillis = millis();
  idleClockStartMillis = millis();

  if (idlePauseMs > 0) {
    println("[ oavp ] Soft idle: pausing after " + (idlePauseMs / 1000) + " s without commands.");
  }

  if (idleExitMs > 0) {
    println("[ oavp ] Dead-man switch: exiting after " + (idleExitMs / 1000) + " s without hearing from the webui.");
    startDeadManSwitch();
  }
}

// Called from the websocket thread for every command except a ping. Queues it and wakes a paused sketch.
void queueSocketCommand(JSONObject message) {
  synchronized (idleLock) {
    lastActivityMillis = millis();
    pendingSocketCommands.add(message);

    if (idlePaused) {
      idlePaused = false;
      resumeStatePending = true;
      println("[ oavp ] Resuming.");
      surface.resumeThread();
      loop();
    }
  }
}

// First frame after a pause (draw thread): tell listeners the sketch is running again.
void announceResume() {
  if (resumeStatePending) {
    resumeStatePending = false;
    sendState();
  }
}

// End of every frame (draw thread). Pauses once nothing has asked for anything for idlePauseMs.
void checkSoftIdle() {
  if (idlePauseMs <= 0 || idlePaused) {
    return;
  }

  synchronized (idleLock) {
    // The lock keeps a command that arrives now from being queued after the pause (see queueSocketCommand).
    boolean busy = isRendering()
      || shouldExit
      || !pendingSocketCommands.isEmpty()
      || !pendingExports.isEmpty()
      || shouldCaptureScreenshot;

    if (busy) {
      lastActivityMillis = millis();
      return;
    }

    if (millis() - lastActivityMillis < idlePauseMs) {
      return;
    }

    idlePaused = true;
    println("[ oavp ] Paused after " + (idlePauseMs / 1000) + " s idle (any command resumes it).");
    sendState();
    noLoop();
    surface.pauseThread();
  }
}

void startDeadManSwitch() {
  Thread watcher = new Thread(new Runnable() {
    public void run() {
      while (!shouldExit) {
        try {
          Thread.sleep(1000);
        } catch (InterruptedException e) {
          return;
        }

        int lastHeard = max(lastSocketMessageMillis, idleClockStartMillis);

        if (millis() - lastHeard > idleExitMs) {
          println("[ oavp ] Nothing heard from the webui for " + (idleExitMs / 1000) + " s, exiting.");
          shouldExit = true;
          synchronized (idleLock) {
            idlePaused = false;
            surface.resumeThread();
            loop(); // a paused sketch has to draw once to notice shouldExit
          }

          try {
            Thread.sleep(IDLE_EXIT_GRACE_MS);
          } catch (InterruptedException e) {
            return;
          }

          System.err.println("[ oavp ] The sketch didn't exit, halting.");
          Runtime.getRuntime().halt(1);
        }
      }
    }
  }, "oavp-dead-man");

  watcher.setDaemon(true);
  watcher.start();
}
