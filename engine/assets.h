#pragma once
#include "gfx.h"
struct Mesh { str name; Buf vb = 0, ib = 0; u32 count = 0; V3 c; f32 r = 0; };
struct PInst { i32 mesh; i32 flags; i32 tex; M4 m; V3 tint; f32 id; };
struct Col { f32 x, z, r, top, lip; i32 flags; f32 k = 0; i32 ref = -1; void* chunk = nullptr; bool off = false; }; enum { C_SOFT = 1, C_CRATE = 2, C_DOOR = 4, C_CAP = 8, C_ROLL = 16 };
struct Light { V3 p; f32 r; V3 c; i32 k; }; // k: 0 outdoors 1 indoors 2 both, +4 follows daylight
enum MarkKind { K_MURAL = 1, K_GRAN, K_SHELF, K_BED, K_PLANTS, K_SPRING, K_BELL, K_LAMP, K_HEART, K_BELLDOOR, K_CAP, K_SOCK, K_FOLK, K_KEEP, K_MOUTH, K_GATE, K_WAY, K_SPAWN, K_POND, K_WAKE, K_CANDLE, K_SHELFSPOT, K_WISP, K_STOVE, K_HOMEDOOR, K_CHEST, K_BRAZIER, K_FOE, K_STOP, K_TOP, K_VERSE };
struct Mark { i32 k, i; V3 p; f32 r; V3 e; f32 a; }; struct CrateDef { V3 p; f32 yaw; i32 diary, f, n; }; struct CutDef { V3 a, b; f32 r, h; };
struct DenShape { struct N { f32 x, z, r, y, h; }; struct L { i32 a, b; f32 r, h; }; struct P { f32 x, z, r, d, s; }; vec<N> nodes; vec<L> links; vec<P> pits; f32 rough = 0, skin = 0, camD = 5; bool on = false; f32 floor(f32 x, f32 z) const; f32 wall(f32 x, f32 y, f32 z) const; };
struct Box { f32 x, z, y0, y1, hx, hz, a, slope, ox, oz; f32 c = 1, s = 0; f32 r = 0; }; // something with flat sides you can stand on
struct Roof { f32 x, z, a, y; i32 nx, nz; f32 x0, z0, st; vec<f32> h; f32 c = 1, s = 0; }; // the top of a hill of rock that has a tunnel under it
struct Prefab { str name; vec<PInst> inst; vec<Col> col; vec<Light> lights; vec<Mark> marks; vec<CrateDef> crates; vec<CutDef> cuts; vec<Box> boxes; vec<Roof> roofs; DenShape den; const Mark* mark(i32 k, i32 i = -1) const { for (auto& m : marks) if (m.k == k && (i < 0 || m.i == i)) return &m; return nullptr; } };
struct Glyph { f32 u, v, adv; };
struct Assets { vec<Mesh> meshes; std::unordered_map<str, i32> meshId, prefabId; vec<Prefab> prefabs; vec<TexId> art; TexId font = 0; std::unordered_map<i32, Glyph> glyphs; bool load(Gfx& g, const u8* p, size_t n); i32 mesh(const str& s) const { auto i = meshId.find(s); return i == meshId.end() ? -1 : i->second; } const Prefab* prefab(const str& s) const { auto i = prefabId.find(s); return i == prefabId.end() ? nullptr : &prefabs[i->second]; } };
