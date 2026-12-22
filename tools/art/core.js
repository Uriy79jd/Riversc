// Inkling-free, dependency-free engine core: math, noise, curves.
// Nothing in engine/ knows about the game; nothing here touches the page.
"use strict";
const TAU = Math.PI * 2;
const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const damp = (a, b, k, dt) => lerp(a, b, 1 - Math.exp(-k * dt));
const angDiff = (a, b) => { let d = (b - a) % TAU; if (d > Math.PI) d -= TAU; if (d < -Math.PI) d += TAU; return d; };
const hex = (h) => [(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255];

// Seeded random numbers, so the planet is the same on every device
function rng(seed) {
  let a = seed >>> 0;
  return () => { a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
}
const hash2 = (x, y) => { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; };
const hash3 = (x, y, z) => hash2(x + Math.imul(z, 7919), y + Math.imul(z, 104729));
function noise2(x, y) {
  const i = Math.floor(x), j = Math.floor(y); let f = x - i, g = y - j;
  f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g);
  return lerp(lerp(hash2(i, j), hash2(i + 1, j), f), lerp(hash2(i, j + 1), hash2(i + 1, j + 1), f), g) * 2 - 1;
}
function noise3(x, y, z) {
  const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z); let f = x - i, g = y - j, h = z - k;
  f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); h = h * h * (3 - 2 * h);
  const L = (kk) => lerp(lerp(hash3(i, j, kk), hash3(i + 1, j, kk), f), lerp(hash3(i, j + 1, kk), hash3(i + 1, j + 1, kk), f), g);
  return lerp(L(k), L(k + 1), h) * 2 - 1;
}
const fbm2 = (x, y, o = 4) => { let s = 0, a = .5; for (let i = 0; i < o; i++) { s += a * noise2(x, y); x = x * 2.03 + 17; y = y * 2.03 - 9; a *= .5; } return s; };

// Column-major 4x4 matrices
const M = {
  id: () => new Float32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
  mul(a, b) {
    const o = new Float32Array(16);
    for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++)
      o[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3];
    return o;
  },
  // translate * rotY * rotX * rotZ * scale
  trs(x, y, z, rx = 0, ry = 0, rz = 0, sx = 1, sy = sx, sz = sx) {
    const a = Math.cos(rx), b = Math.sin(rx), c = Math.cos(ry), d = Math.sin(ry), e = Math.cos(rz), f = Math.sin(rz);
    return new Float32Array([
      (c * e + d * b * f) * sx, a * f * sx, (-d * e + c * b * f) * sx, 0,
      (-c * f + d * b * e) * sy, a * e * sy, (d * f + c * b * e) * sy, 0,
      d * a * sz, -b * sz, c * a * sz, 0, x, y, z, 1]);
  },
  persp(fov, asp, n, f) { const t = 1 / Math.tan(fov / 2); return new Float32Array([t / asp, 0, 0, 0, 0, t, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0]); },
  ortho(s, n, f) { return new Float32Array([1 / s, 0, 0, 0, 0, 1 / s, 0, 0, 0, 0, -2 / (f - n), 0, 0, 0, -(f + n) / (f - n), 1]); },
  look(e, t, up = [0, 1, 0]) {
    const z = V.norm(V.sub(e, t)), x = V.norm(V.cross(up, z)), y = V.cross(z, x);
    return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -V.dot(x, e), -V.dot(y, e), -V.dot(z, e), 1]);
  },
  pt: (m, p) => [m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12], m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13], m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14]],
  // direction through the inverse transpose, good enough for non-uniform scale
  nrm(m, n) {
    const c = (i, j) => m[j * 4 + i];
    const a = c(0, 0), b = c(0, 1), d = c(0, 2), e = c(1, 0), f = c(1, 1), g = c(1, 2), h = c(2, 0), i = c(2, 1), j = c(2, 2);
    const s = Math.sign(a * (f * j - g * i) - b * (e * j - g * h) + d * (e * i - f * h)) || 1;
    return V.norm([
      s * ((f * j - g * i) * n[0] + (g * h - e * j) * n[1] + (e * i - f * h) * n[2]),
      s * ((d * i - b * j) * n[0] + (a * j - d * h) * n[1] + (b * h - a * i) * n[2]),
      s * ((b * g - d * f) * n[0] + (d * e - a * g) * n[1] + (a * f - b * e) * n[2])]);
  }
};
const V = {
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]], add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s], dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: (a) => Math.hypot(a[0], a[1], a[2]), norm: (a) => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
  mix: (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)]
};

// Catmull-Rom path through 2D points
function spline(pts, per = 12) {
  const o = [], g = (i) => pts[clamp(i, 0, pts.length - 1)];
  for (let i = 0; i < pts.length - 1; i++) for (let k = 0; k < per; k++) {
    const t = k / per, a = g(i - 1), b = g(i), c = g(i + 1), d = g(i + 2);
    o.push([0, 1].map((n) => .5 * (2 * b[n] + (c[n] - a[n]) * t + (2 * a[n] - 5 * b[n] + 4 * c[n] - d[n]) * t * t + (3 * b[n] - a[n] - 3 * c[n] + d[n]) * t * t * t)));
  }
  o.push(pts[pts.length - 1].slice(0, 2)); return o;
}

// Noise that joins up with itself after PLANET metres, so the world has no edge: keep going and you come back round.
const PLANET = 8160;
const pmod = (a, n) => ((a % n) + n) % n;
function pn(x, z, n, s = 0) {
  const u = x / PLANET * n, v = z / PLANET * n, i = Math.floor(u), j = Math.floor(v); let f = u - i, g = v - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g);
  const i0 = pmod(i, n) + s * 131, i1 = pmod(i + 1, n) + s * 131, j0 = pmod(j, n) + s * 977, j1 = pmod(j + 1, n) + s * 977;
  return lerp(lerp(hash2(i0, j0), hash2(i1, j0), f), lerp(hash2(i0, j1), hash2(i1, j1), f), g) * 2 - 1;
}
// the same with its slope, for finding the distance to a winding line
function pnd(x, z, n, s) {
  const k = n / PLANET, u = x * k, v = z * k, i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j, f = a * a * (3 - 2 * a), g = b * b * (3 - 2 * b), df = 6 * a * (1 - a) * k, dg = 6 * b * (1 - b) * k;
  const i0 = pmod(i, n) + s * 131, i1 = pmod(i + 1, n) + s * 131, j0 = pmod(j, n) + s * 977, j1 = pmod(j + 1, n) + s * 977, A = hash2(i0, j0), B = hash2(i1, j0), C2 = hash2(i0, j1), D = hash2(i1, j1);
  return [(lerp(lerp(A, B, f), lerp(C2, D, f), g)) * 2 - 1, 2 * df * lerp(B - A, D - C2, g), 2 * dg * lerp(C2 - A, D - B, f)];
}
const pfbm = (x, z, n, o, s = 0) => { let r = 0, a = .5; for (let i = 0; i < o; i++) { r += a * pn(x, z, n << i, s + i); a *= .5; } return r; };
// Work that can wait: generators run a few milliseconds a frame, so digging a cave never stops the picture
class Jobs { constructor() { this.q = []; } add(gen, first) { const j = { g: gen, done: false }; first ? this.q.unshift(j) : this.q.push(j); return j; } run(ms) { const t = performance.now(); while (this.q.length && performance.now() - t < ms) { const j = this.q[0]; if (j.g.next().done) { j.done = true; this.q.splice(this.q.indexOf(j), 1); } } } finish(j) { while (!j.g.next().done); j.done = true; const i = this.q.indexOf(j); if (i >= 0) this.q.splice(i, 1); } }
