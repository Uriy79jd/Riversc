// made by tools/shaders.py from rivers.shader
#include <metal_stdlib>
using namespace metal;
typedef float2 vec2;typedef float3 vec3;typedef float4 vec4;typedef int2 ivec2;typedef uint2 uvec2;
#define floatBitsToUint(x) as_type<uint2>(x)
typedef float4x4 mat4;
struct FrameU{float4x4 vp,view,svp,ivp;float4 eye, sun, sunC, sunD, shade, fog, ink, top, mid, shadeI, fogI, pulse, bend, res, misc, iris, flags, wind, who;float4 lp[10];float4 lc[10];float4 cutA[8];float4 cutB[8];float4 tunA[3];float4 tunB[3];};
struct Vtx{packed_float3 p;packed_char4 n;packed_uchar4 c;packed_uchar4 m;};struct Inst{float4 r0,r1,r2;packed_uchar4 t;float id;float2 pad;};struct UIVtx{packed_float2 p;packed_float2 u;packed_float4 pr;packed_uchar4 c;packed_uchar4 k;};
constexpr sampler SMP(filter::linear,mip_filter::linear,address::clamp_to_edge);constexpr sampler SMN(filter::nearest,address::clamp_to_edge);
static inline float3x3 mat3of(float4x4 m){return float3x3(m[0].xyz,m[1].xyz,m[2].xyz);}
#define TEX(t,p) t.sample(SMP,p)
#define ZTEX(t,p) t.sample(SMN,p)
#define FETCH(t,p,l) t.read(uint2(p))
#define ZFETCH(t,p,l) t.read(uint2(p))
#define DISCARD discard_fragment()
#define MAT3(m) mat3of(m)
#define OUT(T) thread T&
#define INOUT(T) thread T&
#define ATAN2(a,b) atan2(a,b)
#define ANYLT(a,b) any((a)<(b))
#define uVP F.vp
#define uV F.view
#define uSVP F.svp
#define uIVP F.ivp
#define uEye F.eye.xyz
#define uTime F.eye.w
#define uSun F.sun.xyz
#define uNight F.sun.w
#define uSunC F.sunC.xyz
#define uWind F.sunC.w
#define uShade F.shade.xyz
#define uFog F.fog.xyz
#define uFogK F.fog.w
#define uInk F.ink.xyz
#define uHatch F.ink.w
#define uTop F.top.xyz
#define uFogB F.top.w
#define uMid F.mid.xyz
#define uShadeI F.shadeI.xyz
#define uFogI F.fogI.xyz
#define uFogKI F.fogI.w
#define uPulse F.pulse
#define uBend F.bend.xyz
#define uInD F.bend.w
#define uR F.res.xy
#define uPx F.res.z
#define uBoil F.res.w
#define uNear F.misc.x
#define uFar F.misc.y
#define uFade F.misc.z
#define uBloom F.misc.w
#define uNL int(F.flags.x)
#define uCN int(F.flags.y)
#define uSunOn F.flags.z
#define uWindV F.wind
#define uHome F.wind.w
#define uWho F.who
#define uIn DU.x
struct V_main{float4 POS [[position]];float3 vP;float3 vN;float3 vL;float4 vC;float vM;float vId [[flat]];};
struct V_shadow{float4 POS [[position]];float3 vP;};
struct V_water{float4 POS [[position]];float3 vP;float3 vC;};
struct V_air{float4 POS [[position]];float3 vP;float3 vN;float3 vL;float4 vC;float vM;float2 vA;};
struct V_ui{float4 POS [[position]];float2 u;float4 vC;float4 vPr;float4 vK;};
struct V_quad{float4 POS [[position]];float2 u;};
struct SV_main{constant FrameU& F;float3 aP,aN;float4 aC,aM;float4 iR0,iR1,iR2;float3 iT;float iId;float4 POS;float3 vP;float3 vN;float3 vL;float4 vC;float vM;float vId;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}
void vmain(){vec3 sP=aP;if(iId>3.5){float k=length(vec3(iR0.x,iR1.x,iR2.x)),D=9.+k*92.;sP*=smoothstep(D,D*.72,distance(vec2(iR0.w,iR2.w),uEye.xz));}vec4 w=vec4(dot(iR0,vec4(sP,1.)),dot(iR1,vec4(sP,1.)),dot(iR2,vec4(sP,1.)),1.);float gu=0.;if(aM.x>10.5&&aM.x<15.5){ // everything the wind can move: grass, trees and cloth share the same gusts, so you can watch one cross a field
  vec2 W=uWindV.xy;float st=uWindV.z,ph=w.x*1.7+w.z*1.3;gu=smoothstep(.42,.80,vn(w.xz*.045-W*uTime*.62)*.75+vn(w.xz*.15-W*uTime*1.1)*.25)*(.45+st);
  if(aM.x<11.5){float k=aP.y*aP.y,fl=sin(uTime*4.1+ph)+.5*sin(uTime*7.3+ph*2.1);w.xz+=W*k*(.10+st*.18+gu*.75)+vec2(-W.y,W.x)*k*fl*(.035+.10*gu);w.y-=k*gu*.20;vec2 d=w.xz-uWho.xz;float q=length(d),pu=smoothstep(uWho.w,.05,q)*step(abs(w.y-uWho.y),1.5);w.xz+=d/max(q,.05)*pu*aP.y*.60;w.y-=pu*aP.y*.42;}
  else if(aM.x<13.5){float k=aP.y*aP.y*.0085;w.xz+=W*k*(.4+st*.6+gu*2.2+.55*sin(uTime*1.15+w.x*.2+w.z*.3))+vec2(-W.y,W.x)*k*.5*sin(uTime*1.9+ph*.2);w.y+=.035*aP.y*.25*sin(uTime*2.3+aP.x*2.+aP.z*2.6)*(.3+gu);}
  else{float e=aM.z/255.;vec3 n=normalize(vec3(iR0.x,iR1.x,iR2.x)*aN.x+vec3(iR0.y,iR1.y,iR2.y)*aN.y+vec3(iR0.z,iR1.z,iR2.z)*aN.z);w.xyz+=n*sin(uTime*(3.6+2.*st)-e*6.5+ph*.5)*e*(.05+.16*(st*.6+gu));w.xz+=W*e*e*(.10+.30*st+.45*gu);w.y+=e*e*.05*sin(uTime*2.7+ph);}}
 vP=w.xyz;vL=aP;vec3 c0=vec3(iR0.x,iR1.x,iR2.x),c1=vec3(iR0.y,iR1.y,iR2.y),c2=vec3(iR0.z,iR1.z,iR2.z);vN=cross(c1,c2)*aN.x+cross(c2,c0)*aN.y+cross(c0,c1)*aN.z;
 vC=vec4(aC.rgb*2.*iT*2.,aC.a);if(aM.x>10.5&&aM.x<11.5)vC.rgb*=1.+gu*aP.y*.45;vM=aM.x>12.5&&aM.x<15.5?5.:aM.x+aM.z*.0035;vId=iId>7.5?.9059:fract(aM.y/255.+iId);vec2 q=w.xz-uBend.xy;w.y-=dot(q,q)*uBend.z;POS=uVP*w;}
};
vertex V_main vs_main(uint i [[vertex_id]],uint k [[instance_id]],constant FrameU& F [[buffer(0)]],const device Vtx* vb [[buffer(2)]],const device Inst* ib [[buffer(3)]]){Vtx v=vb[i];Inst q=ib[k];SV_main s{F,float3(v.p),max(float3(char3(v.n[0],v.n[1],v.n[2]))/127.,-1.),float4(uchar4(v.c))/255.,float4(uchar4(v.m)),q.r0,q.r1,q.r2,float3(uchar3(q.t[0],q.t[1],q.t[2]))/255.,q.id,float4(0)};s.vmain();V_main o;o.POS=s.POS;o.POS.y=-o.POS.y;o.POS.z=(o.POS.z+o.POS.w)*.5;o.vP=s.vP;o.vN=s.vN;o.vL=s.vL;o.vC=s.vC;o.vM=s.vM;o.vId=s.vId;return o;}
struct SV_shadow{constant FrameU& F;float3 aP,aN;float4 aC,aM;float4 iR0,iR1,iR2;float3 iT;float iId;float4 POS;float3 vP;
void vmain(){vec4 w=vec4(dot(iR0,vec4(aP,1.)),dot(iR1,vec4(aP,1.)),dot(iR2,vec4(aP,1.)),1.);vP=w.xyz;if(uHome>.5&&aM.x>8.5&&aM.x<9.5)w.xyz+=uSun.xyz*(dot(aN,uSun.xyz)>0.?-1.6:.36);/* the walls of the house: thick toward the sun, and never in their own way */POS=uSVP*w;}
};
vertex V_shadow vs_shadow(uint i [[vertex_id]],uint k [[instance_id]],constant FrameU& F [[buffer(0)]],const device Vtx* vb [[buffer(2)]],const device Inst* ib [[buffer(3)]]){Vtx v=vb[i];Inst q=ib[k];SV_shadow s{F,float3(v.p),max(float3(char3(v.n[0],v.n[1],v.n[2]))/127.,-1.),float4(uchar4(v.c))/255.,float4(uchar4(v.m)),q.r0,q.r1,q.r2,float3(uchar3(q.t[0],q.t[1],q.t[2]))/255.,q.id,float4(0)};s.vmain();V_shadow o;o.POS=s.POS;o.POS.y=-o.POS.y;o.POS.z=(o.POS.z+o.POS.w)*.5;o.vP=s.vP;return o;}
struct SV_water{constant FrameU& F;float3 aP,aN;float4 aC,aM;float4 iR0,iR1,iR2;float3 iT;float iId;float4 POS;float3 vP;float3 vC;
void vmain(){vec4 w=vec4(dot(iR0,vec4(aP,1.)),dot(iR1,vec4(aP,1.)),dot(iR2,vec4(aP,1.)),1.);w.y+=.035*sin(w.x*.9+uTime*1.5)+.03*sin(w.z*1.15-uTime*1.2);vP=w.xyz;vC=aC.rgb*2.*iT*2.;vec2 q=w.xz-uBend.xy;w.y-=dot(q,q)*uBend.z;POS=uVP*w;}
};
vertex V_water vs_water(uint i [[vertex_id]],uint k [[instance_id]],constant FrameU& F [[buffer(0)]],const device Vtx* vb [[buffer(2)]],const device Inst* ib [[buffer(3)]]){Vtx v=vb[i];Inst q=ib[k];SV_water s{F,float3(v.p),max(float3(char3(v.n[0],v.n[1],v.n[2]))/127.,-1.),float4(uchar4(v.c))/255.,float4(uchar4(v.m)),q.r0,q.r1,q.r2,float3(uchar3(q.t[0],q.t[1],q.t[2]))/255.,q.id,float4(0)};s.vmain();V_water o;o.POS=s.POS;o.POS.y=-o.POS.y;o.POS.z=(o.POS.z+o.POS.w)*.5;o.vP=s.vP;o.vC=s.vC;return o;}
struct SV_air{constant FrameU& F;float3 aP,aN;float4 aC,aM;float4 iR0,iR1,iR2;float3 iT;float iId;float4 POS;float3 vP;float3 vN;float3 vL;float4 vC;float vM;float2 vA;
void vmain(){vec3 p=aP,n=aN;if(aM.x>20.5&&aM.x<21.5){ // a dust devil: leans, wobbles and spins
  float h=aP.y,a=-uTime*5.5+h*2.4+iId*40.;float c=cos(a),d=sin(a);float r=1.+.12*sin(uTime*3.1+h*9.+iId*20.);p.xz=vec2(c*p.x-d*p.z,d*p.x+c*p.z)*r;n.xz=vec2(c*n.x-d*n.z,d*n.x+c*n.z);p.x+=(sin(uTime*1.3+h*3.4)*.28+sin(uTime*2.1+h*6.)*.10)*h*1.6;p.z+=cos(uTime*1.1+h*3.)*.30*h*1.6;}
 vec4 w=vec4(dot(iR0,vec4(p,1.)),dot(iR1,vec4(p,1.)),dot(iR2,vec4(p,1.)),1.);vec3 c0=vec3(iR0.x,iR1.x,iR2.x),c1=vec3(iR0.y,iR1.y,iR2.y),c2=vec3(iR0.z,iR1.z,iR2.z);vN=cross(c1,c2)*n.x+cross(c2,c0)*n.y+cross(c0,c1)*n.z;
 vP=w.xyz;vL=aP;vC=vec4(aC.rgb*2.*iT*2.,aC.a);vM=aM.x+.25;vA=vec2(aM.z/255.,iId);vec2 q=w.xz-uBend.xy;w.y-=dot(q,q)*uBend.z;POS=uVP*w;}
};
vertex V_air vs_air(uint i [[vertex_id]],uint k [[instance_id]],constant FrameU& F [[buffer(0)]],const device Vtx* vb [[buffer(2)]],const device Inst* ib [[buffer(3)]]){Vtx v=vb[i];Inst q=ib[k];SV_air s{F,float3(v.p),max(float3(char3(v.n[0],v.n[1],v.n[2]))/127.,-1.),float4(uchar4(v.c))/255.,float4(uchar4(v.m)),q.r0,q.r1,q.r2,float3(uchar3(q.t[0],q.t[1],q.t[2]))/255.,q.id,float4(0)};s.vmain();V_air o;o.POS=s.POS;o.POS.y=-o.POS.y;o.POS.z=(o.POS.z+o.POS.w)*.5;o.vP=s.vP;o.vN=s.vN;o.vL=s.vL;o.vC=s.vC;o.vM=s.vM;o.vA=s.vA;return o;}
vertex V_quad vs_quad(uint i [[vertex_id]]){V_quad o;o.u=float2(float(i&1),float(i>>1))*2.;float2 p=o.u*2.-1.;o.POS=float4(p.x,-p.y,.99999,1.);return o;}
vertex V_quad vs_quad_screen(uint i [[vertex_id]]){V_quad o;o.u=float2(float(i&1),float(i>>1))*2.;float2 p=o.u*2.-1.;o.POS=float4(p.x,p.y,.99999,1.);return o;}
vertex V_ui vs_ui(uint i [[vertex_id]],constant float4& DU [[buffer(1)]],const device UIVtx* vb [[buffer(2)]]){UIVtx v=vb[i];V_ui o;o.u=v.u;o.vC=float4(uchar4(v.c))/255.;o.vPr=v.pr;o.vK=float4(uchar4(v.k));o.POS=float4(v.p[0]/DU.x*2.-1.,1.-v.p[1]/DU.y*2.,0.,1.);return o;}
struct SF_main{constant FrameU& F;float4 DU;texture2d<float> uTex;depth2d<float> uSh;float4 FRAGPOS;float3 vP;float3 vN;float3 vL;float4 vC;float vM;float vId;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

float shadow(vec3 p){vec4 s=uSVP*vec4(p,1.);vec3 c=s.xyz*.5+.5;if(ANYLT(c,vec3(.01))||ANYLT(vec3(.99),c))return uIn>.5||(uIn<0.&&uInD>.5)?0.:1.;
 // compared by hand: hardware comparison is missing on some phones and simulators
 float z=c.z-.0012,r=0.;vec2 t=c.xy*vec2(2048.)-.5,f=fract(t);ivec2 o=ivec2(floor(t));
 for(int j=0;j<3;j++)for(int i=0;i<3;i++){float w=(i==0?1.-f.x:i==1?1.:f.x)*(j==0?1.-f.y:j==1?1.:f.y);r+=w*step(z,ZFETCH(uSh,o+ivec2(i,j),0));}
 return r*.25;}
void main_(){
 
#ifdef CUT
 if(cutAway(vP))DISCARD;
#endif
 float inn=uIn<0.?uInD:uIn;vec3 shade=mix(uShade,uShadeI,inn),fogc=mix(uFog,uFogI,inn);float fogk=mix(uFogK,uFogKI,inn);
 vec3 N=normalize(vN),b=vC.rgb;float g=vC.a;int m=int(floor(vM+.001));float dist=length(vP-uEye);float soft=0.,line=0.;
 vec3 V=normalize(uEye-vP);
 if(m==8){oC=vec4(b,1.);oN=vec4(.5,.5,vId,g);return;}
 if(m==6){vec4 t=TEX(uTex,vec2(vL.x,1.-vL.y));b=t.rgb;}
 if(m==1){ // sand, dust, ripples, and the glassy crust of old rivers
  float r=clamp(fract(vM+.001)/.9,0.,1.);
  float n=vn(vP.xz*.09)+.5*vn(vP.xz*.31);b*=.95+.07*smoothstep(.55,.6,n);
  float d=vn(vP.xz*.05+3.);float x=vP.z*.9+vP.x*.35+2.6*vn(vP.xz*.16);
  float fade=smoothstep(46.,12.,dist)*smoothstep(.35,.6,d)*(1.-smoothstep(.1,.4,r))*smoothstep(.75,.93,N.y);
  float w=abs(fract(x)-.5);line=max(line,smoothstep(.035+fwidth(x),.02,w)*fade*.55*smoothstep(.25,.6,vn(vP.xz*vec2(.5,1.7))));
  b=mix(b,b*1.09,smoothstep(.12,.0,abs(fract(x)-.62))*fade);
  if(r>.02){ // the dry bed: clay split into plates, darker toward the middle, a line of old salt at the edge
   float s=vn(vP.xz*.23+11.)+.35*vn(vP.xz*.9);float show=smoothstep(.52,.72,r*1.45-s*.55+.05);
   vec2 cp=vP.xz*.62+vn(vP.xz*1.3)*.55;vec2 ci=floor(cp),cf=fract(cp);float e1=9.,e2=9.;vec2 id=vec2(0.);for(int i=-1;i<2;i++)for(int j=-1;j<2;j++){vec2 o=vec2(i,j);vec2 q=o+vec2(h21(ci+o),h21(ci+o+5.))-cf;float dd=dot(q,q);if(dd<e1){e2=e1;e1=dd;id=ci+o;}else if(dd<e2)e2=dd;}
   float near=smoothstep(46.,14.,dist),ed=sqrt(e2)-sqrt(e1);float cr=smoothstep(.10,.03,ed)*near;
   vec3 cl=mix(b*vec3(.80,.74,.76),b*vec3(.66,.58,.62),smoothstep(.55,1.1,r*1.3-s*.2));cl*=mix(1.,.93+.13*h21(id+3.),near);cl=mix(cl,cl*1.12,smoothstep(.10,.20,ed)*smoothstep(.34,.22,ed)*near*.6);
   float flow=vP.x*.7-vP.z*.5+1.8*vn(vP.xz*.4);cl=mix(cl,cl*1.07,smoothstep(.10,.02,abs(fract(flow*.5)-.5))*.5);
   b=mix(b,cl,show);line=mix(line,cr*.62,show);
   float rim=smoothstep(.30,.0,abs(r*1.45-s*.55+.05-.50)/.16);b=mix(b,vec3(.97,.88,.78)*mix(1.,.9,vn(vP.xz*2.)),rim*.38);}
 }
 bool cliff=m==1&&N.y<.80;
 if(m==2||m==3||cliff){ // stone: layers, cracks, and dust settled on every ledge
  float y=vP.y*(m==2?1.7:1.15)+.7*vn(vP.xz*.35)+.35*vn(vP.xy*.9);float id=floor(y);float k=h21(vec2(id,3.));
  float cw0=cliff?smoothstep(.80,.68,N.y):1.;b*=mix(1.,mix(.88,1.10,k),cw0);float wall=1.-smoothstep(.45,.8,abs(N.y));
  float w=abs(fract(y)-.5);line=max(line,smoothstep(.47-fwidth(y),.49,w)*wall*.7*step(.35,vn(vP.xz*1.1+id)));
  float cx=(abs(N.x)>abs(N.z)?vP.z:vP.x)*.8+.6*vn(vP.yy*vec2(1.3,.7)+id);float cw=abs(fract(cx)-.5);line=max(line,smoothstep(.485,.497,cw)*wall*.7*step(.62,h21(vec2(floor(cx+.5),id))));
  if(m!=3){float du=smoothstep(.60,.80,N.y+.16*(vn(vP.xz*.55)-.5)*smoothstep(70.,20.,dist));if(!cliff)b=mix(b,mix(vec3(.93,.64,.46),b*1.3,.35),du*.75);}
  line*=smoothstep(60.,18.,dist)*(cliff?smoothstep(.80,.70,N.y):1.);
 }
 if(m==9){ // the home's plaster: tiled floor, teal skirting, cream dome with ribs
  if(N.y>.75&&vL.y<.6){vec2 q=vL.xz*1.15;float r=length(q),ring=floor(r);float a=ATAN2(q.y,q.x)/6.2832*max(1.,ring*6.);float k=h21(vec2(floor(a),ring));b=mix(vec3(.86,.56,.40),vec3(.93,.67,.48),floor(k*3.)/2.);
   float w=fwidth(r)*1.2+.015;line=smoothstep(w+.02,w,min(fract(r),1.-fract(r)))*.55;float aw=fwidth(q.x)*1.2+.02;float da=min(fract(a),1.-fract(a))/max(1.,ring*6.)*6.2832*r;line=max(line,smoothstep(aw+.02,aw,da)*.5);}
  else{float y=vL.y+.03*vn(vL.xz*3.);b=vec3(1.,.93,.82)*(.97+.05*vn(vec2(ATAN2(vL.z,vL.x)*3.,vL.y*1.3)));if(y<.95)b=vec3(.33,.62,.60);if(y<1.12&&y>.95)b=vec3(.98,.76,.45);if(y<.14)b=vec3(.42,.27,.33);
   if(y>2.45&&y<2.6)b=vec3(.90,.50,.38);if(y>2.72&&y<2.78)b=vec3(.90,.50,.38);
   float a=ATAN2(vL.z,vL.x)*7.64;
   if(y<.95&&y>.2){line=max(line,smoothstep(.03,.01,abs(fract(a*2.)-.5))*.5);}}
  soft=.35;}
 if(m==10){vec2 q=fract(vL.xz*6.)-.5;float l=smoothstep(.40,.44,max(abs(q.x),abs(q.y)));b=mix(b,vec3(.65,.88,.90),l);}
 if(m==4){ // water: flat colour with drawn ripples
  float t=uTime*.45;float a=vn(vP.xz*.5+vec2(t,-t*.6)),c=vn(vP.xz*.5-vec2(t*.7,t)+20.);float q=a+c;
  b=mix(b,b*1.28,smoothstep(1.02,1.06,q));float w=abs(q-1.12);float ri=smoothstep(.035,.01,w)*smoothstep(60.,10.,dist);b=mix(b,vec3(.95,1.,.96),ri*.9);
  float fr=pow(1.-max(dot(V,vec3(0,1,0)),0.),3.);b=mix(b,fogc,fr*.35);soft=1.;g=max(g,.10+ri*.25);}
 if(m==7){float s=.5+.5*sin(vP.y*70.-uTime*4.);b*=.8+.35*s;oC=vec4(b*(.9+.25*pow(1.-abs(dot(N,V)),2.)),1.);oN=vec4(normalize(MAT3(uV)*N).xy*.5+.5,vId,max(g,.4));return;}
 if(m==5||m==11)soft=.8;
 float dk=0.;if(inn<.5)for(int i=0;i<3;i++){vec4 A=F.tunA[i],B=F.tunB[i];if(A.w<=0.)continue;vec3 q=vP-A.xyz;float dp=dot(q.xz,B.xz),la=abs(q.x*B.z-q.z*B.x);if(dp>-.6&&dp<10.4&&la<A.w&&q.y<B.y&&q.y>-2.)dk=max(dk,smoothstep(-.6,B.w,dp+.35*(vn(vP.xz*1.3+vP.y)-.5)));}
 // light, in flat steps with a slightly unsteady edge
 float wob=(vn(vP.xz*1.7+vP.y)-.5)*.10;vec3 L=vec3(0.);float lum=0.;
 {float nl=dot(N,uSun);if(m==11)nl=abs(nl)*.6+.35;float sh=shadow(vP+N*.05);float lit=smoothstep(.02,.07,nl+wob)*smoothstep(.35,.65,sh);float hi=smoothstep(.55,.60,nl+wob)*lit;
  vec3 sb=m==5||m==11?shade*1.16+.04:shade;sb=mix(sb,sb*(mix(.82,.93,uHome)+.2*max(N.y,0.)),inn);L=mix(sb,mix(uSunC,uSunC*.40+sb*.92,inn),lit*(.86+.14*hi))*(1.-dk*.97);lum=mix(lit*(.72+.28*hi),.2+lit*.7,inn);}
 for(int i=0;i<uNL;i++){if(abs(F.lc[i].w-inn)>.6&&F.lc[i].w<1.5)continue;vec3 d=F.lp[i].xyz-vP;float r=length(d);float at=1.-r/F.lp[i].w;if(at<=0.)continue;float nl=dot(N,d/r)*.6+.4;float v=clamp(at*nl*1.7+wob*.6,0.,1.);
  float q=v*3.;float f=floor(q)+smoothstep(mix(.42,.12,uHome),mix(.58,.88,uHome),fract(q));v=f/3.;L+=F.lc[i].xyz*v*mix(mix(mix(.5,1.15,uNight),1.15,dk),1.,inn);lum+=v*.9;}
 vec3 c=b*min(L,vec3(1.35));float dark=1.-clamp(lum,0.,1.);
 c=mix(c,uInk*mix(vec3(1.),b,.35),line*(1.-soft*.2)*.85);
 c=mix(c,b,clamp(g*1.4,0.,1.));
 if(m==5||m==11){float rim=pow(1.-max(dot(N,V),0.),3.);c+=b*rim*.18;}
 float fog=(1.-exp(-pow(dist*fogk,1.5)))*(1.-dk);c=mix(c,fogc,fog);
 float pr=abs(distance(vP,uPulse.xyz)-uPulse.w);float ph=smoothstep(.55,.0,pr)*smoothstep(26.,8.,uPulse.w)*step(.01,uPulse.w);c=mix(c,vec3(.55,1.,.88),ph*.85);g=max(g,ph*.8);
 oC=vec4(c,1.);oN=vec4(normalize(MAT3(uV)*N).xy*.5+.5,vId,g*(1.-fog));}};
struct O_main{float4 c [[color(0)]];float4 n [[color(1)]];};
fragment O_main fs_main(V_main in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uTex [[texture(0)]],depth2d<float> uSh [[texture(1)]]){SF_main s{F,DU,uTex,uSh,in.POS,in.vP,in.vN,in.vL,in.vC,in.vM,in.vId,float4(0),float4(0)};s.main_();return {s.oC,s.oN};}
#define CUT
struct SF_main_cut{constant FrameU& F;float4 DU;texture2d<float> uTex;depth2d<float> uSh;float4 FRAGPOS;float3 vP;float3 vN;float3 vL;float4 vC;float vM;float vId;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}
bool cutAway(vec3 p){for(int i=0;i<uCN;i++){vec3 A=F.cutA[i].xyz,ba=F.cutB[i].xyz-A;float t=dot(p-A,ba)/dot(ba,ba);if(t<0.||t>1.)continue;if(length(p-A-ba*t)<F.cutA[i].w)return true;}return false;}
float shadow(vec3 p){vec4 s=uSVP*vec4(p,1.);vec3 c=s.xyz*.5+.5;if(ANYLT(c,vec3(.01))||ANYLT(vec3(.99),c))return uIn>.5||(uIn<0.&&uInD>.5)?0.:1.;
 // compared by hand: hardware comparison is missing on some phones and simulators
 float z=c.z-.0012,r=0.;vec2 t=c.xy*vec2(2048.)-.5,f=fract(t);ivec2 o=ivec2(floor(t));
 for(int j=0;j<3;j++)for(int i=0;i<3;i++){float w=(i==0?1.-f.x:i==1?1.:f.x)*(j==0?1.-f.y:j==1?1.:f.y);r+=w*step(z,ZFETCH(uSh,o+ivec2(i,j),0));}
 return r*.25;}
void main_(){
 
#ifdef CUT
 if(cutAway(vP))DISCARD;
#endif
 float inn=uIn<0.?uInD:uIn;vec3 shade=mix(uShade,uShadeI,inn),fogc=mix(uFog,uFogI,inn);float fogk=mix(uFogK,uFogKI,inn);
 vec3 N=normalize(vN),b=vC.rgb;float g=vC.a;int m=int(floor(vM+.001));float dist=length(vP-uEye);float soft=0.,line=0.;
 vec3 V=normalize(uEye-vP);
 if(m==8){oC=vec4(b,1.);oN=vec4(.5,.5,vId,g);return;}
 if(m==6){vec4 t=TEX(uTex,vec2(vL.x,1.-vL.y));b=t.rgb;}
 if(m==1){ // sand, dust, ripples, and the glassy crust of old rivers
  float r=clamp(fract(vM+.001)/.9,0.,1.);
  float n=vn(vP.xz*.09)+.5*vn(vP.xz*.31);b*=.95+.07*smoothstep(.55,.6,n);
  float d=vn(vP.xz*.05+3.);float x=vP.z*.9+vP.x*.35+2.6*vn(vP.xz*.16);
  float fade=smoothstep(46.,12.,dist)*smoothstep(.35,.6,d)*(1.-smoothstep(.1,.4,r))*smoothstep(.75,.93,N.y);
  float w=abs(fract(x)-.5);line=max(line,smoothstep(.035+fwidth(x),.02,w)*fade*.55*smoothstep(.25,.6,vn(vP.xz*vec2(.5,1.7))));
  b=mix(b,b*1.09,smoothstep(.12,.0,abs(fract(x)-.62))*fade);
  if(r>.02){ // the dry bed: clay split into plates, darker toward the middle, a line of old salt at the edge
   float s=vn(vP.xz*.23+11.)+.35*vn(vP.xz*.9);float show=smoothstep(.52,.72,r*1.45-s*.55+.05);
   vec2 cp=vP.xz*.62+vn(vP.xz*1.3)*.55;vec2 ci=floor(cp),cf=fract(cp);float e1=9.,e2=9.;vec2 id=vec2(0.);for(int i=-1;i<2;i++)for(int j=-1;j<2;j++){vec2 o=vec2(i,j);vec2 q=o+vec2(h21(ci+o),h21(ci+o+5.))-cf;float dd=dot(q,q);if(dd<e1){e2=e1;e1=dd;id=ci+o;}else if(dd<e2)e2=dd;}
   float near=smoothstep(46.,14.,dist),ed=sqrt(e2)-sqrt(e1);float cr=smoothstep(.10,.03,ed)*near;
   vec3 cl=mix(b*vec3(.80,.74,.76),b*vec3(.66,.58,.62),smoothstep(.55,1.1,r*1.3-s*.2));cl*=mix(1.,.93+.13*h21(id+3.),near);cl=mix(cl,cl*1.12,smoothstep(.10,.20,ed)*smoothstep(.34,.22,ed)*near*.6);
   float flow=vP.x*.7-vP.z*.5+1.8*vn(vP.xz*.4);cl=mix(cl,cl*1.07,smoothstep(.10,.02,abs(fract(flow*.5)-.5))*.5);
   b=mix(b,cl,show);line=mix(line,cr*.62,show);
   float rim=smoothstep(.30,.0,abs(r*1.45-s*.55+.05-.50)/.16);b=mix(b,vec3(.97,.88,.78)*mix(1.,.9,vn(vP.xz*2.)),rim*.38);}
 }
 bool cliff=m==1&&N.y<.80;
 if(m==2||m==3||cliff){ // stone: layers, cracks, and dust settled on every ledge
  float y=vP.y*(m==2?1.7:1.15)+.7*vn(vP.xz*.35)+.35*vn(vP.xy*.9);float id=floor(y);float k=h21(vec2(id,3.));
  float cw0=cliff?smoothstep(.80,.68,N.y):1.;b*=mix(1.,mix(.88,1.10,k),cw0);float wall=1.-smoothstep(.45,.8,abs(N.y));
  float w=abs(fract(y)-.5);line=max(line,smoothstep(.47-fwidth(y),.49,w)*wall*.7*step(.35,vn(vP.xz*1.1+id)));
  float cx=(abs(N.x)>abs(N.z)?vP.z:vP.x)*.8+.6*vn(vP.yy*vec2(1.3,.7)+id);float cw=abs(fract(cx)-.5);line=max(line,smoothstep(.485,.497,cw)*wall*.7*step(.62,h21(vec2(floor(cx+.5),id))));
  if(m!=3){float du=smoothstep(.60,.80,N.y+.16*(vn(vP.xz*.55)-.5)*smoothstep(70.,20.,dist));if(!cliff)b=mix(b,mix(vec3(.93,.64,.46),b*1.3,.35),du*.75);}
  line*=smoothstep(60.,18.,dist)*(cliff?smoothstep(.80,.70,N.y):1.);
 }
 if(m==9){ // the home's plaster: tiled floor, teal skirting, cream dome with ribs
  if(N.y>.75&&vL.y<.6){vec2 q=vL.xz*1.15;float r=length(q),ring=floor(r);float a=ATAN2(q.y,q.x)/6.2832*max(1.,ring*6.);float k=h21(vec2(floor(a),ring));b=mix(vec3(.86,.56,.40),vec3(.93,.67,.48),floor(k*3.)/2.);
   float w=fwidth(r)*1.2+.015;line=smoothstep(w+.02,w,min(fract(r),1.-fract(r)))*.55;float aw=fwidth(q.x)*1.2+.02;float da=min(fract(a),1.-fract(a))/max(1.,ring*6.)*6.2832*r;line=max(line,smoothstep(aw+.02,aw,da)*.5);}
  else{float y=vL.y+.03*vn(vL.xz*3.);b=vec3(1.,.93,.82)*(.97+.05*vn(vec2(ATAN2(vL.z,vL.x)*3.,vL.y*1.3)));if(y<.95)b=vec3(.33,.62,.60);if(y<1.12&&y>.95)b=vec3(.98,.76,.45);if(y<.14)b=vec3(.42,.27,.33);
   if(y>2.45&&y<2.6)b=vec3(.90,.50,.38);if(y>2.72&&y<2.78)b=vec3(.90,.50,.38);
   float a=ATAN2(vL.z,vL.x)*7.64;
   if(y<.95&&y>.2){line=max(line,smoothstep(.03,.01,abs(fract(a*2.)-.5))*.5);}}
  soft=.35;}
 if(m==10){vec2 q=fract(vL.xz*6.)-.5;float l=smoothstep(.40,.44,max(abs(q.x),abs(q.y)));b=mix(b,vec3(.65,.88,.90),l);}
 if(m==4){ // water: flat colour with drawn ripples
  float t=uTime*.45;float a=vn(vP.xz*.5+vec2(t,-t*.6)),c=vn(vP.xz*.5-vec2(t*.7,t)+20.);float q=a+c;
  b=mix(b,b*1.28,smoothstep(1.02,1.06,q));float w=abs(q-1.12);float ri=smoothstep(.035,.01,w)*smoothstep(60.,10.,dist);b=mix(b,vec3(.95,1.,.96),ri*.9);
  float fr=pow(1.-max(dot(V,vec3(0,1,0)),0.),3.);b=mix(b,fogc,fr*.35);soft=1.;g=max(g,.10+ri*.25);}
 if(m==7){float s=.5+.5*sin(vP.y*70.-uTime*4.);b*=.8+.35*s;oC=vec4(b*(.9+.25*pow(1.-abs(dot(N,V)),2.)),1.);oN=vec4(normalize(MAT3(uV)*N).xy*.5+.5,vId,max(g,.4));return;}
 if(m==5||m==11)soft=.8;
 float dk=0.;if(inn<.5)for(int i=0;i<3;i++){vec4 A=F.tunA[i],B=F.tunB[i];if(A.w<=0.)continue;vec3 q=vP-A.xyz;float dp=dot(q.xz,B.xz),la=abs(q.x*B.z-q.z*B.x);if(dp>-.6&&dp<10.4&&la<A.w&&q.y<B.y&&q.y>-2.)dk=max(dk,smoothstep(-.6,B.w,dp+.35*(vn(vP.xz*1.3+vP.y)-.5)));}
 // light, in flat steps with a slightly unsteady edge
 float wob=(vn(vP.xz*1.7+vP.y)-.5)*.10;vec3 L=vec3(0.);float lum=0.;
 {float nl=dot(N,uSun);if(m==11)nl=abs(nl)*.6+.35;float sh=shadow(vP+N*.05);float lit=smoothstep(.02,.07,nl+wob)*smoothstep(.35,.65,sh);float hi=smoothstep(.55,.60,nl+wob)*lit;
  vec3 sb=m==5||m==11?shade*1.16+.04:shade;sb=mix(sb,sb*(mix(.82,.93,uHome)+.2*max(N.y,0.)),inn);L=mix(sb,mix(uSunC,uSunC*.40+sb*.92,inn),lit*(.86+.14*hi))*(1.-dk*.97);lum=mix(lit*(.72+.28*hi),.2+lit*.7,inn);}
 for(int i=0;i<uNL;i++){if(abs(F.lc[i].w-inn)>.6&&F.lc[i].w<1.5)continue;vec3 d=F.lp[i].xyz-vP;float r=length(d);float at=1.-r/F.lp[i].w;if(at<=0.)continue;float nl=dot(N,d/r)*.6+.4;float v=clamp(at*nl*1.7+wob*.6,0.,1.);
  float q=v*3.;float f=floor(q)+smoothstep(mix(.42,.12,uHome),mix(.58,.88,uHome),fract(q));v=f/3.;L+=F.lc[i].xyz*v*mix(mix(mix(.5,1.15,uNight),1.15,dk),1.,inn);lum+=v*.9;}
 vec3 c=b*min(L,vec3(1.35));float dark=1.-clamp(lum,0.,1.);
 c=mix(c,uInk*mix(vec3(1.),b,.35),line*(1.-soft*.2)*.85);
 c=mix(c,b,clamp(g*1.4,0.,1.));
 if(m==5||m==11){float rim=pow(1.-max(dot(N,V),0.),3.);c+=b*rim*.18;}
 float fog=(1.-exp(-pow(dist*fogk,1.5)))*(1.-dk);c=mix(c,fogc,fog);
 float pr=abs(distance(vP,uPulse.xyz)-uPulse.w);float ph=smoothstep(.55,.0,pr)*smoothstep(26.,8.,uPulse.w)*step(.01,uPulse.w);c=mix(c,vec3(.55,1.,.88),ph*.85);g=max(g,ph*.8);
 oC=vec4(c,1.);oN=vec4(normalize(MAT3(uV)*N).xy*.5+.5,vId,g*(1.-fog));}};
#undef CUT
struct O_main_cut{float4 c [[color(0)]];float4 n [[color(1)]];};
fragment O_main_cut fs_main_cut(V_main in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uTex [[texture(0)]],depth2d<float> uSh [[texture(1)]]){SF_main_cut s{F,DU,uTex,uSh,in.POS,in.vP,in.vN,in.vL,in.vC,in.vM,in.vId,float4(0),float4(0)};s.main_();return {s.oC,s.oN};}
struct SF_shadow{constant FrameU& F;float4 DU;float4 FRAGPOS;float3 vP;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

void main_(){
#ifdef CUT
 if(cutAway(vP))DISCARD;
#endif
}
};
fragment void fs_shadow(V_shadow in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]]){SF_shadow s{F,DU,in.POS,in.vP,float4(0),float4(0)};s.main_();}
#define CUT
struct SF_shadow_cut{constant FrameU& F;float4 DU;float4 FRAGPOS;float3 vP;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}
bool cutAway(vec3 p){for(int i=0;i<uCN;i++){vec3 A=F.cutA[i].xyz,ba=F.cutB[i].xyz-A;float t=dot(p-A,ba)/dot(ba,ba);if(t<0.||t>1.)continue;if(length(p-A-ba*t)<F.cutA[i].w)return true;}return false;}
void main_(){
#ifdef CUT
 if(cutAway(vP))DISCARD;
#endif
}
};
#undef CUT
fragment void fs_shadow_cut(V_shadow in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]]){SF_shadow_cut s{F,DU,in.POS,in.vP,float4(0),float4(0)};s.main_();}
#undef uSun
#define uSun F.sunD.xyz
struct SF_sky{constant FrameU& F;float4 DU;float4 FRAGPOS;float2 u;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

vec2 disc(vec3 d,vec3 m,float r,OUT(float) a){a=acos(clamp(dot(d,m),-1.,1.))/r;vec3 x=normalize(cross(m,vec3(0,1,0))),y=cross(x,m);return vec2(dot(d,x),dot(d,y))/r;}
void moon(INOUT(vec3) c,vec3 d,vec3 m,float r,vec3 col){float a;vec2 q=disc(d,m,r,a);if(a>1.05)return;float z=sqrt(max(0.,1.-dot(q,q)));vec3 n=vec3(q,z);float l=dot(n,normalize(vec3(-.62,.45,.55)));
 vec3 k=col*(.93+.09*vn(q*3.));for(int i=0;i<7;i++){vec2 o=vec2(h21(vec2(i,r*99.)),h21(vec2(i,r*37.)))*1.5-.75;vec2 e=(q-o)/(.6+.4*z);float R=.07+.15*h21(vec2(i,4.)),t=length(e)/R;k*=1.-.13*smoothstep(1.,.86,t);k*=1.+.10*smoothstep(.12,.0,abs(t-1.05))*step(0.,dot(e,vec2(.6,-.5)));}
 k=mix(mix(uMid,uTop,.35)*1.05,k,smoothstep(-.05,.22,l));c=mix(c,k,smoothstep(1.012,.992,a));}
void planet(INOUT(vec3) c,vec3 d,vec3 m,float r){float a;vec2 q=disc(d,m,r,a);float gl=exp(-max(a-1.,0.)*3.6);c+=vec3(1.,.62,.42)*gl*.10*step(1.,a);if(a>2.5)return;
 float ca=cos(.42),sa=sin(.42);vec2 u2=vec2(q.x*ca-q.y*sa,q.x*sa+q.y*ca);float z=sqrt(max(0.,1.-dot(u2,u2)));vec3 n=vec3(u2,z);float l=dot(vec3(q,z),normalize(vec3(-.66,.42,.52)));
 float rr=length(vec2(u2.x,u2.y*4.6));float bandA=smoothstep(1.32,1.35,rr)*smoothstep(2.28,2.24,rr);float gap=1.-.85*smoothstep(.035,.02,abs(rr-1.86))-.4*smoothstep(.02,.01,abs(rr-1.55));float rt=.55+.45*vn(vec2(rr*22.,1.));vec3 rc=mix(vec3(.96,.74,.58),vec3(1.,.92,.80),rt)*mix(1.,.55,uNight*.3);float ra=bandA*gap*(.45+.45*rt);bool front=u2.y<0.;
 if(!front){float sh=step(1.,length(u2-vec2(.62,-.2)*.0));c=mix(c,rc,ra*.85*sh);}
 if(a<1.02){float la=asin(clamp(u2.y,-1.,1.));float lo=ATAN2(u2.x,z);float w=la*7.+.35*sin(lo*3.+la*9.)+.5*vn(vec2(lo*2.5+uTime*.004,la*8.));float bd=vn(vec2(w*1.3,2.))*.6+vn(vec2(w*3.1,7.))*.4;vec3 k=mix(vec3(.80,.36,.30),vec3(.99,.82,.62),smoothstep(.25,.75,bd));k=mix(k,vec3(.55,.22,.30),.55*smoothstep(.5,.2,vn(vec2(w*.7,11.))));
  float sp=length((vec2(lo,la)-vec2(-.25,-.32))*vec2(1.,2.));k=mix(k,vec3(.98,.70,.50),smoothstep(.24,.20,sp));k=mix(k,vec3(.72,.28,.26),smoothstep(.03,.015,abs(sp-.17)));
  float rs=smoothstep(.10,.04,abs(u2.y+.30-.10*u2.x*u2.x))*.35;k*=1.-rs;float day=smoothstep(-.12,.38,l);k=mix(mix(uTop,uMid,.35)*.95,k,day);k+=vec3(1.,.7,.5)*pow(1.-z,3.)*.30*smoothstep(-.1,.5,l);k=mix(k,uMid,.10);c=mix(c,k,smoothstep(1.006,.996,a));}
 if(front)c=mix(c,rc*(.75+.25*smoothstep(-.4,.3,-u2.x)),ra*.95);}
void main_(){vec4 p=uIVP*vec4(u*2.-1.,1.,1.);vec3 d=normalize(p.xyz/p.w-uEye);oN=vec4(.5,.5,1.,0.);if(uSunOn<.5){oC=vec4(uFog,1.);return;}
 float y=max(d.y,0.);float az=ATAN2(d.z,d.x);float n=vn(vec2(az*3.,y*9.))*.10;float t=y+n*smoothstep(0.,.3,y);
 vec3 c=mix(uFog,uMid,smoothstep(.0,.26,t));c=mix(c,uTop,smoothstep(.22,.85,t));
 float s=acos(clamp(dot(d,uSun),-1.,1.));c=mix(c,vec3(1.,.90,.68),smoothstep(.30,.0,s)*.55*(1.-uNight));c=mix(c,vec3(1.,.96,.82),smoothstep(.062,.058,s)*(1.-uNight));c=mix(c,uInk,smoothstep(.004,.002,abs(s-.068))*.3*(1.-uNight));
 for(int k=0;k<2;k++){float sc=k==0?26.:58.;vec3 q=d*sc;vec3 ip=floor(q);vec3 fp=fract(q)-.5;float r=h21(ip.xy+ip.z*17.3);if(r>(k==0?.90:.86)){vec3 o=vec3(h21(ip.xy+1.),h21(ip.yz+2.),h21(ip.zx+3.))*.6-.3;float tw=.7+.3*sin(uTime*(1.+r*3.)+r*90.);float sz=(k==0?.085:.07)*(.5+r*.5);c=mix(c,vec3(1.,.93,.82),smoothstep(sz,sz*.35,length(fp-o))*tw*smoothstep(.04,.35,y)*mix(.0,1.,uNight));}}
 planet(c,d,normalize(vec3(-.55,.40,-.72)),.205);moon(c,d,normalize(vec3(.30,.50,-.80)),.052,vec3(.98,.90,.82));moon(c,d,normalize(vec3(.62,.30,.55)),.085,vec3(.96,.80,.70));
 for(int i=0;i<3;i++){float f=float(i);vec2 q=d.xz/(d.y+.12+f*.05)*(.55+f*.25)+vec2(uTime*.006*(1.+f*.5),f*7.);float cl=vn(q*vec2(1.,2.6))*.55+vn(q*vec2(2.3,6.)+3.)*.3+vn(q*vec2(6.,15.))*.15;float m=smoothstep(.56,.66,cl)*smoothstep(.02,.16,d.y)*smoothstep(.75,.35,d.y);vec3 k=mix(uFog,vec3(1.,.90,.80),.45*(1.-uNight*.8));k=mix(k,uMid,.35*smoothstep(.72,.60,cl));c=mix(c,k,m*(.42-.09*f));}
 for(int i=0;i<3;i++){float f=float(i);float x=az*(5.+f*2.)+f*11.;float mesa=smoothstep(.45,.52,vn(vec2(x*.7,f)))*.55+.45*smoothstep(.6,.66,vn(vec2(x*1.7,f+9.)));float h=.018+(.095-f*.022)*mesa*(.75+.25*vn(vec2(x*.4,3.)))+.006*vn(vec2(x*9.,f));
  vec3 k=mix(uFog,mix(uMid,uInk,.25),.18+f*.13);float layer=smoothstep(.45,.5,abs(fract(d.y*95.+vn(vec2(x*2.,f)))-.5));k=mix(k,k*.93,layer);c=mix(c,k,step(d.y,h));c=mix(c,uInk,smoothstep(.0028,.0010,abs(d.y-h))*(.22+f*.13));}
 oC=vec4(c,1.);}};
#undef uSun
#define uSun F.sun.xyz
struct O_sky{float4 c [[color(0)]];float4 n [[color(1)]];};
fragment O_sky fs_sky(V_quad in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]]){SF_sky s{F,DU,in.POS,in.u,float4(0),float4(0)};s.main_();return {s.oC,s.oN};}
#undef uFogK
#define uFogK mix(F.fog.w,F.fogI.w,uIn)
struct SF_water{constant FrameU& F;float4 DU;depth2d<float> uZ;float4 FRAGPOS;float3 vP;float3 vC;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

float lin(float z){z=z*2.-1.;return 2.*uFar*uNear/(uFar+uNear-z*(uFar-uNear));}
float hgt(vec2 p){float t=uTime;return vn(p*.55+vec2(t*.32,t*.18))*.55+vn(p*1.3-vec2(t*.42,-t*.30))*.3+vn(p*3.1+vec2(t*.7,-t*.5))*.15;}
void main_(){vec2 uv=FRAGPOS.xy/uR;float zs=ZTEX(uZ,uv);if(zs<FRAGPOS.z)DISCARD;float ds=lin(zs),dw=lin(FRAGPOS.z);vec3 V=normalize(uEye-vP);
 float dist=length(uEye-vP);float depth=(ds-dw)*max(V.y,.12);depth=min(depth,(ds-dw));
 float e=.08+dist*.004;float h=hgt(vP.xz),hx=hgt(vP.xz+vec2(e,0.)),hz=hgt(vP.xz+vec2(0.,e));float st=smoothstep(90.,8.,dist);vec3 N=normalize(vec3((h-hx)/e*.34*st,1.,(h-hz)/e*.34*st));
 vec3 lightC=mix(uSunC,uShadeI*1.6+.1,uIn);float day=1.-uNight*.55;
 vec3 deep=vC*vec3(.30,.55,.66),shal=vC*vec3(1.15,1.12,1.02);vec3 body=mix(shal,deep,smoothstep(.1,1.5,depth))*mix(lightC*.92,vec3(.9),.15)*mix(day,1.,uIn);
 for(int i=0;i<uNL;i++){vec3 d=F.lp[i].xyz-vP;float at=1.-length(d)/F.lp[i].w;if(at>0.)body+=vC*F.lc[i].xyz*at*.45;}
 float a=mix(.16,.90,smoothstep(.0,1.35,depth));
 float ca=vn(vP.xz*1.7+N.xz*2.+uTime*.35)+vn(vP.xz*1.9-uTime*.3+9.);float cau=smoothstep(.10,.0,abs(ca-1.02))*smoothstep(1.4,.15,depth)*st;body+=cau*.28*lightC;a=max(a,cau*.4);
 vec3 Rf=reflect(-V,N);float up=clamp(Rf.y,0.,1.);vec3 sky=mix(mix(uFog,uMid,smoothstep(0.,.3,up)),uTop,smoothstep(.25,.9,up));sky=mix(sky,uFogI*1.7,uIn);float fr=.04+.78*pow(1.-max(dot(N,V),0.),4.);
 vec3 c=mix(body,sky,fr);a=mix(a,1.,fr);
 float sp=pow(max(dot(Rf,uSun),0.),140.)*(1.-uIn);float gl=smoothstep(.35,.5,sp)+.5*smoothstep(.06,.12,sp)*step(.55,vn(vP.xz*5.+uTime));c=mix(c,vec3(1.,.97,.88),min(gl,1.)*.92*day);a=max(a,gl*.9);
 float n1=vn(vP.xz*2.2+vec2(uTime*.25,0.)),fo=depth+.13*(n1-.5);float foam=smoothstep(.11,.07,fo)+.75*smoothstep(.045,.02,abs(fo-.24-.05*sin(uTime*1.1+vP.x*.4)))*smoothstep(.25,.6,n1);foam*=st;c=mix(c,mix(vec3(1.,.985,.95)*mix(day,1.,uIn),uShadeI*1.7+.25,uIn),clamp(foam,0.,1.)*.88);a=max(a,foam*.85);
 float rl=smoothstep(.022,.008,abs(fract(h*5.)-.5))*smoothstep(26.,6.,dist)*smoothstep(.3,.7,depth);c=mix(c,c*1.35+.05,rl*.6);
 float fog=(1.-exp(-pow(dist*uFogK,1.5)));c=mix(c,mix(uFog,uFogI,uIn),fog);a=mix(a,1.,fog*.8);oC=vec4(c,clamp(a,0.,1.));}};
#undef uFogK
#define uFogK F.fog.w
fragment float4 fs_water(V_water in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],depth2d<float> uZ [[texture(0)]]){SF_water s{F,DU,uZ,in.POS,in.vP,in.vC,float4(0),float4(0)};s.main_();return s.oC;}
struct SF_air{constant FrameU& F;float4 DU;depth2d<float> uZ;float4 FRAGPOS;float3 vP;float3 vN;float3 vL;float4 vC;float vM;float2 vA;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

// See-through things with no ink round them: dust, whirling sand, wind and shafts of light
float lin(float z){z=z*2.-1.;return 2.*uFar*uNear/(uFar+uNear-z*(uFar-uNear));}
void main_(){vec2 uv=FRAGPOS.xy/uR;float zs=ZTEX(uZ,uv);if(zs<FRAGPOS.z)DISCARD;float ds=lin(zs),d=lin(FRAGPOS.z);int m=int(vM);vec3 N=normalize(vN),V=normalize(uEye-vP);float f=dot(N,V);
 vec3 sh=mix(mix(uShade,vec3(dot(uShade,vec3(.34))),.55)*vec3(1.42,1.30,1.22)+.03,uShadeI*1.05,uIn),li=mix(uSunC*.62+uShade*.62,uShadeI*1.25+.05,uIn);float a=0.;vec3 c=vC.rgb;float near=smoothstep(1.,4.2,d);
 if(m==20){if(f<=0.)DISCARD;float br=.16*(vn(vP.xy*5.+vP.z*4.)-.5);a=smoothstep(.10,.46,f+br)*vA.y;float l=smoothstep(.02,.24,dot(N,mix(uSun,vec3(.2,.95,.1),uIn))+br*2.);c*=mix(sh,li,l);a*=smoothstep(0.,.35,ds-d)*near;}
 else if(m==21){float h=vL.y,an=ATAN2(vL.z,vL.x)*.15915;float s=fract(an*2.+h*1.7),s2=fract(an*3.-h*2.3+.3);float e=smoothstep(.02,.45,abs(f));float b1=smoothstep(0.,.10,s)*smoothstep(.66,.40,s),b2=smoothstep(0.,.08,s2)*smoothstep(.40,.25,s2);
  a=(.16+.62*b1+.40*b2)*mix(.45,1.,e)*smoothstep(0.,.05,h)*smoothstep(1.,.62,h)*.92;c*=mix(sh,li,.35+.65*smoothstep(-.4,.5,dot(N,uSun)));c=mix(c,c*1.18+.05,b1);a*=smoothstep(0.,.5,ds-d)*near;}
 else if(m==22){float s=vA.x,h=vA.y*1.5;float w=1.-abs(vC.a*2.-1.);a=smoothstep(h-.52,h-.16,s)*smoothstep(h,h-.05,s)*smoothstep(.0,.45,w)*.80*smoothstep(0.,.10,s)*smoothstep(1.,.9,s);c=mix(vec3(1.,.97,.90),uFog*1.1,.18)*mix(1.,.62,uNight);a*=smoothstep(.6,2.5,d);}
 else {float sw=.75+.25*vn(vec2(vL.x*9.+uTime*.12,vL.z*9.-uTime*.09));a=vC.a*.30*sw*vA.y*smoothstep(0.,.6,ds-d)*smoothstep(.3,1.6,d);}
 float fg=1.-exp(-pow(d*mix(uFogK,uFogKI,uIn),1.5));c=mix(c,mix(uFog,uFogI,uIn),fg);oC=vec4(c,clamp(a*(1.-fg*.7),0.,1.));}};
fragment float4 fs_air(V_air in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],depth2d<float> uZ [[texture(0)]]){SF_air s{F,DU,uZ,in.POS,in.vP,in.vN,in.vL,in.vC,in.vM,in.vA,float4(0),float4(0)};s.main_();return s.oC;}
struct SF_blur{constant FrameU& F;float4 DU;texture2d<float> uC;texture2d<float> uN;float4 FRAGPOS;float2 u;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

void main_(){if(DU.x>.5){vec4 s=vec4(0.);for(int i=0;i<4;i++){vec2 q=u+(vec2(float(i&1),float(i>>1))-.5)*DU.yz;s+=vec4(TEX(uC,q).rgb*TEX(uN,q).a,1.);}oC=s*.25;return;}
 vec3 c=TEX(uC,u).rgb*.227;vec4 w=vec4(.194,.121,.054,.016);for(int i=0;i<4;i++){vec2 q=DU.yz*(float(i)+1.)*1.35;c+=(TEX(uC,u+q).rgb+TEX(uC,u-q).rgb)*w[i];}oC=vec4(c,1.);}
};
fragment float4 fs_blur(V_quad in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uC [[texture(0)]],texture2d<float> uN [[texture(1)]]){SF_blur s{F,DU,uC,uN,in.POS,in.u,float4(0),float4(0)};s.main_();return s.oC;}
#undef uFogK
#define uFogK uFogB
struct SF_post{constant FrameU& F;float4 DU;texture2d<float> uC;texture2d<float> uN;texture2d<float> uB;depth2d<float> uZ;float4 FRAGPOS;float2 u;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

float iz(ivec2 p){float z=ZFETCH(uZ,p,0)*2.-1.;return (uFar+uNear-z*(uFar-uNear))/(2.*uFar*uNear);} // 1/distance: straight across flat planes
void main_(){vec2 px=uPx/uR;vec2 g=u*uR/uPx;
 float press=.55+.75*vn(g*.02+3.);
 // whole-pixel steps, so thin things never break up into dots
 int k=int(max(1.,floor(uPx*.72+.5))),k2=int(max(1.,floor(uPx*.52+.5)));ivec2 ip=ivec2(u*uR),mx=ivec2(uR)-1;
 #define IZ(o) iz(clamp(ip+(o),ivec2(0),mx))
 #define NN(o) FETCH(uN,clamp(ip+(o),ivec2(0),mx),0)
 float c=IZ(ivec2(0,0)),l=IZ(ivec2(-k,0)),r=IZ(ivec2(k,0)),t=IZ(ivec2(0,k)),b=IZ(ivec2(0,-k));
 float ez=(abs(l+r-2.*c)+abs(t+b-2.*c))/max(min(c,min(min(l,r),min(t,b))),1e-5);
 vec4 a0=NN(ivec2(-k2,-k2)),a1=NN(ivec2(k2,k2)),a2=NN(ivec2(-k2,k2)),a3=NN(ivec2(k2,-k2));
 float en=length(a0.xy-a1.xy)+length(a2.xy-a3.xy);float ei=step(.012,abs(a0.z-a1.z))+step(.012,abs(a2.z-a3.z));
 float dist=1./max(max(c,max(max(l,r),max(t,b))),1e-5);
 float e=max(max(smoothstep(.05,.14,ez),smoothstep(.22,.42,en)*.85),min(ei,1.)*step(.002,ez+en));
 float fog=1.-exp(-pow(dist*uFogK,1.5));float dusty=0.;
 #define DU1(v) if(abs((v).z-.9059)<.0025)dusty=1.
 DU1(a0);DU1(a1);DU1(a2);DU1(a3);DU1(NN(ivec2(0,0)));DU1(NN(ivec2(k,0)));DU1(NN(ivec2(-k,0)));DU1(NN(ivec2(0,k)));DU1(NN(ivec2(0,-k)));
 e*=1.-dusty;e*=TEX(uC,u).a;e*=mix(1.,.38,smoothstep(28.,110.,dist));e*=mix(1.,.22,fog)*(.80+.20*press);
 vec2 e1=1./uR;vec3 cm=TEX(uC,u).rgb,cn=TEX(uC,u+vec2(0.,e1.y)).rgb,cs=TEX(uC,u-vec2(0.,e1.y)).rgb,ce=TEX(uC,u+vec2(e1.x,0.)).rgb,cw=TEX(uC,u-vec2(e1.x,0.)).rgb;
 float jag=length(cn-cs)+length(ce-cw);vec3 col=mix(cm,(cn+cs+ce+cw+cm*2.)/6.,smoothstep(.06,.35,jag));float glow=TEX(uN,u).a;
 col=mix(col,uInk,clamp(e,0.,1.)*(1.-glow*.45)*.92);
 vec3 bl=TEX(uB,u).rgb;col=col+bl*uBloom*(1.-col*.45);
 vec2 q=u-.5;float vg=smoothstep(.42,.86,length(q*vec2(1.05,1.)));col=mix(col,uInk,vg*.22);
 vec2 iv=(u-F.iris.xy)*vec2(F.iris.w,1.);float ia=ATAN2(iv.y,iv.x);float ir=length(iv)+.012*(vn(vec2(ia*3.+uBoil,1.))-.5)+.006*(vn(vec2(ia*9.,uBoil))-.5);float ik=smoothstep(F.iris.z-.002,F.iris.z+.002,ir);col=mix(col,vec3(.56,.94,.85),smoothstep(.016,.010,abs(ir-F.iris.z-.004))*step(.001,F.iris.z)*step(F.iris.z,2.));col=mix(col,uInk*.45,ik*step(.012,ir-F.iris.z+.012));col=mix(col,vec3(.75,.12,.10),F.sunD.w*smoothstep(.25,.75,length(u-.5))*.55);
 col=mix(uInk*.55,col,uFade);oC=vec4(col,1.);}};
#undef uFogK
#define uFogK F.fog.w
fragment float4 fs_post(V_quad in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uC [[texture(0)]],texture2d<float> uN [[texture(1)]],texture2d<float> uB [[texture(2)]],depth2d<float> uZ [[texture(3)]]){SF_post s{F,DU,uC,uN,uB,uZ,in.POS,in.u,float4(0),float4(0)};s.main_();return s.oC;}
struct SF_final{constant FrameU& F;float4 DU;texture2d<float> uC;float4 FRAGPOS;float2 u;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

// Smooths every stair-stepped edge along its own direction (after Timothy Lottes' FXAA)
void main_(){vec2 e=1./uR;const vec3 K=vec3(.299,.587,.114);vec3 m=TEX(uC,u).rgb;float a=dot(TEX(uC,u-e).rgb,K),b=dot(TEX(uC,u+vec2(e.x,-e.y)).rgb,K),c=dot(TEX(uC,u+vec2(-e.x,e.y)).rgb,K),d=dot(TEX(uC,u+e).rgb,K),l=dot(m,K);
 float lo=min(l,min(min(a,b),min(c,d))),hi=max(l,max(max(a,b),max(c,d)));if(hi-lo<max(.03,hi*.09)){oC=vec4(m,1.);return;}
 vec2 q=vec2((c+d)-(a+b),(a+c)-(b+d));float rd=max((a+b+c+d)*.03125,1./128.);q=clamp(q/(min(abs(q.x),abs(q.y))+rd),vec2(-8.),vec2(8.))*e;
 vec3 A=.5*(TEX(uC,u-q/6.).rgb+TEX(uC,u+q/6.).rgb);vec3 B=A*.5+.25*(TEX(uC,u-q*.5).rgb+TEX(uC,u+q*.5).rgb);float lb=dot(B,K);oC=vec4(lb<lo||lb>hi?A:B,1.);}};
fragment float4 fs_final(V_quad in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uC [[texture(0)]]){SF_final s{F,DU,uC,in.POS,in.u,float4(0),float4(0)};s.main_();return s.oC;}
struct SF_ui{constant FrameU& F;float4 DU;texture2d<float> uTex;float4 FRAGPOS;float2 u;float4 vC;float4 vPr;float4 vK;float4 oC,oN;
// whole-number arithmetic, so that both sides of every cell agree exactly on every graphics chip, however far from home
float hu(uvec2 q){uint h=(q.x*1597334677u)^(q.y*3812015801u);h^=h>>15;h*=2246822519u;h^=h>>13;h*=3266489917u;h^=h>>16;return float(h>>8)*(1./16777216.);}
float h21(vec2 p){return hu(floatBitsToUint(p));}
float vn(vec2 p){vec2 b=floor(p),f=p-b;ivec2 i=ivec2(b);f=f*f*(3.-2.*f);return mix(mix(hu(uvec2(i)),hu(uvec2(i+ivec2(1,0))),f.x),mix(hu(uvec2(i+ivec2(0,1))),hu(uvec2(i+ivec2(1,1))),f.x),f.y);}

float med(vec2 p,vec2 b,float r){vec2 q=abs(p)-b+r;return min(max(q.x,q.y),0.)+length(max(q,vec2(0.)))-r;}
void main_(){vec4 c=vC;if(vK.x<.5){float d=med(u,vPr.xy,vPr.z);float a=smoothstep(.75,-.75,d);if(vPr.w>0.){a*=smoothstep(-vPr.w-.75,-vPr.w+.75,d);}oC=vec4(c.rgb,c.a*a);}
 else if(vK.x<1.5){float s=TEX(uTex,u).r;float w=max(vPr.x,.02);float a=smoothstep(.5-w,.5+w,s+vPr.y);oC=vec4(c.rgb,c.a*a);}
 else{vec4 t=TEX(uTex,u);float d=med(vPr.xy,vec2(vPr.z),vPr.w);oC=vec4(t.rgb*c.rgb,t.a*c.a*smoothstep(.75,-.75,d));}}
};
fragment float4 fs_ui(V_ui in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]],texture2d<float> uTex [[texture(0)]]){SF_ui s{F,DU,uTex,in.POS,in.u,in.vC,in.vPr,in.vK,float4(0),float4(0)};s.main_();return s.oC;}
