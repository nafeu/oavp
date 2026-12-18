import { config, redactSketchUrl } from "./config.mjs";
import { runDebugScript } from "./debug.mjs";

if (process.env.OAVP_DEBUG) {
  runDebugScript();
  process.exit(0);
}

import SketchClient from "./services/sketch-client/index.mjs";
import setupBrowserHub from "./services/browser-hub/index.mjs";
import setupExpressServer from "./services/express-server/index.mjs";
import setupFilewatchEventHandlers from "./services/filewatch-event-handlers/index.mjs";

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl });

const main = () => {
  const server = setupExpressServer(sketch);
  const hub = setupBrowserHub({ server, sketch, allowedOrigins: config.allowedOrigins });

  setupFilewatchEventHandlers({ sketch, browsers: hub.asClient });

  sketch.start();

  let shuttingDown = false;

  const shutdown = (signal) => {
    if (shuttingDown) {
      return;
    }

    shuttingDown = true;
    console.log(`[ oavp-webui ] ${signal} received, shutting down...`);

    sketch.stop();
    hub.close();
    server.close(() => process.exit(0));

    // Keep-alive connections can hold server.close() open.
    setTimeout(() => process.exit(0), 1500).unref();
  };

  process.on("SIGINT", () => shutdown("SIGINT"));
  process.on("SIGTERM", () => shutdown("SIGTERM"));
};

main();
