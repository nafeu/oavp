// Command line flags. Anything placed after --run is passed to the sketch by
// processing-java and lands in PApplet's `args` field. Normally you don't call
// processing-java directly, use ./oavp (see `./oavp help`). Equivalent:
//
//   processing-java --sketch=src --run --display=2 --smooth=4 --commander --no-edit

final String FLAG_NO_EDIT = "--no-edit";       // start with the editor hidden
final String FLAG_COMMANDER = "--commander";   // also launch the node commander
final String FLAG_DISPLAY = "--display";       // --display=N, fullscreen display (default 1)
final int DEFAULT_DISPLAY = 1;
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
