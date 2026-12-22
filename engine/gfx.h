// The drawing interface. A frame is described once; each platform has one file that knows how to draw it
// (gfx_metal.mm for iPhone, iPad and Mac; gfx_gl.cpp for Android, PC and tests).
#pragma once
#include "base.h"
struct Vtx { f32 x, y, z; int8_t n[4]; u8 c[4]; u8 m[4]; }; // colour is stored halved; m: material, part id, extra
struct Inst { f32 r0[4], r1[4], r2[4]; u8 tint[4]; f32 id; f32 pad[2]; };
static_assert(sizeof(Vtx) == 24 && sizeof(Inst) == 64);
inline Inst makeInst(const M4& m, V3 t, f32 id) { auto q = [](f32 v) { return (u8)clampf(v * 127.5f + .5f, 0, 255); }; const f32* a = m.m; return {{a[0], a[4], a[8], a[12]}, {a[1], a[5], a[9], a[13]}, {a[2], a[6], a[10], a[14]}, {q(t.x), q(t.y), q(t.z), 0}, id - std::floor(id), {0, 0}}; }
enum { D_INSIDE = 1, D_WATER = 2, D_NOSHADOW = 4, D_CUT = 8, D_DYN = 32, D_SHADOWONLY = 64, D_AIR = 128 };
using Buf = i32; using TexId = i32; // handles, 0 = none

// Everything the shaders read for a whole frame. Only 4-float rows, so the layout is identical in Metal, OpenGL and C++
struct FrameU {
  M4 vp, view, svp, ivp; V4 eye, sun, sunC, sunD, shade, fog, ink, top, mid, shadeI, fogI, pulse, bend, res, misc, iris, flags, wind, who; V4 lp[10], lc[10]; V4 cutA[8], cutB[8], tunA[3], tunB[3]; };
struct Draw { Buf vb, ib; u32 indexCount, indexStart; Buf inst; u32 first, count, shadowCount; u32 flags; TexId tex; };
struct UIVtx { f32 x, y, u, v; f32 p[4]; u8 c[4]; u8 k[4]; }; static_assert(sizeof(UIVtx) == 40); // k0: 0 shape 1 letters 2 picture
struct UIRun { u32 first, count; TexId tex; };
struct Frame { FrameU u; vec<Draw> draws; vec<Inst> dyn; vec<UIVtx> ui; vec<UIRun> runs; i32 w = 0, h = 0, outW = 0, outH = 0; bool shadows = true, sky = true; };

struct Gfx {
  virtual ~Gfx() = default;
  virtual Buf buffer(const void* data, size_t bytes, bool index) = 0; virtual void update(Buf b, const void* data, size_t bytes) = 0; virtual void freeBuffer(Buf b) = 0;
  virtual TexId texture(i32 w, i32 h, i32 channels, const void* px, bool mips) = 0; virtual void freeTexture(TexId t) = 0;
  virtual void render(const Frame& f) = 0; // inst handle 0 means "from f.dyn"
};
