import fs from "fs";

// The sketch's websocket is only reachable at /commands/<token> (see src/token.pde), because the websockets
// library can't check who connects and any web page can open a websocket to localhost.

export const SKETCH_TOKEN_PATTERN = /^[A-Za-z0-9_-]{16,128}$/;

// Same lookup as the sketch: OAVP_SKETCH_TOKEN, then the first line of the token file.
export const readSketchToken = ({ env = process.env, file } = {}) => {
  if (SKETCH_TOKEN_PATTERN.test(env.OAVP_SKETCH_TOKEN || "")) {
    return env.OAVP_SKETCH_TOKEN;
  }

  if (!file) {
    return null;
  }

  try {
    const token = fs.readFileSync(file, "utf8").split("\n")[0].trim();

    return SKETCH_TOKEN_PATTERN.test(token) ? token : null;
  } catch (error) {
    return null;
  }
};

export const buildSketchUrl = ({ env = process.env, file } = {}) => {
  if (env.OAVP_SKETCH_URL) {
    return env.OAVP_SKETCH_URL;
  }

  const token = readSketchToken({ env, file });

  return `ws://127.0.0.1:6287/commands${token ? `/${token}` : ""}`;
};

// For logs: never print the token.
export const redactSketchUrl = (url) => url.replace(/(\/commands\/)[^/?#]+/, "$1***");
