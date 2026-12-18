import fs from "fs";
import os from "os";
import path from "path";

import { readSketchToken, buildSketchUrl, redactSketchUrl } from "./index.mjs";

const TOKEN = "0123456789abcdef0123456789abcdef";

describe("sketch token", () => {
  let dir;
  let file;

  beforeEach(() => {
    dir = fs.mkdtempSync(path.join(os.tmpdir(), "oavp-token-"));
    file = path.join(dir, ".oavp-token");
  });

  afterEach(() => fs.rmSync(dir, { recursive: true, force: true }));

  it("reads the token from the environment first, then the file", () => {
    fs.writeFileSync(file, `${TOKEN}\n`);

    expect(readSketchToken({ env: {}, file })).toBe(TOKEN);
    expect(readSketchToken({ env: { OAVP_SKETCH_TOKEN: "env-token-env-token-1234" }, file })).toBe("env-token-env-token-1234");
  });

  it("ignores missing files and malformed tokens", () => {
    expect(readSketchToken({ env: {}, file })).toBeNull();

    fs.writeFileSync(file, "short\n");
    expect(readSketchToken({ env: {}, file })).toBeNull();

    fs.writeFileSync(file, "has spaces and/slashes 0123456789\n");
    expect(readSketchToken({ env: {}, file })).toBeNull();
    expect(readSketchToken({ env: { OAVP_SKETCH_TOKEN: "bad token" } })).toBeNull();
  });

  it("builds the websocket url with the token in the path, and lets OAVP_SKETCH_URL win", () => {
    fs.writeFileSync(file, TOKEN);

    expect(buildSketchUrl({ env: {}, file })).toBe(`ws://127.0.0.1:6287/commands/${TOKEN}`);
    expect(buildSketchUrl({ env: {}, file: path.join(dir, "missing") })).toBe("ws://127.0.0.1:6287/commands");
    expect(buildSketchUrl({ env: { OAVP_SKETCH_URL: "ws://example:1/x" }, file })).toBe("ws://example:1/x");
  });

  it("redacts the token for logs", () => {
    expect(redactSketchUrl(`ws://127.0.0.1:6287/commands/${TOKEN}`)).toBe("ws://127.0.0.1:6287/commands/***");
    expect(redactSketchUrl("ws://127.0.0.1:6287/commands")).toBe("ws://127.0.0.1:6287/commands");
  });
});
