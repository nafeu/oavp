// Headless check: the webui supervisor wakes the container for a page, and stops it when the page leaves.
// usage: ./oavp webui --supervise --idle-stop 20       (no container running)      then      node headless-checks/supervise.mjs
import { execFileSync } from "child_process";
import WebSocket from "ws";

const WEBUI = process.env.OAVP_WEBUI_URL || "ws://127.0.0.1:3001/ws";
const IDLE_STOP_S = Number(process.env.OAVP_CHECK_IDLE_STOP || 20);
const failures = [];

const check = (condition, label, detail = "") => {
  console.log(`${condition ? "ok  " : "FAIL"} ${label}${detail ? ` (${detail})` : ""}`);
  if (!condition) failures.push(label);
};
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const containerRunning = () => execFileSync("docker", ["ps", "--format", "{{.Names}}"]).toString().split("\n").includes("oavp-headless");
const waitFor = async (predicate, label, timeoutMs) => {
  const started = Date.now();
  while (!predicate()) {
    if (Date.now() - started > timeoutMs) { check(false, label, "timed out"); return false; }
    await sleep(100);
  }
  return true;
};

check(!containerRunning(), "no container is running to begin with");

const open = () => new Promise((resolve, reject) => {
  const socket = new WebSocket(WEBUI);
  const seen = { supervisor: [], sketch: null, screenshots: 0 };
  socket.on("message", (data) => {
    const message = JSON.parse(data.toString());
    if (message.type === "supervisor-status") seen.supervisor.push(message.state);
    if (message.type === "sketch-status") seen.sketch = message.connected;
    if (message.type === "screenshot") seen.screenshots += 1;
  });
  socket.on("open", () => resolve({ socket, seen }));
  socket.on("error", reject);
});

const page = await open();
const wokeAt = Date.now();

await waitFor(() => page.seen.supervisor.includes("running"), "the page's visit wakes the sketch", 300000);
check(page.seen.supervisor.includes("starting"), "the page is told it is waking up", page.seen.supervisor.join(" > "));
check(containerRunning(), "the container is running", `${Math.round((Date.now() - wokeAt) / 1000)} s to wake`);
await waitFor(() => page.seen.screenshots > 0, "a picture arrives once it is up", 20000);

// leaving starts the idle countdown.
page.socket.close();
const leftAt = Date.now();
await sleep((IDLE_STOP_S - 8) * 1000);
check(containerRunning(), "still running before the idle time is up");
const stopped = await waitFor(() => !containerRunning(), "stopped after the idle time", (IDLE_STOP_S + 30) * 1000);
if (stopped) {
  const seconds = Math.round((Date.now() - leftAt) / 1000);
  check(seconds >= IDLE_STOP_S - 2, "…not earlier than configured", `${seconds} s of ${IDLE_STOP_S} s`);
}

// coming back wakes it again, and the page can put it to sleep by hand.
const again = await open();
await waitFor(() => again.seen.supervisor.includes("running"), "a later visit wakes it again", 300000);
again.socket.send(JSON.stringify({ command: "sleep" }));
await waitFor(() => !containerRunning(), "the page can put it to sleep", 60000);
check(again.seen.supervisor.includes("stopped"), "…and is told", again.seen.supervisor.join(" > "));
again.socket.close();

console.log(failures.length ? `\n${failures.length} check(s) failed` : "\nall supervisor checks passed");
process.exit(failures.length ? 1 : 0);
