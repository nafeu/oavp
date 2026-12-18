import { isSafeId, isProxiedRequest, sanitizePackageOptions } from "./security.mjs";

describe("isSafeId", () => {
  it("accepts the ids oavp generates", () => {
    ["10_sketch", "00001", "my-sketch_2", "ABC123"].forEach((id) => expect(isSafeId(id)).toBe(true));
  });

  it("rejects path traversal, separators, spaces and non-strings", () => {
    [
      "../../src/sketch", "a/b", "a\\b", "..", ".", "name.json", "a b", "$(rm -rf)", "a;b", "", null, undefined, 12, {},
      "x".repeat(129),
    ].forEach((id) => expect(isSafeId(id)).toBe(false));
  });
});

describe("isProxiedRequest", () => {
  it("is false for a direct request", () => {
    expect(isProxiedRequest({ headers: { host: "localhost:3001" } })).toBe(false);
  });

  it("is true when Cloudflare or another proxy added its headers", () => {
    ["cf-ray", "cf-connecting-ip", "x-forwarded-for", "forwarded"].forEach((header) => {
      expect(isProxiedRequest({ headers: { [header]: "1.2.3.4" } })).toBe(true);
    });
  });
});

describe('sanitizePackageOptions', () => {
  it('keeps valid options', () => {
    expect(sanitizePackageOptions({ fps: 24, brollFps: 60, speed: 5, seed: 42, size: [1920, 1080] }))
      .toEqual({ fps: 24, brollFps: 60, speed: 5, seed: 42, size: [1920, 1080] });
  });

  it('drops anything invalid or unknown', () => {
    expect(sanitizePackageOptions({
      fps: 0, brollFps: '60', speed: 1000, seed: -1, size: [1921, 1080], name: '../../x', steps: [],
    })).toEqual({});
    expect(sanitizePackageOptions(null)).toEqual({});
    expect(sanitizePackageOptions('x')).toEqual({});
  });
});
