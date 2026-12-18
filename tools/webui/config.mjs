// Runtime configuration for the webui. Everything can be overridden with environment variables
// (./oavp webui --port/--host/--sketch-url sets them for you).

const toPort = (value, fallback) => {
  const port = Number(value);

  return Number.isInteger(port) && port > 0 && port < 65536 ? port : fallback;
};

export const config = {
  // Loopback by default, expose it deliberately (e.g. through a Cloudflare tunnel, which connects from localhost).
  host: process.env.OAVP_WEBUI_HOST || "127.0.0.1",
  port: toPort(process.env.OAVP_WEBUI_PORT, 3001),

  // The websocket exposed by the oavp sketch (a local window or the headless container).
  sketchUrl: process.env.OAVP_SKETCH_URL || "ws://127.0.0.1:6287/commands",

  // Extra origins (comma separated) allowed to open the browser websocket, besides the page's own origin.
  allowedOrigins: (process.env.OAVP_WEBUI_ALLOWED_ORIGINS || "")
    .split(",")
    .map(origin => origin.trim())
    .filter(Boolean),
};
