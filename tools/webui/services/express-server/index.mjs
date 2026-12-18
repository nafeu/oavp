import express from "express";
import path from "path";
import { fileURLToPath } from "url";
import fs from 'fs/promises';
import http from 'http';
import { spawn } from 'child_process';

import { getSketchDataObjects } from "./helpers.mjs";
import { generateName, getFormattedSketchName } from "../name-generator/index.mjs";
import { getNamesByColorPalette } from "../color-palette-info/index.mjs";
import { getPrintSizeOptions } from "../print-size-info/index.mjs";
import { generateTimelapse } from '../editor-sequence-generator/index.mjs';
import { getConceptMapMeta } from '../concept-maps/index.mjs';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

import { OAVP_OBJECT_PROPERTIES, EXPORT_FILE_DIR } from "../../constants.mjs";
import { config } from "../../config.mjs";
import { isSafeId, isProxiedRequest } from "./security.mjs";

import {
  emitGeneratedSketchToServer,
  loadSketchDataObjectToServer,
  reseedSketchOnServer,
} from "../../helpers.mjs";

const app = express();

const setupExpressServer = ws => {
  app.set("view engine", "ejs");
  app.use(express.json());
  app.use(express.static(path.join(__dirname, "../../public")));
  app.use(express.static(path.join(__dirname, "../../../../exports")));
  app.set("views", path.join(__dirname, "../../views"));

  app.locals.OAVP_OBJECT_PROPERTIES = JSON.stringify(OAVP_OBJECT_PROPERTIES);
  app.locals.SKETCH_DATA_OBJECTS = {};
  app.locals.CONCEPT_MAP_META = getConceptMapMeta();

  app.use((req, res, next) => {
    console.log(
      `[ oavp-webui ] Received ${req.method} request at ${req.url
      } : ${JSON.stringify(req.body).length}`,
    );
    next();
  });

  app.get("/", (req, res) => res.render("controls", { query: req.query }));
  app.get("/viewer", async (req, res) => {
    try {
      app.locals.SKETCH_DATA_OBJECTS = (await getSketchDataObjects());
    } catch (err) {
      console.error(err);

      console.log(
        `[ oavp-webui:express-server ] Error getting export filenames...`,
      );
    }

    res.render("viewer");
  });
  app.get("/prefab-editor", (req, res) => res.render("prefab-editor"));

  app.get("/api", (req, res) => {
    res.sendStatus(200);
  });

  app.post("/api/command", async (req, res) => {
    const {
      command,
      ...params
    } = req.body;

    if (!ws.connected) {
      res.status(503).json({
        status: "failure",
        message: "The sketch isn't connected. Start oavp (or ./oavp headless) and try again.",
      });
      return;
    }

    try {
      await handleApiCommand({ command, params, res });
    } catch (error) {
      // The sketch reported an error, didn't answer in time, or disconnected mid-command.
      console.error(`[ oavp-webui ] Command "${command}" failed: ${error.message}`);
      res.status(502).json({ status: "failure", message: error.message });
    }
  });

  const handleApiCommand = async ({ command, params, res }) => {
    if (command === "refresh") {
      const objects = await emitGeneratedSketchToServer({
        ws,
        options: { conceptMaps: params.conceptMaps || [] }
      });

      res.json({
        status: "success",
        message: `Emitted generated sketch to server.`,
        data: objects,
      });
    }

    else if (command === "regenerate") {
      const objects = await emitGeneratedSketchToServer({
        ws,
        options: {
          isFeelingLucky: true,
          conceptMaps: params.conceptMaps || []
        },
      });

      res.json({
        status: "success",
        message: `Resetting previous sketch, generating a new sketch, randomize colors.`,
        data: objects,
      });
    }

    else if (command === "load") {
      const loadedSketch = await loadSketchDataObjectToServer({ ws, sketchDataObject: params.sketchDataObject });
      res.json({
        status: "success",
        message: `Resetting previous sketch, loading sketchDataObject.`,
        data: loadedSketch,
      });
    }

    else if (command === "reseed") {
      const reseedObjects = await reseedSketchOnServer({ ws, sketchDataObject: params.sketchDataObject });
      res.json({
        status: "success",
        message: `Re-seeded generated objects in active sketch.`,
        data: reseedObjects,
      });
    }

    else if (command === "reset") {
      await ws.request({ command: "reset" });
      res.json({
        status: "success",
        message: `Removed all objects from sketch.`,
      });
    }

    else {
      res.json({
        status: "failure",
        message: `Unrecognized command: ${command}`,
      });
    }
  };

  app.get("/api/name", (req, res) => {
    res.json({ name: generateName() })
  });

  app.get("/api/preset-dump", async (req, res) => {
    try {
      const presetDumpPath = path.join(__dirname, "../../preset-dump.txt");
      const content = await fs.readFile(presetDumpPath, 'utf-8');
      res.json({ content });
    } catch (err) {
      console.error(err);
      res.status(500).json({ error: 'Failed to read preset-dump.txt' });
    }
  });

  app.post("/api/colors", (req, res) => {
    const { colors } = req.body;

    res.json({ colorNames: getNamesByColorPalette(colors) });
  });

  app.post("/api/save-sketch", async (req, res) => {
    const { filename, sketchDataObject } = req.body;

    if (!isSafeId(filename)) {
      res.status(400).json({ error: "filename may only contain letters, numbers, - and _" });
      return;
    }

    try {
      await fs.writeFile(path.join(EXPORT_FILE_DIR, `${filename}.json`), JSON.stringify(sketchDataObject, null, 2), 'utf-8');

      res.json({ message: `Saved ${EXPORT_FILE_DIR}/${filename}.json successfully` });
    } catch (err) {
      console.error(err);

      res.status(500).json({ error: String(err) });
    }
  })

  app.post("/api/package", async (req, res) => {
    const { sketchDataObject, exportId } = req.body;

    // Rewrites src/sketch.pde and launches the app, so it stays local-only until render jobs replace it.
    if (isProxiedRequest(req)) {
      res.status(403).json({ message: "Packaging is only available on the machine running oavp." });
      return;
    }

    if (!isSafeId(sketchDataObject?.id) || !isSafeId(exportId)) {
      res.status(400).json({ message: "Invalid sketch or export id." });
      return;
    }

    console.log(`[ oavp-webui:package ] Generating timelapse code...`);
    const timelapse = generateTimelapse(sketchDataObject);

    console.log(`[ oavp-webui:package ] Overwriting src/sketch.pde...`);
    await fs.writeFile(`../../src/sketch.pde`, timelapse);

    // res.json({ 'success': 'early short' }); return;

    console.log(`[ oavp-webui:package ] Exporting social.txt for ${sketchDataObject.id}...`);
    await fs.writeFile(`../../package-export-files/${sketchDataObject.id}_social.txt`, sketchDataObject.socialMediaTextContent);


    const child = spawn('bash', [
      './package.sh',
      sketchDataObject.id,
      exportId,
      getFormattedSketchName(sketchDataObject),
      ...getPrintSizeOptions(sketchDataObject)
    ]);

    child.stdout.on('data', (data) => {
      console.log(data.toString());
    });

    child.stderr.on('data', (data) => {
      console.log(data.toString());
    });

    child.on('error', (error) => {
      console.error(`[ oavp-webui:package ] Failed to run package.sh: ${error}`);
      res.status(500).json({ message: 'Failed to run package.sh.' });
    });

    child.on('close', (code) => {
      console.log(`[ oavp-webui:package ] Package creation concluded.`);
      if (code === 0) {
        res.json({ message: 'package.sh script executed successfully.' });
      } else {
        res.status(500).json({ message: 'package.sh script execution failed.' });
      }
    });
  })

  const server = http.createServer(app);

  server.on("error", (error) => {
    if (error.code === "EADDRINUSE") {
      console.error(`[ oavp-webui:webserver ] Port ${config.port} is already in use (is the webui already running?).`);
      process.exit(1);
    }

    throw error;
  });

  server.listen(config.port, config.host, () => {
    console.log(
      `[ oavp-webui:webserver ] Webui is running at http://${config.host}:${config.port}`,
    );
  });

  server.setTimeout(900000);

  return server;
};

export default setupExpressServer;
