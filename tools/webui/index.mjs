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
import Supervisor from "./services/supervisor/index.mjs";
import { docker, launchHeadless } from "./services/supervisor/docker.mjs";

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl });

const store = new ExportStore({ dir: EXPORT_FILE_DIR });

const main = () => {
  let hub;
  let server;

  // Only with --supervise: this webui starts and stops the headless container (see services/supervisor).
  const supervisor = config.supervise
    ? new Supervisor({
      sketch,
      docker,
      launch: () => launchHeadless({ extraArgs: config.superviseArgs }),
      getClientCount: () => hub?.wss.clients.size ?? 0,
      isBusy: () => sketch.lastEvents.state?.data?.rendering === true || server?.isPackaging?.() === true,
      idleStopMs: config.idleStopMs,
    })
    : null;

  server = setupExpressServer(sketch, {
    store,
    broadcast: (message) => hub?.broadcast(message),
  });

  hub = setupBrowserHub({ server, sketch, supervisor, allowedOrigins: config.allowedOrigins });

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

  sketch.start();
  supervisor?.start();

  let shuttingDown = false;

  const shutdown = (signal) => {
    if (shuttingDown) {
      return;
    }

    shuttingDown = true;
    console.log(`[ oavp-webui ] ${signal} received, shutting down...`);

    hub.close();
    server.close(() => {});

    // Keep-alive connections can hold server.close() open.
    const forceExit = setTimeout(() => process.exit(0), supervisor ? 20000 : 1500);

    forceExit.unref();

    // The container is stopped with the webui, so nothing is left running (and holding memory) without it.
    Promise.resolve(supervisor?.close()).finally(() => {
      sketch.stop();
      process.exit(0);
    });
  };

  process.on("SIGINT", () => shutdown("SIGINT"));
  process.on("SIGTERM", () => shutdown("SIGTERM"));
};

main();
