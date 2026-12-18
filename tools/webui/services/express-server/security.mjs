// Ids end up in file names and shell arguments, keep them to a safe alphabet.
const SAFE_ID = /^[A-Za-z0-9_-]+$/;
export const isSafeId = value => typeof value === "string" && value.length <= 128 && SAFE_ID.test(value);

// Requests that came through a proxy or tunnel (Cloudflare adds cf-ray / cf-connecting-ip) are remote.
// Endpoints that run local tooling are only for requests made directly on this machine.
export const isProxiedRequest = req => Boolean(
  req.headers["cf-ray"]
    || req.headers["cf-connecting-ip"]
    || req.headers["x-forwarded-for"]
    || req.headers["forwarded"]
);

// The few knobs a package request may turn, clamped. Anything else in the request is dropped.
export const sanitizePackageOptions = options => {
  const output = {};
  const input = options && typeof options === "object" ? options : {};
  const integer = (value, min, max) => (Number.isInteger(value) && value >= min && value <= max ? value : undefined);

  const fps = integer(input.fps, 1, 120);
  const brollFps = integer(input.brollFps, 1, 120);
  const seed = integer(input.seed, 0, 2147483647);
  const speed = typeof input.speed === "number" && input.speed >= 1 && input.speed <= 100 ? input.speed : undefined;
  const size = Array.isArray(input.size) && input.size.length === 2
    && input.size.every(side => integer(side, 320, 7680) !== undefined && side % 2 === 0)
    ? input.size
    : undefined;

  Object.entries({ fps, brollFps, seed, speed, size }).forEach(([key, value]) => {
    if (value !== undefined) {
      output[key] = value;
    }
  });

  return output;
};
