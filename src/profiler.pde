// Optional frame profiler. Enable with --profile (./oavp run --profile).
// Every few seconds it prints the average cost of each part of the frame.
//
//   update  = input, entities, objects, analysis, updateSketch()
//   draw    = camera, background, drawSketch(), objects.draw()
//   editor  = editor overlay + pending frame tasks
//
// These are CPU-side times: P3D submits work to the GPU asynchronously, so time
// spent waiting on the GPU shows up as the gap between `busy` and the frame
// interval (and as a lower fps than the 30 fps target).

final String FLAG_PROFILE = "--profile";
final int PROFILE_UPDATE = 0;
final int PROFILE_DRAW = 1;
final int PROFILE_EDITOR = 2;
final String[] PROFILE_LABELS = { "update", "draw", "editor" };
final long PROFILE_REPORT_NANOS = 5000000000L;

boolean profileEnabled = false;
long[] profileTotals = new long[3];
long profileMaxBusy = 0;
long profileFrameBusy = 0;
long profileFrames = 0;
long profileWindowStart = 0;

void setupProfiler() {
  profileEnabled = hasFlag(FLAG_PROFILE);
  if (profileEnabled) {
    println("[ oavp ] Frame profiler enabled, reporting every 5s.");
  }
}

// Returns a timestamp, or 0 when profiling is off (so the hooks cost nothing).
long profileNow() {
  return profileEnabled ? System.nanoTime() : 0;
}

// Charges the time since `since` to a section and returns a fresh timestamp.
long profileLap(int section, long since) {
  if (!profileEnabled) {
    return 0;
  }
  long now = System.nanoTime();
  long elapsed = now - since;
  profileTotals[section] += elapsed;
  profileFrameBusy += elapsed;
  return now;
}

void profileFrameDone() {
  if (!profileEnabled) {
    return;
  }

  long now = System.nanoTime();
  if (profileWindowStart == 0) {
    profileWindowStart = now;
  }

  profileFrames++;
  profileMaxBusy = Math.max(profileMaxBusy, profileFrameBusy);
  profileFrameBusy = 0;

  long window = now - profileWindowStart;
  if (window >= PROFILE_REPORT_NANOS && profileFrames > 0) {
    StringBuilder line = new StringBuilder("[ oavp ] profile: ");
    long busy = 0;
    for (int i = 0; i < profileTotals.length; i++) {
      line.append(PROFILE_LABELS[i] + " " + nf(profileTotals[i] / 1e6 / profileFrames, 0, 2) + "ms | ");
      busy += profileTotals[i];
    }
    line.append("busy " + nf(busy / 1e6 / profileFrames, 0, 2) + "ms (max " + nf(profileMaxBusy / 1e6, 0, 2) + "ms)");
    line.append(" | " + nf(profileFrames * 1e9 / window, 0, 1) + " fps");
    println(line.toString());

    profileTotals = new long[3];
    profileMaxBusy = 0;
    profileFrames = 0;
    profileWindowStart = now;
  }
}
