import { config, redactSketchUrl } from "./config.mjs";
import { EXPORT_FILE_DIR } from "./constants.mjs";
import { runDebugScript } from "./debug.mjs";

if (process.env.OAVP_DEBUG) {
  runDebugScript();
  process.exit(0);
}

import SketchClient from "./services/sketch-client/index.mjs";
import setupBrowserHub from "./services/browser-hub/index.mjs";
import setupExpressServer from "./services/express-server/index.mjs";
import ExportStore from "./services/export-store/index.mjs";
import { saveExport } from "./services/export-store/export-sketch.mjs";
import { getGeneratorObject } from "./services/session/index.mjs";
import setupFilewatchEventHandlers from "./services/filewatch-event-handlers/index.mjs";

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl });

const store = new ExportStore({ dir: EXPORT_FILE_DIR });

const main = () => {
  let hub;

  const server = setupExpressServer(sketch, {
    store,
    onExportSaved: ({ id }) => hub?.broadcast({ type: "export-saved", id }),
  });

  hub = setupBrowserHub({ server, sketch, allowedOrigins: config.allowedOrigins });

  // Ctrl+S in the sketch's edit mode sends its export without being asked.
  sketch.on("message", async (message) => {
    if (message.type !== "export") {
      return;
    }

    try {
      const { id } = await saveExport({ store, data: message.data, generatorObject: getGeneratorObject() });

      hub.broadcast({ type: "export-saved", id });
    } catch (error) {
      console.error(`[ oavp-webui ] Could not save the export: ${error.message}`);
      hub.broadcast({ type: "export-failed", message: error.message });
    }
  });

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
