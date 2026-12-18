import fs from "fs/promises";
import path from "path";

import { isSafeId } from "../express-server/security.mjs";

// Saved sketches live in one directory as `<n>_sketch.json` (the sketch data object) next to `<n>_sketch.png`
// (the picture). The json alone is enough to rebuild a sketch; there is no other format.

const EXPORT_ID_PATTERN = /^(\d+)_sketch$/;

export default class ExportStore {
  constructor({ dir, log = console.log }) {
    this.dir = dir;
    this.log = log;
    this.queue = Promise.resolve(); // writes run one at a time so two exports can't take the same number
  }

  // Runs `task` after every earlier write has finished (whether or not it failed).
  serialized(task) {
    const run = this.queue.then(task, task);

    this.queue = run.catch(() => {});

    return run;
  }

  async writeAtomically(file, content) {
    const target = path.join(this.dir, file);
    const temporary = `${target}.${process.pid}.tmp`;

    await fs.writeFile(temporary, content);
    await fs.rename(temporary, target);
  }

  async ids() {
    const files = await fs.readdir(this.dir).catch((error) => {
      if (error.code === "ENOENT") {
        return [];
      }

      throw error;
    });

    return files
      .filter((file) => file.endsWith(".json"))
      .map((file) => file.slice(0, -".json".length))
      .filter((id) => isSafeId(id));
  }

  async nextId() {
    const files = await fs.readdir(this.dir).catch(() => []);

    // Any `<n>_sketch.*` (a leftover .txt or .png too) reserves its number.
    const numbers = files
      .map((file) => EXPORT_ID_PATTERN.exec(path.parse(file).name))
      .filter(Boolean)
      .map((match) => Number(match[1]));

    return `${Math.max(0, ...numbers) + 1}_sketch`;
  }

  // Saves a new sketch under the next number. `image` is a data url or a Buffer. Resolves with the id.
  save({ sketchDataObject, image }) {
    return this.serialized(async () => {
      await fs.mkdir(this.dir, { recursive: true });

      const id = await this.nextId();
      const picture = toBuffer(image);

      // The picture goes first, so a sketch never shows up in the viewer without one.
      if (picture) {
        await this.writeAtomically(`${id}.png`, picture);
      }

      await this.writeAtomically(`${id}.json`, JSON.stringify(sketchDataObject, null, 2));
      this.log(`[ oavp-webui:exports ] Saved ${id}`);

      return id;
    });
  }

  // Overwrites an existing sketch's json (the viewer's "save" edits name, tags and so on).
  update(id, sketchDataObject) {
    if (!isSafeId(id)) {
      return Promise.reject(new Error("Invalid sketch id."));
    }

    return this.serialized(async () => {
      await fs.mkdir(this.dir, { recursive: true });
      await this.writeAtomically(`${id}.json`, JSON.stringify(sketchDataObject, null, 2));
    });
  }

  async read(id) {
    if (!isSafeId(id)) {
      throw new Error("Invalid sketch id.");
    }

    return JSON.parse(await fs.readFile(path.join(this.dir, `${id}.json`), "utf-8"));
  }

  // Every saved sketch keyed by id. A file that can't be parsed is skipped and reported.
  async readAll() {
    const result = {};

    await Promise.all((await this.ids()).map(async (id) => {
      try {
        result[id] = await this.read(id);
      } catch (error) {
        this.log(`[ oavp-webui:exports ] Skipping ${id}.json: ${error.message}`);
      }
    }));

    return result;
  }
}

const toBuffer = (image) => {
  if (!image) {
    return null;
  }

  if (Buffer.isBuffer(image)) {
    return image;
  }

  const match = /^data:image\/png;base64,(.+)$/s.exec(image);

  if (!match) {
    throw new Error("The export image isn't a png data url.");
  }

  return Buffer.from(match[1], "base64");
};
