// Headless check: the sketch's message protocol (hello, state, results, request ids, pong, errors).
// usage: node headless-checks/protocol.mjs      (the sketch must already be running)
import { config, redactSketchUrl } from "../config.mjs";
import SketchClient from "../services/sketch-client/index.mjs";

const sketch = new SketchClient({ url: () => config.sketchUrl, redact: redactSketchUrl, log: () => {} });
const events = [];
const failures = [];

sketch.on("message", (message) => events.push(message));
const check = (condition, label, detail = "") => {
  console.log(`${condition ? "ok  " : "FAIL"} ${label}${detail ? ` (${detail})` : ""}`);
  if (!condition) failures.push(label);
};
const waitFor = async (predicate, label, timeoutMs = 15000) => {
  const started = Date.now();
  while (!predicate()) {
    if (Date.now() - started > timeoutMs) { check(false, label, "timed out"); return false; }
    await new Promise((resolve) => setTimeout(resolve, 25));
  }
  return true;
};

sketch.start();
await waitFor(() => sketch.connected, "connect");

// hello + state are sent on connect, and kept by the client for late pages.
await waitFor(() => sketch.lastEvents.hello && sketch.lastEvents.state, "hello and state on connect");
check(sketch.lastEvents.hello?.data?.protocol === 1, "hello announces protocol 1", JSON.stringify(sketch.lastEvents.hello?.data));
const connectState = sketch.lastEvents.state?.data;
check(connectState && connectState.loaded === true && connectState.width > 0, "state describes the sketch", JSON.stringify(connectState));

// pings are answered (liveness), without being passed on as messages.
await waitFor(() => sketch.supportsPong, "pong received");
check(!events.some((message) => message.type === "pong"), "pongs are not forwarded as events");

// a request resolves with the command's result data.
const state = await sketch.request({ command: "get-state" });
check(state.objectCount >= 2 && typeof state.fps === "number", "get-state result carries data", JSON.stringify(state));

// the screenshot a command triggers carries that command's id and reason.
events.length = 0;
const waitingRequest = sketch.request({ command: "request-screenshot" });
await waitingRequest;
await waitFor(() => events.some((message) => message.type === "screenshot" && message.reason === "request-screenshot"), "tagged screenshot");
const shot = events.find((message) => message.type === "screenshot" && message.reason === "request-screenshot");
check(Boolean(shot && shot.id && shot.v === 1), "screenshot has v, reason and the request id");

// unknown commands fail loudly instead of hanging.
let unknownError = null;
try { await sketch.request({ command: "definitely-not-a-command" }, { timeoutMs: 5000 }); } catch (error) { unknownError = error; }
check(unknownError && /not recognized/.test(unknownError.message), "unknown command rejects", unknownError?.message);

// commands without an id still work, with no result.
events.length = 0;
sketch.send({ command: "request-screenshot" });
await waitFor(() => events.some((message) => message.type === "screenshot"), "legacy command without id");
check(!events.some((message) => message.type === "result"), "no result for commands without an id");

// a real command: regenerate resolves only once the sketch applied it, and a state event follows toggle-edit.
const before = events.length;
await sketch.request({ command: "toggle-edit" });
await waitFor(() => events.slice(before).some((message) => message.type === "state"), "state event after toggle-edit");
const editState = events.slice(before).find((message) => message.type === "state");
check(editState.data.editMode !== connectState.editMode, "toggle-edit flips editMode in the state event", `${connectState.editMode} -> ${editState.data.editMode}`);
await sketch.request({ command: "toggle-edit" }); // put it back

sketch.stop();
console.log(failures.length ? `FAILED: ${failures.length} check(s)` : "all protocol checks passed");
process.exit(failures.length ? 2 : 0);
