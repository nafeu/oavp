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
