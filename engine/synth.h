// All sound is made live: slow warm chords, a wandering harp, a soft choir, voices, wind and sand. No audio files.
#pragma once
#include "base.h"
#include <mutex>
struct Synth {
  enum Kind : u8 { TONE, TRI, HARP, CHOIR, HISS, SAY };
  struct Voice { Kind k; f32 f, amp, dur; f32 delay = 0; f32 wet = 1; bool music = false; f32 a = 0, b = 0, q = 1; i32 v = 0; f32 t = 0; f64 ph[4] = {0, .3, .6, 0}; f32 z[8] = {}; f32 pan = 0; };
  f32 rate = 48000; std::mutex mu; vec<Voice> inbox, live; // settings written by the game, read by the sound thread
  f32 vol = .8f, night = 0, storm = 0, speed = 0, danger = 0, boss = 0; bool music = true, hover = false, muted = false; i32 place = 0; // 0 surface 1 home 2 cave 3 deep
  Synth(); void render(f32* L, f32* R, i32 n); void add(Voice v) { std::lock_guard<std::mutex> l(mu); if (inbox.size() < 256) inbox.push_back(v); }
  static f32 hz(f32 semi) { return 146.83f * std::pow(2.f, semi / 12); } static f32 note(i32 i, i32 oct = 0) { static const i32 p[5] = {0, 2, 4, 7, 9}; return hz((f32)(p[pmod(i, 5)] + 12 * (oct + 1 + (i32)std::floor(i / 5.f)))); }
  void tone(f32 f, f32 t, f32 g, f32 at = 0, f32 wet = 1, bool tri = false, bool mus = false) { add({tri ? TRI : TONE, f, g, t, at, wet, mus}); } void harp(f32 f, f32 g = .1f, f32 at = 0, bool mus = false) { add({HARP, f, g, 2.8f, at, 1, mus}); } void choir(f32 f, f32 t, f32 g, f32 at = 0, bool mus = false) { add({CHOIR, f, g, t, at, 1, mus}); } void hiss(f32 t, f32 g, f32 f, f32 q = 1, f32 wet = 0) { Voice v{HISS, f, g, t, 0, wet}; v.q = q; add(v); }
  void say(i32 syl, f32 pitch, f32 at = 0); void step(bool hard); void thud(f32 g); void tick(); void jump(); void hum(); void chime(i32 n); void bell(i32 i); void bad(); void big(); void crunch(f32 k); void knock(f32 k); void update(f32 t, f32 dt);
private: f32 nextC = 0, nextH = 0, nextB = 0; i32 beat = 0; i32 bar = 0, left = 0; const i32* ch = nullptr; u32 nz = 1; f32 nb = 0; f32 wg = 0, wf = 400, wz[2] = {}, rg = 0, rf = 700, rz[2] = {}, hg = 0; f64 hp[3] = {}; f32 mg = 1, vg = .8f; vec<f32> dl[8]; i32 dp[8] = {}; f32 lpz[8] = {}; f32 lim = 1; f32 noise() { nz = nz * 1664525u + 1013904223u; return (f32)(i32)nz / 2147483648.f; } bool run(Voice& v, f32* L, f32* R, f32* SL, f32* SR, i32 n);
};
extern const char* SYL[20];
