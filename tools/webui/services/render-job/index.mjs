import { randomUUID } from "crypto";

// The sketch's websocket library refuses messages over 64 KB, so long step lists travel in pieces.
export const MAX_CHUNK_CHARS = 30000;

export const chunkSteps = (steps, maxChars = MAX_CHUNK_CHARS) => {
  const chunks = [];
  let current = [];
  let size = 0;

  steps.forEach((step) => {
    const length = JSON.stringify(step).length + 1;

    if (current.length > 0 && size + length > maxChars) {
      chunks.push(current);
      current = [];
      size = 0;
    }

    current.push(step);
    size += length;
  });

  if (current.length > 0) {
    chunks.push(current);
  }

  return chunks;
};

// Runs one render job in the sketch (see src/render.pde) and follows it until it is done.
//
//   const done = await runRender({ sketch, params, onProgress });
//   // done: { id, ok: true, files: ["00042/timelapse.mp4", ...], frames: { timelapse, broll }, seconds }
//
// Rejects if the sketch refuses the job, reports an error, stops (cancel) or disconnects.
export const runRender = async ({ sketch, params, onProgress = () => {}, jobId = randomUUID() }) => {
  let cleanup = () => {};

  const finished = new Promise((resolve, reject) => {
    const onMessage = (message) => {
      if (message.data?.id !== jobId) {
        return;
      }

      if (message.type === "render-progress") {
        onProgress(message.data);
      }

      if (message.type === "render-done") {
        message.data.ok ? resolve(message.data) : reject(new Error(message.data.error || "The render failed."));
      }
    };

    const onClose = () => reject(new Error("The sketch disconnected during the render."));

    sketch.on("message", onMessage);
    sketch.on("close", onClose);

    cleanup = () => {
      sketch.off("message", onMessage);
      sketch.off("close", onClose);
    };
  });

  // Nobody awaits `finished` until the job started, so a rejection before that mustn't count as unhandled.
  finished.catch(() => {});

  try {
    const { steps = [], ...rest } = params;

    for (const chunk of chunkSteps(steps)) {
      await sketch.request({ command: "render-steps", jobId, steps: chunk });
    }

    const started = await sketch.request({ command: "render-start", jobId, ...rest });

    onProgress({ id: jobId, phase: "started", frame: 0, total: started.frames.timelapse + started.frames.broll });

    return await finished;
  } finally {
    cleanup();
  }
};

export const cancelRender = (sketch) => sketch.request({ command: "render-cancel" });
