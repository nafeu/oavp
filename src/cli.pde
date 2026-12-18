// Command line flags. Anything placed after --run is passed to the sketch by
// processing-java and lands in PApplet's `args` field. Normally you don't call
// processing-java directly, use ./oavp (see `./oavp help`). Equivalent:
//
//   processing-java --sketch=src --run --display=2 --size=3840x2160 --smooth=4 --webui --no-edit

final String FLAG_NO_EDIT = "--no-edit";       // start with the editor hidden
final String FLAG_NO_AUDIO = "--no-audio";   // don't open the audio input (also the automatic fallback when there is none)
final String FLAG_WEBUI = "--webui";           // also launch the webui (node, serves the web app)
final String FLAG_DISPLAY = "--display";       // --display=N, fullscreen display (default 1)
final int DEFAULT_DISPLAY = 1;
final String FLAG_SIZE = "--size";             // --size=WxH, windowed at a fixed size (e.g. 3840x2160 for a 4K export)
final String FLAG_SMOOTH = "--smooth";         // --smooth=N, anti-aliasing samples: 0 (off), 2, 3, 4, 8 (default 8)
final int DEFAULT_SMOOTH = 8;

boolean hasFlag(String flag) {
  if (args == null) {
    return false;
  }
  for (String arg : args) {
    if (arg.equals(flag)) {
      return true;
    }
  }
  return false;
}

// Returns the value of a `--flag=value` argument, or fallback if absent.
String flagValue(String flag, String fallback) {
  if (args == null) {
    return fallback;
  }
  String prefix = flag + "=";
  for (String arg : args) {
    if (arg.startsWith(prefix)) {
      return arg.substring(prefix.length());
    }
  }
  return fallback;
}

int flagIntValue(String flag, int fallback) {
  String value = flagValue(flag, null);
  if (value == null) {
    return fallback;
  }
  try {
    return Integer.parseInt(value.trim());
  } catch (NumberFormatException e) {
    println("[ oavp ] Ignoring invalid " + flag + " value: " + value);
    return fallback;
  }
}

// Parses a `--size=WxH` argument into {width, height}, or returns null if absent or invalid.
int[] flagSizeValue() {
  String value = flagValue(FLAG_SIZE, null);
  if (value == null) {
    return null;
  }

  String[] parts = value.toLowerCase().split("x");
  try {
    if (parts.length == 2) {
      int w = Integer.parseInt(parts[0].trim());
      int h = Integer.parseInt(parts[1].trim());
      if (w > 0 && h > 0) {
        return new int[] { w, h };
      }
    }
  } catch (NumberFormatException e) {
    // fall through to the warning
  }

  println("[ oavp ] Ignoring invalid " + FLAG_SIZE + " value: " + value + " (expected WxH, e.g. 3840x2160)");
  return null;
}
