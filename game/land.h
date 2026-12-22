// The shape of the planet as pure maths: how high, what colour, how wet, and what stands where.
#pragma once
#include "../engine/assets.h"
#include <unordered_set>
constexpr f32 WORLD = 440, SEC = 408, CORE = 612, CC = 1.2f, CS = 48; constexpr i32 NS = 20, CN = 40, MW = CN + 3, NC = 170, ROFF = 60;
struct Bio { const char* n; V3 a, b; f32 mesa, dune, flat, mtn, rock, hood, tree, grass, fern, flower, spiral, cry, spire; }; constexpr i32 NB = 9; extern const Bio BIO[NB];
struct Region { const char *n, *s; f32 x, z, r; V3 a, b; const char *who, *what; f32 y = 0, wx, wz, wy = 0; };
struct Door { f32 x, z, a, dx, dz, y; };
enum PK : u8 { P_CAVE, P_TOWN, P_RUIN, P_POND, P_WAY, P_BONES, P_ARCH, P_WRECK };
struct PlaceDef { PK k; f32 x, z, a, y, dx, dz; u32 seed; i32 size, sec, n; };
struct PlaceAt { const PlaceDef* p; f32 x, z; };
enum Flora : u8 { F_B0, F_B1, F_S0, F_S1, F_S2, F_G0, F_H0, F_H1, F_REED, F_PLANT, F_CRY, F_SP0, F_SP1, F_GRASS, F_GOLD, F_FERN, F_TREE, F_TREE2, F_SPIRAL, F_FL0, F_FL1, F_PINE, F_PINE2, F_ICE, F_FROST, F_SHROOM, F_SHROOM2, F_CACT, F_BUSH, F_LILY, F_FAN, F_AGAVE, F_PALM, F_COUNT }; extern const char* FLORA[F_COUNT];
struct ChunkData { i32 cx, cz; vec<Vtx> v, wv; vec<Inst> fl[F_COUNT]; vec<Col> col; f32 lo, hi; };
constexpr f32 MOUTHW[4] = {1.7f, 2.0f, 2.4f, 2.6f}, MOUTHH[4] = {2.9f, 3.4f, 4.1f, 5.0f}; constexpr f32 TEMPLE[2] = {4, -54}; inline i32 ruinKind(u32 seed) { return (i32)(seed % 5); } constexpr f32 RUINR[5] = {15, 11, 36, 19, 18};
struct Near { f32 d, k; };
// Places with a purpose, set down by hand far apart from each other. kind: what it is
enum SiteKind { SK_TEMPLE, SK_VILLAGE, SK_SHRINE, SK_BIG, SK_ISLE }; struct Site { str id, pf, n, s; i32 kind, i; f32 x, z, a, r, y = 0, up = 0; }; constexpr i32 NSTOP = 6; extern const char* STOPN[NSTOP];
struct Land {
  vec<std::array<f32, 2>> river; vec<f32> bed; Region reg[6]; Door mouths[3], gate; f32 hy = -1e9f; bool hyOn = false; f32 ty = 0; f32 hangar[2] = {-322, -58}; bool wet = false; vec<Site> sites; vec<V3> rail; vec<f32> railS; f32 railLen = 0, stopS[NSTOP] = {}; V3 sea; f32 seaR = 80; bool seaOn = false;
  Land(); static f32 home(f32 v) { return v - PLANET * std::round(v / PLANET); } f32 land(f32 x, f32 z); f32 floor(f32 x, f32 z); V3 normal(f32 x, f32 z); V3 paint(f32 x, f32 z, f32 ny); Near near(f32 x, f32 z); f32 wild(f32 x, f32 z); f32 hw(f32 k) const { return 4.2f + 1.1f * std::sin(k * .21f) + .6f * std::sin(k * .53f); }
  f32 low(f32 x, f32 z) { return 7 * pn(x, z, 42, 3); } f32 level(f32 x, f32 z) { return low(x, z) - 1.5f; } static f32 coreK(f32 x, f32 z) { return smooth(CORE - 40, 480, std::max(std::fabs(home(x)), std::fabs(home(z)))); } f32 riverWater(f32 x, f32 z); f32 snowK(f32 x, f32 z) const; f32 windK(f32 x, f32 z) const; const Site* siteAt(f32 x, f32 z, f32 more = 0) const; const Site* site(const str& id) const; V3 railAt(f32 s, V3* dir = nullptr) const; f32 railNear(f32 x, f32 z, f32* y = nullptr) const; static f32 far2(f32 ax, f32 az, f32 bx, f32 bz) { return hyp(home(ax - bx), home(az - bz)); }
  void country(f32 x, f32 z, f32* w); i32 countryAt(f32 x, f32 z); const vec<PlaceDef>& sector(i32 ix, i32 iz); void placesAt(f32 x, f32 z, f32 r, vec<PlaceAt>& out); void at0(i32 k, f32 off, f32& x, f32& z, f32& a); void build(i32 cx, i32 cz, ChunkData& o); void sheet(i32 cx, i32 cz, const std::unordered_set<i32>& have, vec<Vtx>& v, vec<u32>& ix);
private:
  std::unordered_map<i32, vec<i32>> rbin; bool railOn = false; f32 sited(f32 h, f32 x, f32 z); void plan();
  std::unordered_map<i32, vec<i32>> bins; std::unordered_map<i32, vec<f32>> hc; std::unordered_map<i32, vec<PlaceDef>> secs; std::unordered_map<i32, vec<f32>> fq; f32 base(f32 x, f32 z); f32 valley(f32 x, f32 z); f32 raw(f32 x, f32 z); f32 built(f32 h, f32 x, f32 z); f32 cliff(f32 h, f32 mx, f32 mz, f32 dx, f32 dz, f32 y, f32 x, f32 z, f32 k, f32 w = 2); const vec<f32>& heights(i32 cx, i32 cz); const vec<f32>* lastH = nullptr; i32 lastK = -1; f32 bedAt(f32 k) const { i32 i = (i32)k; return lerp(bed[i], bed[std::min((i32)bed.size() - 1, i + 1)], k - i); }
};
inline i32 ckey(i32 cx, i32 cz) { return (cx + 20000) * 40000 + (cz + 20000); }
