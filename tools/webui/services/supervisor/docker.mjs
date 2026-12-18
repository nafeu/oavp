import { execFile } from "child_process";
import path from "path";
import { fileURLToPath } from "url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

export const LAUNCHER = path.resolve(__dirname, "../../../../oavp");

const run = (file, args, { timeoutMs = 600000 } = {}) =>
  new Promise((resolve, reject) => {
    execFile(file, args, { timeout: timeoutMs, maxBuffer: 4 * 1024 * 1024 }, (error, stdout, stderr) => {
      if (error) {
        reject(new Error((stderr || stdout || error.message).toString().trim() || error.message));
        return;
      }

      resolve(stdout.toString());
    });
  });

export const docker = (args) => run("docker", args, { timeoutMs: 60000 });

// Starts the container the same way `./oavp headless --detach` does, with the options in OAVP_SUPERVISE_ARGS
// (e.g. "--size 3840x2160 --smooth 2"). The first start builds the image, which takes a while.
export const launchHeadless = ({ extraArgs = "" } = {}) =>
  run(LAUNCHER, ["headless", "--detach", ...extraArgs.split(/\s+/).filter(Boolean)]);
