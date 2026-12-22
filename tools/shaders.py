# One shader source, two languages. Writes engine/shaders/gl_shaders.h (OpenGL ES 3) and engine/shaders/rivers.metal
import re,os
d=os.path.dirname(os.path.abspath(__file__))+"/../engine/shaders/"; src=open(d+"rivers.shader").read()
sec={}; cur=None
for l in src.split("\n"):
    m=re.match(r"//@(.+)",l)
    if m: cur=m.group(1).strip(); sec[cur]=[]
    elif cur: sec[cur].append(l)
sec={k:"\n".join(v) for k,v in sec.items()}
V4S="eye, sun, sunC, sunD, shade, fog, ink, top, mid, shadeI, fogI, pulse, bend, res, misc, iris, flags, wind, who"
DEF="""uVP F.vp|uV F.view|uSVP F.svp|uIVP F.ivp|uEye F.eye.xyz|uTime F.eye.w|uSun F.sun.xyz|uNight F.sun.w|uSunC F.sunC.xyz|uWind F.sunC.w|uShade F.shade.xyz|uFog F.fog.xyz|uFogK F.fog.w|uInk F.ink.xyz|uHatch F.ink.w|uTop F.top.xyz|uFogB F.top.w|uMid F.mid.xyz|uShadeI F.shadeI.xyz|uFogI F.fogI.xyz|uFogKI F.fogI.w|uPulse F.pulse|uBend F.bend.xyz|uInD F.bend.w|uR F.res.xy|uPx F.res.z|uBoil F.res.w|uNear F.misc.x|uFar F.misc.y|uFade F.misc.z|uBloom F.misc.w|uNL int(F.flags.x)|uCN int(F.flags.y)|uSunOn F.flags.z|uWindV F.wind|uHome F.wind.w|uWho F.who|uIn DU.x""".split("|")
defs="\n".join("#define "+x for x in DEF)+"\n"
VAR={"main":[("vec3","vP"),("vec3","vN"),("vec3","vL"),("vec4","vC"),("float","vM"),("flat float","vId")],"shadow":[("vec3","vP")],"water":[("vec3","vP"),("vec3","vC")],"air":[("vec3","vP"),("vec3","vN"),("vec3","vL"),("vec4","vC"),("float","vM"),("vec2","vA")],"ui":[("vec2","u"),("vec4","vC"),("vec4","vPr"),("vec4","vK")],"quad":[("vec2","u")]}
FS={"main":("main",["uTex"],["uSh"],2),"shadow":("shadow",[],[],0),"sky":("quad",[],[],2),"water":("water",[],["uZ"],1),"air":("air",[],["uZ"],1),"blur":("quad",["uC","uN"],[],1),"post":("quad",["uC","uN","uB"],["uZ"],1),"final":("quad",["uC"],[],1),"ui":("ui",["uTex"],[],1)}
def spec(name,body): # sky and post read their own versions of two values
    if name=="sky": return "#undef uSun\n#define uSun F.sunD.xyz\n",body
    if name=="post": return "#undef uFogK\n#define uFogK uFogB\n",body
    if name=="water": return "#undef uFogK\n#define uFogK mix(F.fog.w,F.fogI.w,uIn)\n",body
    return "",body
# ---- OpenGL ES
GH="#version 300 es\nprecision highp float;precision highp int;precision highp sampler2D;\nlayout(std140) uniform FrameBlock{mat4 vp,view,svp,ivp;vec4 "+V4S+";vec4 lp[10];vec4 lc[10];vec4 cutA[8];vec4 cutB[8];vec4 tunA[3];vec4 tunB[3];}F;uniform vec4 DU;\n#define TEX(t,p) texture(t,p)\n#define ZTEX(t,p) texture(t,p).r\n#define FETCH(t,p,l) texelFetch(t,p,l)\n#define ZFETCH(t,p,l) texelFetch(t,p,l).r\n#define DISCARD discard\n#define MAT3(m) mat3(m)\n#define FRAGPOS gl_FragCoord\n#define OUT(T) out T\n#define INOUT(T) inout T\n#define ATAN2(a,b) atan(a,b)\n#define ANYLT(a,b) any(lessThan(a,b))\n#define POS gl_Position\n"+defs
def gvar(v,io): return "".join(("flat "+io+" float" if t.startswith("flat") else io+" "+t)+" "+n+";" for t,n in VAR[v])
ATT="layout(location=0)in vec3 aP;layout(location=1)in vec3 aN;layout(location=2)in vec4 aC;layout(location=3)in vec4 aM;layout(location=4)in vec4 iR0;layout(location=5)in vec4 iR1;layout(location=6)in vec4 iR2;layout(location=7)in vec3 iT;layout(location=8)in float iId;\n"
out={}
for v in ("main","shadow","water","air"): out["VS_"+v]=GH+ATT+gvar(v,"out")+"\n"+(sec["common"]+"\n" if v=="main" else "")+sec["vs "+v]+"void main(){vmain();}"
out["VS_quad"]=GH+"out vec2 u;void main(){u=vec2(float(gl_VertexID&1),float(gl_VertexID>>1))*2.;gl_Position=vec4(u*2.-1.,.99999,1.);}"
out["VS_ui"]=GH+"layout(location=0)in vec2 aP;layout(location=1)in vec2 aU;layout(location=2)in vec4 aPr;layout(location=3)in vec4 aC;layout(location=4)in vec4 aK;"+gvar("ui","out")+"void main(){u=aU;vC=aC;vPr=aPr;vK=aK;gl_Position=vec4(aP.x/DU.x*2.-1.,1.-aP.y/DU.y*2.,0.,1.);}"
for f,(v,tx,zt,n) in FS.items():
    pre,b=spec(f,sec["fs "+f]); o="".join("layout(location=%d)out vec4 %s;"%(i,x) for i,x in enumerate(["oC","oN"][:n])); t="".join("uniform sampler2D "+x+";" for x in tx+zt)
    for cut in ((0,1) if f in("main","shadow") else (0,)): out["FS_"+f+("_cut" if cut else "")]=GH+("#define CUT\n" if cut else "")+gvar(v,"in")+o+t+"\n"+pre+sec["common"]+"\n"+(sec["cutfn"] if cut else "")+"\n"+b+"\nvoid main(){main_();}"
open(d+"gl_shaders.h","w").write("// made by tools/shaders.py from rivers.shader\n#pragma once\n"+"\n".join('static const char* GL_%s = R"~~(%s)~~";'%(k,s) for k,s in out.items()))
# ---- Metal
MT={"vec2":"float2","vec3":"float3","vec4":"float4","float":"float","flat float":"float"}
M="// made by tools/shaders.py from rivers.shader\n#include <metal_stdlib>\nusing namespace metal;\ntypedef float2 vec2;typedef float3 vec3;typedef float4 vec4;typedef int2 ivec2;typedef uint2 uvec2;\n#define floatBitsToUint(x) as_type<uint2>(x)\ntypedef float4x4 mat4;\nstruct FrameU{float4x4 vp,view,svp,ivp;float4 "+V4S+";float4 lp[10];float4 lc[10];float4 cutA[8];float4 cutB[8];float4 tunA[3];float4 tunB[3];};\nstruct Vtx{packed_float3 p;packed_char4 n;packed_uchar4 c;packed_uchar4 m;};struct Inst{float4 r0,r1,r2;packed_uchar4 t;float id;float2 pad;};struct UIVtx{packed_float2 p;packed_float2 u;packed_float4 pr;packed_uchar4 c;packed_uchar4 k;};\nconstexpr sampler SMP(filter::linear,mip_filter::linear,address::clamp_to_edge);constexpr sampler SMN(filter::nearest,address::clamp_to_edge);\nstatic inline float3x3 mat3of(float4x4 m){return float3x3(m[0].xyz,m[1].xyz,m[2].xyz);}\n#define TEX(t,p) t.sample(SMP,p)\n#define ZTEX(t,p) t.sample(SMN,p)\n#define FETCH(t,p,l) t.read(uint2(p))\n#define ZFETCH(t,p,l) t.read(uint2(p))\n#define DISCARD discard_fragment()\n#define MAT3(m) mat3of(m)\n#define OUT(T) thread T&\n#define INOUT(T) thread T&\n#define ATAN2(a,b) atan2(a,b)\n#define ANYLT(a,b) any((a)<(b))\n"+defs
def st(v,flat=True): return "struct V_%s{float4 POS [[position]];"%v+"".join(MT[t]+" "+n+(" [[flat]]" if t.startswith("flat") else "")+";" for t,n in VAR[v])+"};\n"
for v in VAR: M+=st(v)
for v in ("main","shadow","water","air"):
    M+="struct SV_%s{constant FrameU& F;float3 aP,aN;float4 aC,aM;float4 iR0,iR1,iR2;float3 iT;float iId;float4 POS;"%v+"".join(MT[t]+" "+n+";" for t,n in VAR[v])+"\n"+(sec["common"]+"\n" if v=="main" else "")+sec["vs "+v]+"};\n"
    M+="vertex V_%s vs_%s(uint i [[vertex_id]],uint k [[instance_id]],constant FrameU& F [[buffer(0)]],const device Vtx* vb [[buffer(2)]],const device Inst* ib [[buffer(3)]]){Vtx v=vb[i];Inst q=ib[k];SV_%s s{F,float3(v.p),max(float3(char3(v.n[0],v.n[1],v.n[2]))/127.,-1.),float4(uchar4(v.c))/255.,float4(uchar4(v.m)),q.r0,q.r1,q.r2,float3(uchar3(q.t[0],q.t[1],q.t[2]))/255.,q.id,float4(0)};s.vmain();V_%s o;o.POS=s.POS;o.POS.y=-o.POS.y;o.POS.z=(o.POS.z+o.POS.w)*.5;"%(v,v,v,v)+"".join("o.%s=s.%s;"%(n,n) for t,n in VAR[v])+"return o;}\n"
for nm,flip in (("quad","-"),("quad_screen","")): M+="vertex V_quad vs_%s(uint i [[vertex_id]]){V_quad o;o.u=float2(float(i&1),float(i>>1))*2.;float2 p=o.u*2.-1.;o.POS=float4(p.x,%sp.y,.99999,1.);return o;}\n"%(nm,flip)
M+="vertex V_ui vs_ui(uint i [[vertex_id]],constant float4& DU [[buffer(1)]],const device UIVtx* vb [[buffer(2)]]){UIVtx v=vb[i];V_ui o;o.u=v.u;o.vC=float4(uchar4(v.c))/255.;o.vPr=v.pr;o.vK=float4(uchar4(v.k));o.POS=float4(v.p[0]/DU.x*2.-1.,1.-v.p[1]/DU.y*2.,0.,1.);return o;}\n"
for f,(v,tx,zt,n) in FS.items():
    pre,b=spec(f,sec["fs "+f])
    for cut in ((0,1) if f in("main","shadow") else (0,)):
        nm=f+("_cut" if cut else ""); ps=[("texture2d<float>",x) for x in tx]+[("depth2d<float>",x) for x in zt]
        M+=("#define CUT\n" if cut else "")+pre+"struct SF_%s{constant FrameU& F;float4 DU;"%nm+"".join(t+" "+x+";" for t,x in ps)+"float4 FRAGPOS;"+"".join(MT[t]+" "+q+";" for t,q in VAR[v])+"float4 oC,oN;\n"+sec["common"]+"\n"+(sec["cutfn"] if cut else "")+"\n"+b+"};\n"+("#undef CUT\n" if cut else "")
        if f=="sky": M+="#undef uSun\n#define uSun F.sun.xyz\n"
        if f in("post","water"): M+="#undef uFogK\n#define uFogK F.fog.w\n"
        if n==2: M+="struct O_%s{float4 c [[color(0)]];float4 n [[color(1)]];};\n"%nm
        ret="O_"+nm if n==2 else "float4" if n==1 else "void"
        M+="fragment %s fs_%s(V_%s in [[stage_in]],constant FrameU& F [[buffer(0)]],constant float4& DU [[buffer(1)]]%s){SF_%s s{F,DU%s,in.POS%s,float4(0),float4(0)};s.main_();%s}\n"%(ret,nm,v,"".join(",%s %s [[texture(%d)]]"%(t,x,i) for i,(t,x) in enumerate(ps)),nm,"".join(","+x for t,x in ps),"".join(",in."+q for t,q in VAR[v]),"return {s.oC,s.oN};" if n==2 else "return s.oC;" if n==1 else "")
open(d+"rivers.metal","w").write(M); print("shaders written",len(M))
