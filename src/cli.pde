// Command line flags. Anything placed after --run is passed to the sketch by
// processing-java and lands in PApplet's `args` field, e.g.
//
//   processing-java --sketch=src --run --no-edit

final String FLAG_NO_EDIT = "--no-edit"; // start with the editor hidden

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
