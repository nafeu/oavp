// Shared secret for the sketch's websocket.
//
// The websockets library has no hooks to check who is connecting, and any web page you visit can open a websocket
// to localhost. So the secret is part of the path the server listens on: /commands/<token>. Anything else gets a
// 404 from the server. The webui reads the same token (env OAVP_SKETCH_TOKEN, or the file .oavp-token in the repo
// root, which is how the headless container shares it through the mounted repo).

final String SKETCH_TOKEN_ENV = "OAVP_SKETCH_TOKEN";
final String SKETCH_TOKEN_FILE = "../.oavp-token";

boolean isValidSketchToken(String token) {
  return token != null && token.matches("[A-Za-z0-9_-]{16,128}");
}

String websocketPath() {
  String token = loadSketchToken();

  if (token == null) {
    println("[ oavp ] Warning: no sketch token available, the websocket is open to any local page.");
    return "/commands";
  }

  return "/commands/" + token;
}

String loadSketchToken() {
  String fromEnv = System.getenv(SKETCH_TOKEN_ENV);

  if (isValidSketchToken(fromEnv)) {
    return fromEnv;
  }

  File file = new File(sketchPath(SKETCH_TOKEN_FILE));

  if (file.exists()) {
    String[] lines = loadStrings(file);

    if (lines != null && lines.length > 0 && isValidSketchToken(lines[0].trim())) {
      return lines[0].trim();
    }
  }

  return createSketchTokenFile(file);
}

// Used when the sketch is started without ./oavp (e.g. from the Processing IDE).
String createSketchTokenFile(File file) {
  try {
    byte[] bytes = new byte[24];
    new java.security.SecureRandom().nextBytes(bytes);

    StringBuilder token = new StringBuilder();
    for (byte b : bytes) {
      token.append(String.format("%02x", b));
    }

    saveStrings(file, new String[] { token.toString() });
    file.setReadable(false, false);
    file.setReadable(true, true);
    file.setWritable(false, false);
    file.setWritable(true, true);

    println("[ oavp ] Created " + file.getName() + " (the sketch websocket secret).");
    return token.toString();
  } catch (Exception e) {
    println("[ oavp ] Could not create the sketch token file: " + e.getMessage());
    return null;
  }
}
