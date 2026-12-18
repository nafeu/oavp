// Runtime configuration for the webui. Everything can be overridden with environment variables
// (./oavp webui --port/--host/--sketch-url sets them for you).

import path from "path";
import { fileURLToPath } from "url";

import { buildSketchUrl, redactSketchUrl } from "./services/sketch-token/index.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export const SKETCH_TOKEN_FILE = path.resolve(__dirname, "../../.oavp-token");

export { redactSketchUrl };

const toPort = (value, fallback) => {
  const port = Number(value);

  return Number.isInteger(port) && port > 0 && port < 65536 ? port : fallback;
};

export const config = {
  // Loopback by default, expose it deliberately (e.g. through a Cloudflare tunnel, which connects from localhost).
  host: process.env.OAVP_WEBUI_HOST || "127.0.0.1",
  port: toPort(process.env.OAVP_WEBUI_PORT, 3001),

  // The websocket exposed by the oavp sketch (a local window or the headless container). Read on every use, so a
  // token created after the webui started (sketch started later) is picked up on the next reconnect.
  get sketchUrl() {
    return buildSketchUrl({ file: SKETCH_TOKEN_FILE });
  },

  // Extra origins (comma separated) allowed to open the browser websocket, besides the page's own origin.
  allowedOrigins: (process.env.OAVP_WEBUI_ALLOWED_ORIGINS || "")
    .split(",")
    .map(origin => origin.trim())
    .filter(Boolean),
};
