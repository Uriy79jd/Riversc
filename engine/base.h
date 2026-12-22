// Rivers engine: shared types. Plain C++20, no libraries, the same on every platform.
#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <functional>
#include <map>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>
using f32 = float; using f64 = double; using u8 = uint8_t; using u16 = uint16_t; using u32 = uint32_t; using i32 = int32_t; using str = std::string;
template <class T> using vec = std::vector<T>;
constexpr f32 PI = 3.14159265358979f, TAU = PI * 2;
inline f32 clampf(f32 x, f32 a = 0, f32 b = 1) { return x < a ? a : x > b ? b : x; }
inline f32 lerp(f32 a, f32 b, f32 t) { return a + (b - a) * t; }
inline f32 smooth(f32 a, f32 b, f32 x) { x = clampf((x - a) / (b - a)); return x * x * (3 - 2 * x); }
inline f32 damp(f32 a, f32 b, f32 k, f32 dt) { return lerp(a, b, 1 - std::exp(-k * dt)); }
inline f32 angDiff(f32 a, f32 b) { f32 d = std::fmod(b - a, TAU); if (d > PI) d -= TAU; if (d < -PI) d += TAU; return d; }

struct V3 { f32 x = 0, y = 0, z = 0; f32& operator[](int i) { return (&x)[i]; } f32 operator[](int i) const { return (&x)[i]; } };
inline V3 operator+(V3 a, V3 b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; } inline V3 operator-(V3 a, V3 b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
inline V3 operator*(V3 a, f32 s) { return {a.x * s, a.y * s, a.z * s}; } inline V3 operator*(V3 a, V3 b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; } inline V3& operator+=(V3& a, V3 b) { a = a + b; return a; }
inline f32 dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; } inline V3 cross(V3 a, V3 b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
inline f32 len(V3 a) { return std::sqrt(dot(a, a)); } inline V3 norm(V3 a) { f32 l = len(a); return l > 1e-9f ? a * (1 / l) : a; } inline V3 mix(V3 a, V3 b, f32 t) { return {lerp(a.x, b.x, t), lerp(a.y, b.y, t), lerp(a.z, b.z, t)}; }
inline V3 hex(u32 h) { return {(h >> 16 & 255) / 255.f, (h >> 8 & 255) / 255.f, (h & 255) / 255.f}; }
inline f32 hyp(f32 a, f32 b) { return std::sqrt(a * a + b * b); }
struct V4 { f32 x = 0, y = 0, z = 0, w = 0; }; inline V4 v4(V3 a, f32 w = 0) { return {a.x, a.y, a.z, w}; }

// Column-major 4x4
struct M4 { f32 m[16] = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1};
  V3 pt(V3 p) const { return {m[0] * p.x + m[4] * p.y + m[8] * p.z + m[12], m[1] * p.x + m[5] * p.y + m[9] * p.z + m[13], m[2] * p.x + m[6] * p.y + m[10] * p.z + m[14]}; } };
inline M4 operator*(const M4& a, const M4& b) { M4 o; for (int c = 0; c < 4; c++) for (int r = 0; r < 4; r++) o.m[c * 4 + r] = a.m[r] * b.m[c * 4] + a.m[4 + r] * b.m[c * 4 + 1] + a.m[8 + r] * b.m[c * 4 + 2] + a.m[12 + r] * b.m[c * 4 + 3]; return o; }
inline M4 trs(f32 x, f32 y, f32 z, f32 rx = 0, f32 ry = 0, f32 rz = 0, f32 sx = 1, f32 sy = -1e9f, f32 sz = -1e9f) { // move * turn y * turn x * turn z * scale
  sy = sy == -1e9f ? sx : sy; sz = sz == -1e9f ? sx : sz; f32 a = std::cos(rx), b = std::sin(rx), c = std::cos(ry), d = std::sin(ry), e = std::cos(rz), f = std::sin(rz);
  M4 o; f32 v[16] = {(c * e + d * b * f) * sx, a * f * sx, (-d * e + c * b * f) * sx, 0, (-c * f + d * b * e) * sy, a * e * sy, (d * f + c * b * e) * sy, 0, d * a * sz, -b * sz, c * a * sz, 0, x, y, z, 1}; std::memcpy(o.m, v, 64); return o; }
inline M4 basis(V3 x, V3 y, V3 z, V3 p) { M4 o; f32 v[16] = {x.x, x.y, x.z, 0, y.x, y.y, y.z, 0, z.x, z.y, z.z, 0, p.x, p.y, p.z, 1}; std::memcpy(o.m, v, 64); return o; }
inline M4 scaled(f32 x, f32 y, f32 z, f32 sx, f32 sy, f32 sz) { return trs(x, y, z, 0, 0, 0, sx, sy, sz); }
inline M4 persp(f32 fov, f32 asp, f32 n, f32 f) { f32 t = 1 / std::tan(fov / 2); M4 o; f32 v[16] = {t / asp, 0, 0, 0, 0, t, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0}; std::memcpy(o.m, v, 64); return o; } // GL depth; the Metal layer remaps
inline M4 ortho(f32 s, f32 n, f32 f) { M4 o; o.m[0] = o.m[5] = 1 / s; o.m[10] = -2 / (f - n); o.m[14] = -(f + n) / (f - n); return o; }
inline M4 lookAt(V3 e, V3 t) { V3 z = norm(e - t), x = norm(cross({0, 1, 0}, z)), y = cross(z, x); M4 o; f32 v[16] = {x.x, y.x, z.x, 0, x.y, y.y, z.y, 0, x.z, y.z, z.z, 0, -dot(x, e), -dot(y, e), -dot(z, e), 1}; std::memcpy(o.m, v, 64); return o; }
M4 inverse(const M4& m);

// Seeded numbers, so the planet is the same on every device
struct Rng { u32 a; explicit Rng(u32 s) : a(s) {} f32 operator()() { a += 0x6D2B79F5u; u32 t = (a ^ a >> 15) * (1 | a); t = (t + (t ^ t >> 7) * (61 | t)) ^ t; return (f32)((t ^ t >> 14) / 4294967296.0); } int n(int k) { return std::min(k - 1, (int)((*this)() * k)); } };
inline f32 hash2(i32 x, i32 y) { u32 h = (u32)x * 374761393u + (u32)y * 668265263u; h = (h ^ h >> 13) * 1274126177u; return (f32)((h ^ h >> 16) / 4294967296.0); }
f32 noise2(f32 x, f32 y); f32 fbm2(f32 x, f32 y, int o);
// Noise that joins up with itself after PLANET metres, so the world has no edge
constexpr f32 PLANET = 8160; inline i32 pmod(i32 a, i32 n) { i32 r = a % n; return r < 0 ? r + n : r; }
f32 pn(f64 x, f64 z, i32 n, i32 s = 0); V3 pnd(f64 x, f64 z, i32 n, i32 s); f32 pfbm(f64 x, f64 z, i32 n, int o, i32 s);
extern u32 gSeed; inline f32 rnd() { static Rng r(12345); return r(); }
