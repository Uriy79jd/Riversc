// Mesh building. Every model in the game is made here in code: no model files to load.
// Vertex: position 3, normal 3, colour 3 + glow 1, material 1, part id 1  (12 floats)
"use strict";
const MAT = { PLAIN: 0, SAND: 1, ROCK: 2, CAVE: 3, WATER: 4, SOFT: 5, PICTURE: 6, HOLO: 7, FLAT: 8, HOME: 9, PANEL: 10, PLANT: 11 };

class Geo {
  constructor() { this.v = []; this.i = []; this.n = 0; this.part = 0; }
  vert(p, n, c, mat, glow) { this.v.push(p[0], p[1], p[2], n[0], n[1], n[2], c[0], c[1], c[2], glow, mat, this.part); return this.n++; }
  next() { this.part = (this.part + .137) % 1; return this; }
  // A grid of points from f(u,v) -> [point, normal]
  grid(f, nu, nv, m, c, o = {}) {
    this.next(); const s = this.n, col = typeof c === "function" ? c : () => c;
    for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) {
      const [p, n] = f(i / nu, j / nv);
      this.vert(m ? M.pt(m, p) : p, m ? M.nrm(m, n) : n, col(i / nu, j / nv, p), o.mat || 0, o.glow || 0);
    }
    for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = s + j * (nu + 1) + i, b = a + nu + 1; this.i.push(a, b, a + 1, a + 1, b, b + 1); }
    return this;
  }
  sphere(m, c, o = {}) {
    const n = o.seg || 16, top = o.top ?? 0, bot = o.bot ?? 1;
    return this.grid((u, v) => { const a = u * TAU, b = lerp(top, bot, v) * Math.PI, p = [Math.sin(b) * Math.cos(a), Math.cos(b), Math.sin(b) * Math.sin(a)]; return [p, p]; }, n, Math.max(4, n * .6 | 0), m, c, o);
  }
  // Spin a [radius, height] profile round the y axis
  lathe(pr, m, c, o = {}) {
    const k = pr.length - 1, arc = o.arc ?? 1, sharp = o.sharp;
    if (sharp) { for (let s = 0; s < k; s++) { this.lathe([pr[s], pr[s + 1]], m, Array.isArray(c[0]) ? c[s] : c, { ...o, sharp: 0 }); } return this; }
    return this.grid((u, v) => {
      const a = u * TAU * arc, x = v * k, i = Math.min(k - 1, Math.floor(x)), f = x - i, r = lerp(pr[i][0], pr[i + 1][0], f), y = lerp(pr[i][1], pr[i + 1][1], f);
      const A = pr[Math.max(0, Math.round(x) - 1)], B = pr[Math.min(k, Math.round(x) + 1)]; let dr = B[0] - A[0], dy = B[1] - A[1]; const l = Math.hypot(dr, dy) || 1;
      const q = o.flip ? -1 : 1, nr = -dy / l * q, ny = dr / l * q;
      return [[r * Math.cos(a), y, r * Math.sin(a)], [nr * Math.cos(a), ny, nr * Math.sin(a)]];
    }, o.seg || 18, k, m, c, o);
  }
  cyl(m, c, o = {}) { const r = o.r2 ?? 1; return this.lathe([[0, 1], [r, 1], [1, 0], [0, 0]], m, c, { ...o, sharp: 1 }); }
  cone(m, c, o = {}) { return this.lathe([[.001, 1], [1, 0]], m, c, o); }
  disc(m, c, o = {}) { return this.grid((u, v) => [[Math.cos(u * TAU) * v, 0, Math.sin(u * TAU) * v], [0, 1, 0]], o.seg || 24, 1, m, c, o); }
  torus(r, m, c, o = {}) {
    const arc = o.arc ?? 1;
    return this.grid((u, v) => { const a = u * TAU * arc, b = v * TAU, k = 1 + r * Math.cos(b); return [[k * Math.cos(a), r * Math.sin(b), k * Math.sin(a)], [Math.cos(b) * Math.cos(a), Math.sin(b), Math.cos(b) * Math.sin(a)]]; }, o.seg || 28, o.tube || 8, m, c, o);
  }
  box(m, c, o = {}) {
    const F = [[0, 1, 2, 1], [0, 1, 2, -1], [1, 2, 0, 1], [1, 2, 0, -1], [2, 0, 1, 1], [2, 0, 1, -1]]; this.next(); const part = this.part;
    for (const [a, b, k, s] of F) {
      const st = this.n; for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const p = [0, 0, 0], n = [0, 0, 0]; p[a] = u; p[b] = v; p[k] = s; n[k] = s; this.part = part; this.vert(M.pt(m, p), M.nrm(m, n), c, o.mat || 0, o.glow || 0); }
      this.i.push(st, st + 1, st + 2, st, st + 2, st + 3);
    } return this;
  }
  // Round-ended tube between two points
  limb(a, b, r1, r2, c, o = {}) {
    const d = V.sub(b, a), l = V.len(d), y = V.norm(d), x = V.norm(V.cross(Math.abs(y[1]) > .9 ? [1, 0, 0] : [0, 1, 0], y)), z = V.cross(x, y);
    const m = new Float32Array([...x, 0, ...y, 0, ...z, 0, ...a, 1]), pr = [];
    for (let i = 0; i <= 3; i++) { const t = i / 3 * Math.PI / 2; pr.push([r2 * Math.sin(t) + .0005, l + r2 * Math.cos(t)]); }
    for (let i = 0; i <= 3; i++) { const t = Math.PI / 2 + i / 3 * Math.PI / 2; pr.push([r1 * Math.sin(t) + .0005, r1 * Math.cos(t)]); }
    return this.lathe(pr, m, c, { seg: 10, ...o });
  }
  // Triangles with their own flat normals
  facets(pts, tris, m, c, o = {}) {
    this.next(); const col = typeof c === "function" ? c : () => c;
    for (const t of tris) {
      const p = t.map((k) => m ? M.pt(m, pts[k]) : pts[k]); let n = V.norm(V.cross(V.sub(p[1], p[0]), V.sub(p[2], p[0])));
      const st = this.n; for (const q of p) this.vert(q, n, col(q, n), o.mat || 0, o.glow || 0); this.i.push(st, st + 1, st + 2);
    } return this;
  }
  data() { return { v: new Float32Array(this.v), i: this.n > 65535 ? new Uint32Array(this.i) : new Uint16Array(this.i) }; }
}

// A stone: a round blob sliced by random flat planes, so it has the flat faces and hard edges of broken rock
function icosphere(sub) {
  const t = (1 + Math.sqrt(5)) / 2; let P = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(V.norm);
  let T = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]];
  while (sub--) {
    const mid = new Map(), g = (a, b) => { const k = a < b ? a * 1e5 + b : b * 1e5 + a; if (!mid.has(k)) { mid.set(k, P.length); P.push(V.norm(V.add(P[a], P[b]))); } return mid.get(k); };
    T = T.flatMap(([a, b, c]) => { const x = g(a, b), y = g(b, c), z = g(c, a); return [[a, x, z], [b, y, x], [c, z, y], [x, y, z]]; });
  } return { P, T };
}
function rockGeo(seed, o = {}) {
  const R = rng(seed), { P, T } = icosphere(o.sub ?? 3), cuts = [];
  for (let i = 0; i < (o.cuts || 15); i++) { const a = R() * TAU, y = R() * 2 - 1, s = Math.sqrt(1 - y * y); cuts.push([[Math.cos(a) * s, y, Math.sin(a) * s], .55 + R() * .3]); }
  const pts = P.map((p) => {
    let q = V.mul(p, 1 + .12 * noise3(p[0] * 1.6 + seed, p[1] * 1.6, p[2] * 1.6));
    for (const [n, d] of cuts) { const k = V.dot(q, n) - d; if (k > 0) q = V.sub(q, V.mul(n, k)); }
    return [q[0] * (o.sx || 1), q[1] * (o.sy || .8), q[2] * (o.sz || 1)];
  });
  const g = new Geo(), c = o.color || hex(0xb5553f);
  return g.facets(pts, T, null, c, { mat: o.mat ?? MAT.ROCK });
}

// Surface nets: turns a solid/air function into a smooth mesh. Used to hollow out the caves and the home.
// A generator, so a cave can be dug a few milliseconds at a time while you walk toward it. `keep` can drop parts of the skin.
function* surfaceNets(f, min, max, cell, color, mat, keep) {
  const n = [0, 1, 2].map((k) => Math.ceil((max[k] - min[k]) / cell) + 1), [nx, ny, nz] = n, D = new Float32Array(nx * ny * nz), at = (i, j, k) => i + nx * (j + ny * k);
  for (let k = 0; k < nz; k++) for (let i = 0; i < nx; i++) { const col = f.column(min[0] + i * cell, min[2] + k * cell); for (let j = 0; j < ny; j++) D[at(i, j, k)] = col(min[1] + j * cell); if (i === nx - 1) yield; }
  const g = new Geo(), id = new Int32Array(nx * ny * nz).fill(-1), c8 = []; for (let i = 0; i < 8; i++) c8.push([i & 1, i >> 1 & 1, i >> 2 & 1]);
  for (let k = 0; k < nz - 1; k++) { yield; for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    let mask = 0; const d = c8.map(([a, b, c], q) => { const x = D[at(i + a, j + b, k + c)]; if (x < 0) mask |= 1 << q; return x; });
    if (mask === 0 || mask === 255) continue;
    let s = [0, 0, 0], m = 0;
    for (let a = 0; a < 8; a++) for (let b = 1; b < 8; b <<= 1) { const e = a | b; if (e === a) continue; if ((d[a] < 0) === (d[e] < 0)) continue; const t = d[a] / (d[a] - d[e]); m++; for (let q = 0; q < 3; q++) s[q] += lerp(c8[a][q], c8[e][q], t); }
    const p = [min[0] + (i + s[0] / m) * cell, min[1] + (j + s[1] / m) * cell, min[2] + (k + s[2] / m) * cell];
    const G = (q) => c8.reduce((t, c, x) => t + d[x] * (c[q] ? 1 : -1), 0), nn = V.mul(V.norm([G(0), G(1), G(2)]), -1);
    if (!keep || keep(p)) id[at(i, j, k)] = g.vert(p, nn, color(p, nn), mat, 0);
  } }
  for (let k = 1; k < nz - 1; k++) { if (k % 8 === 0) yield; for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
    const a = D[at(i, j, k)] < 0, q = (w, x, y, z) => { if (w >= 0 && x >= 0 && y >= 0 && z >= 0) g.i.push(w, x, y, w, y, z); };
    if (a !== D[at(i + 1, j, k)] < 0) q(id[at(i, j, k)], id[at(i, j - 1, k)], id[at(i, j - 1, k - 1)], id[at(i, j, k - 1)]);
    if (a !== D[at(i, j + 1, k)] < 0) q(id[at(i, j, k)], id[at(i - 1, j, k)], id[at(i - 1, j, k - 1)], id[at(i, j, k - 1)]);
    if (a !== D[at(i, j, k + 1)] < 0) q(id[at(i, j, k)], id[at(i - 1, j, k)], id[at(i - 1, j - 1, k)], id[at(i, j - 1, k)]);
  } } return g;
}
