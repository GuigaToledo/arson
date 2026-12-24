// Chão do Rei do Abismo: portal de sangue em brasa, poça de magia negra e o talho que a espada deixa.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 0.0;       // 0 portal, 1 poça de magia negra, 2 talho em brasa
uniform float un = 234.0;       // pixels por unidade da prévia
uniform float raio = 0.3;
uniform float forca = 1.0;
uniform float racha = 0.0;
uniform float angulo = 0.0;
varying vec2 vp;
void vertex() { vp = VERTEX; }
float beira(vec2 q, float s) { float r = length(q); vec2 d = q / max(r, 0.0001); return r + (ns(d * 2.6 + s) - 0.5) * 0.34 + (ns(d * 8.0 + s * 3.0) - 0.5) * 0.17; }
void fragment() {
	vec2 q = vec2(vp.x, -vp.y * 2.0) / un;
	vec4 o = vec4(0.0);
	if (modo < 0.5) {
	float g = length(q), a = atan(q.y, q.x);
if(racha>0.0){ float al=0.0, br=0.0; for(int i=0;i<11;i++){ float f=float(i), an=f*0.5712+hash_n(vec2(f,3.0))*0.35, co=racha*(0.30+0.36*hash_n(vec2(f,7.0))); vec2 d=vec2(cos(an),sin(an)); float x=dot(q,d), y=dot(q,vec2(-d.y,d.x)); y+=(ns(vec2(x*13.0,f*9.0))-0.5)*0.090*smoothstep(0.0,0.2,x)+(ns(vec2(x*48.0,f*5.0))-0.5)*0.022; float w=0.0165*(1.0-x/max(co,0.01)); float m=step(0.0,x)*step(x,co); al=max(al,m*smoothstep(w,w*0.45,abs(y))); br=max(br,m*exp(-abs(y)*34.0)*(1.0-x/max(co,0.01))); }
    float pu=0.65+0.35*ns(vec2(g*14.0-TIME*3.0,a*3.0)); over(o, vec3(0.014,0.004,0.006)+mix(vec3(0.75,0.02,0.01),vec3(1.0,0.46,0.10),al*pu*forca)*forca*pu*1.25,al); o.rgb += vec3(0.75,0.06,0.015)*br*forca*0.42*pu; }

float r=raio;
  if(r>0.004){ float d=beira(q/r,4.0);
    float an=smoothstep(1.55,1.0,d); vec2 tq=q+vec2(ns(q*31.0),ns(q*31.0+7.0))*0.03; float torr=fbm(tq*30.0); vec3 terra=mix(vec3(0.022,0.016,0.018),vec3(0.20,0.13,0.115),smoothstep(0.25,0.75,torr)); float lad=torr-fbm((tq+vec2(-0.008,0.014))*30.0); terra*=clamp(1.0+lad*6.0,0.2,2.6);
    terra+=vec3(1.0,0.13,0.025)*forca*(0.50*smoothstep(1.22,1.0,d)+0.10*smoothstep(1.5,1.0,d)); over(o, terra,smoothstep(0.36,0.50,an*(0.50+1.0*fbm(q*15.0)))*step(1.0,d));
    if(d<1.03){ float cima=beira((q+vec2(0.0,r*0.68))/r,4.0), par=smoothstep(0.97,1.03,cima);
      // redemoinho: sangue espesso com veios de brasa girando para o fundo escuro
      vec2 e=q/r; float re=length(e), gi=2.4/(re+0.35)-TIME*0.95, cg=cos(gi), sg=sin(gi); vec2 w=mat2(vec2(cg,-sg),vec2(sg,cg))*e*3.1; float n=fbm(w+fbm(w*1.6+TIME*0.25)*1.9), n2=fbm(w*2.4-n*2.2); float ve=pow(smoothstep(0.42,0.80,n2+0.10*n),1.8);
      vec3 sa=mix(vec3(0.020,0.001,0.004),vec3(0.46,0.010,0.014),smoothstep(0.30,0.72,n)); sa=mix(sa,vec3(1.0,0.16,0.02),ve*0.95)+vec3(1.0,0.62,0.22)*pow(ve,4.0)*1.0; sa*=mix(0.10,1.15,smoothstep(0.06,0.75,re)); sa*=0.25+forca;
      float es=ns(vec2(q.x*60.0,(q.y*0.5)*150.0))*0.6+ns(vec2(q.x*24.0,(q.y*0.5)*250.0))*0.4, pr=clamp((cima-1.0)/0.38,0.0,1.0); vec3 pa=mix(vec3(0.018,0.010,0.012),vec3(0.13,0.080,0.070),es)*(0.3+0.7*pr)+vec3(1.0,0.11,0.02)*forca*(1.0-pr)*0.62;
      vec3 dn=mix(sa,pa,par); over(o, dn,smoothstep(1.03,0.985,d)); o.rgb += vec3(1.0,0.24,0.05)*forca*0.75*smoothstep(0.05,0.0,abs(d-0.985))*(0.35+0.65*ns(vec2(a*5.0,TIME*2.0))); } }

	} else if (modo < 1.5) {
if(raio>0.004){ vec2 e=q; float g=length(e), an=atan(e.y,e.x); vec2 u=vec2(cos(an),sin(an)); float bo=(fbm(u*2.3+3.0)-0.5)*0.62+(ns(u*7.0+TIME*0.35)-0.5)*0.30+(fbm(e*11.0-u*TIME*0.5)-0.5)*0.22, d=g/raio+bo; float m=smoothstep(1.0,0.90,d);
    float gi=1.6/(g/raio+0.5)-TIME*0.35, cg=cos(gi), sg=sin(gi); vec2 w=mat2(vec2(cg,-sg),vec2(sg,cg))*e*6.5; float n=fbm(w+fbm(w*1.4+TIME*0.3)*2.2), n2=fbm(w*1.9-n*2.6+TIME*0.2); float ve=pow(max(0.0,1.0-abs(n2-0.5)*5.5),5.0);
    vec3 c=mix(vec3(0.006,0.003,0.010),vec3(0.115,0.018,0.19),smoothstep(0.45,0.78,n))+mix(vec3(0.38,0.05,0.72),vec3(0.92,0.62,1.0),ve)*ve*forca*0.95; float f=exp(-abs(d-0.96)*17.0)*(0.35+0.9*ns(u*5.0-TIME*0.9)); c+=vec3(0.55,0.13,1.0)*f*forca*0.85; over(o, c,m*0.95*min(1.0,forca*2.0)); o.rgb += vec3(0.40,0.07,0.72)*exp(-max(0.0,d-0.94)*6.0)*(1.0-m)*forca*0.40; }

	} else {
vec2 z=q; float rr=length(z), aa=atan(z.y,z.x)-angulo; aa=abs(mod(aa+3.1416,6.2832)-3.1416); float w=0.016*(1.0-aa/1.05)*(0.5+ns(vec2(aa*14.0,angulo*3.0+2.0))), dd=abs(rr-0.42+(ns(vec2(aa*9.0,3.0))-0.5)*0.028); float m=smoothstep(w,w*0.35,dd)*step(aa,1.05); over(o, vec3(0.012,0.005,0.005)+mix(vec3(0.6,0.02,0.01),vec3(1.0,0.55,0.16),forca*forca)*forca*1.3,m); o.rgb += vec3(1.0,0.10,0.02)*exp(-dd*30.0)*smoothstep(1.05,0.4,aa)*forca*0.34; 
	}
	COLOR = o;
}
