import { EventEmitter } from "events";

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

/**
 * Owns the headless container's lifecycle: starts it on demand, stops it when nobody is using it.
 *
 *   stopped ── wake() ──▶ starting ──(sketch said hello)──▶ running ──(idle, or sleep())──▶ stopping ──▶ stopped
 *                             └─(container died / timed out)──▶ failed ── wake() ──▶ starting
 *
 * Hard idle: with no browser page connected (and no render or package job running) for `idleStopMs` the container is
 * stopped. `docker stop` ends the JVM, so everything it held (including whatever leaked) goes back to the machine.
 * A page connecting to a stopped container wakes it. The sketch has its own, finer, soft idle (see src/idle.pde).
 *
 * Emits "status" ({ state, message }) on every change. Docker is reached through two injected functions so tests
 * don't need it:
 *   docker(args)  runs `docker <args>` and resolves with its stdout
 *   launch()      starts the container (./oavp headless --detach) and resolves once docker has started it
 */
export default class Supervisor extends EventEmitter {
  constructor({
    sketch,
    docker,
    launch,
    getClientCount = () => 0,
    isBusy = () => false,
    containerName = "oavp-headless",
    idleStopMs = 10 * 60 * 1000,
    startTimeoutMs = 4 * 60 * 1000,
    tickMs = 1000,
    pollMs = 250,
    containerCheckMs = 5000,
    log = console.log,
  }) {
    super();

    this.sketch = sketch;
    this.docker = docker;
    this.launch = launch;
    this.getClientCount = getClientCount;
    this.isBusy = isBusy;
    this.containerName = containerName;
    this.idleStopMs = idleStopMs;
    this.startTimeoutMs = startTimeoutMs;
    this.tickMs = tickMs;
    this.pollMs = pollMs;
    this.containerCheckMs = containerCheckMs;
    this.log = log;

    this.state = "stopped";
    this.message = "The sketch is asleep.";
    this.idleSince = null;
    this.lastClientCount = 0;
    this.booting = null;
    this.stopping = null;
    this.timer = null;
    this.closed = false;

    // The container went away by itself (exited, OOM, dead-man switch) while we thought it was running.
    this.sketch.on("close", () => {
      if (this.state === "running") {
        setTimeout(() => this.checkContainerGone(), 1500).unref?.();
      }
    });
  }

  get status() {
    return { state: this.state, message: this.message };
  }

  setState(state, message) {
    this.state = state;
    this.message = message;
    this.idleSince = null;
    this.log(`[ oavp-webui:supervisor ] ${state}: ${message}`);
    this.emit("status", this.status);
  }

  async containerRunning() {
    const out = await this.docker(["ps", "--filter", `name=^${this.containerName}$`, "--format", "{{.Names}}"]);

    return out.split("\n").map((line) => line.trim()).includes(this.containerName);
  }

  // At webui start: adopt a container that is already running (a previous webui died, or ./oavp headless was started
  // by hand) instead of fighting it for the port, then begin watching.
  async start() {
    this.closed = false;

    try {
      if (await this.containerRunning()) {
        this.log("[ oavp-webui:supervisor ] Adopting the running container.");
        this.setState("starting", "Connecting to the running sketch...");
        this.booting = this.waitUntilReady();
      }
    } catch (error) {
      this.setState("failed", `Docker isn't available (${firstLine(error.message)}).`);
    }

    this.timer = setInterval(() => this.tick(), this.tickMs);
    this.timer.unref?.();
  }

  async close({ stopContainer = true } = {}) {
    this.closed = true;
    clearInterval(this.timer);

    if (stopContainer && ["starting", "running"].includes(this.state)) {
      await this.sleep("The webui is shutting down.");
    }
  }

  tick() {
    if (this.closed) {
      return;
    }

    const clients = this.getClientCount();
    const arrived = clients > 0 && this.lastClientCount === 0;

    this.lastClientCount = clients;

    // Someone opened the page: wake the sketch. (A failed start is retried by the page's button, not on every visit.)
    if (arrived && this.state === "stopped") {
      this.wake().catch(() => {});
    }

    if (this.state !== "running") {
      this.idleSince = null;
      return;
    }

    if (clients > 0 || this.isBusy()) {
      this.idleSince = null;
      return;
    }

    if (this.idleSince === null) {
      this.idleSince = Date.now();
    } else if (Date.now() - this.idleSince >= this.idleStopMs) {
      this.sleep(`Nobody has been connected for ${Math.round(this.idleStopMs / 1000)} s.`).catch(() => {});
    }
  }

  // Starts the container and resolves once the sketch is answering. Safe to call repeatedly.
  async wake() {
    if (this.state === "stopping") {
      await this.stopping;
    }

    if (this.state === "running") {
      return this.status;
    }

    if (this.booting) {
      return this.booting;
    }

    this.booting = this.boot().finally(() => {
      this.booting = null;
    });

    return this.booting;
  }

  async boot() {
    this.setState("starting", "Waking up the sketch...");

    try {
      await this.launch();
    } catch (error) {
      this.setState("failed", `The sketch couldn't be started: ${firstLine(error.message)}`);
      return this.status;
    }

    return this.waitUntilReady();
  }

  async waitUntilReady() {
    const deadline = Date.now() + this.startTimeoutMs;
    let nextContainerCheck = Date.now() + this.containerCheckMs;

    while (!this.closed && this.state === "starting") {
      if (this.sketch.connected && this.sketch.lastEvents?.state) {
        this.setState("running", "The sketch is running.");
        return this.status;
      }

      if (Date.now() > deadline) {
        await this.docker(["stop", this.containerName]).catch(() => {});
        this.setState("failed", `The sketch didn't come up within ${Math.round(this.startTimeoutMs / 1000)} s.`);
        return this.status;
      }

      // A sketch that fails to compile exits at once (the container is --rm), don't wait out the whole timeout.
      if (Date.now() > nextContainerCheck) {
        nextContainerCheck = Date.now() + this.containerCheckMs;

        if (!(await this.containerRunning().catch(() => true))) {
          this.setState("failed", "The container exited while starting. Run ./oavp headless to see why.");
          return this.status;
        }
      }

      await sleep(this.pollMs);
    }

    return this.status;
  }

  // Stops the container (hard idle, or a page asked for it).
  async sleep(reason = "Stopped.") {
    if (this.stopping) {
      return this.stopping;
    }

    if (this.state === "stopped") {
      return this.status;
    }

    this.setState("stopping", reason);

    this.stopping = (async () => {
      try {
        await this.docker(["stop", this.containerName]);
      } catch (error) {
        // `docker stop` fails when the container is already gone, which is what we wanted.
        if (await this.containerRunning().catch(() => false)) {
          this.setState("failed", `The sketch couldn't be stopped: ${firstLine(error.message)}`);
          return this.status;
        }
      }

      this.setState("stopped", "The sketch is asleep.");
      return this.status;
    })().finally(() => {
      this.stopping = null;
    });

    return this.stopping;
  }

  async checkContainerGone() {
    if (this.state !== "running" || this.sketch.connected) {
      return;
    }

    try {
      if (!(await this.containerRunning())) {
        this.setState("stopped", "The sketch stopped on its own (idle, crash or out of memory).");
      }
    } catch (error) {
      // can't tell, leave the state alone
    }
  }
}

const firstLine = (text = "") => String(text).trim().split("\n")[0].slice(0, 300);
