// Headless check: soft idle (pause and resume) and the dead-man switch.
// usage: ./oavp headless --detach --idle-pause 5 --idle-exit 25      then      node headless-checks/idle.mjs
// The check ends by going silent on purpose, the container is expected to exit by itself.
import { execFileSync } from "child_process";
import { config, redactSketchUrl } from "../config.mjs";
import SketchClient from "../services/sketch-client/index.mjs";

const PAUSE_S = Number(process.env.OAVP_CHECK_IDLE_PAUSE || 5);
const EXIT_S = Number(process.env.OAVP_CHECK_IDLE_EXIT || 25);

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl, log: () => {} });
const states = [];
const failures = [];

sketch.on("message", (message) => message.type === "state" && states.push(message.data));
const check = (condition, label, detail = "") => {
  console.log(`${condition ? "ok  " : "FAIL"} ${label}${detail ? ` (${detail})` : ""}`);
  if (!condition) failures.push(label);
};
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const waitFor = async (predicate, label, timeoutMs = 15000) => {
  const started = Date.now();
  while (!predicate()) {
    if (Date.now() - started > timeoutMs) { check(false, label, "timed out"); return false; }
    await sleep(25);
  }
  return true;
};
const containerRunning = () => execFileSync("docker", ["ps", "--format", "{{.Names}}"]).toString().split("\n").includes("oavp-headless");
const containerCpu = () => Number.parseFloat(execFileSync("docker", ["stats", "--no-stream", "--format", "{{.CPUPerc}}", "oavp-headless"]).toString());

sketch.start();
await waitFor(() => sketch.connected, "connect");
await waitFor(() => sketch.lastEvents.state, "state on connect");
const first = await sketch.request({ command: "get-state" });
check(first.paused === false, "starts running");

// pings every second don't count as activity: with only pings, the sketch pauses.
await waitFor(() => states.some((state) => state.paused === true), "pauses without commands", (PAUSE_S + 15) * 1000);
await sleep(2500);
const cpuPaused = containerCpu();
check(cpuPaused < 40, "container CPU drops while paused", `${cpuPaused}%`);

// a command wakes it, is answered, and a state event says it's running again.
states.length = 0;
const started = Date.now();
const woken = await sketch.request({ command: "get-state" });
check(woken.paused === false, "a command wakes the sketch", `${Date.now() - started} ms`);
await waitFor(() => states.some((state) => state.paused === false), "resume is announced in a state event");

// it pauses again after going quiet.
states.length = 0;
await waitFor(() => states.some((state) => state.paused === true), "pauses again", (PAUSE_S + 15) * 1000);

// go silent (not even pings): the dead-man switch ends the process, the container (--rm) disappears.
sketch.stop();
const silentSince = Date.now();
const gone = await waitFor(() => !containerRunning(), "container exits when the webui is gone", (EXIT_S + 30) * 1000);
if (gone) {
  const seconds = Math.round((Date.now() - silentSince) / 1000);
  check(seconds >= EXIT_S - 2, "…not before the configured time", `${seconds} s of ${EXIT_S} s`);
}

console.log(failures.length ? `\n${failures.length} check(s) failed` : "\nall idle checks passed");
process.exit(failures.length ? 1 : 0);
