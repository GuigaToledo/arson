// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
// `t` é o tempo da cena inteira (T0 = primeira onda, TF = silêncio, X = explosão). As posições são em
// unidades da prévia, com o mago em PE e o rasgo do céu em CEN.
#include "res://shaders/raio_comum.gdshaderinc"
uniform float u_cl = 0.0;       // 0 Arcanista, 1 Druida, 2 Necromancer
uniform vec3 KA = vec3(1.0, 0.34, 0.05);
uniform vec3 KB = vec3(0.42, 0.56, 1.0);
uniform sampler2D cosmo : filter_linear, repeat_disable;
uniform sampler2D expl : filter_linear, repeat_disable;
#define CL u_cl
const float T0 = 1.3, TF = 7.3, X = 7.68, FIMC = 10.6;
const vec2 PE = vec2(0.0, -0.40), CEN = vec2(0.0, 0.47);
#define ns(q) noise(q)
float fb(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 6; i++) { v += a * noise(p); p = mat2(vec2(1.62, 1.18), vec2(-1.18, 1.62)) * p + 7.3; a *= 0.5; } return v; }
float fb3(vec2 p) { float v = 0.0, a = 0.56; for (int i = 0; i < 3; i++) { v += a * noise(p); p = mat2(vec2(1.62, 1.18), vec2(-1.18, 1.62)) * p + 7.3; a *= 0.5; } return v; }
float h1(float a, float b) { return hash_n(vec2(a * 1.37 + 0.7, b * 2.11 + 3.1)); }
float seg(float a, float b) { return clamp((T - a) / (b - a), 0.0, 1.0); }
vec3 ladoK(float x) { return mix(KA, KB, smoothstep(-0.12, 0.12, x)); }
// textura do cosmo: 3,2 x 2,0 unidades em volta do rasgo
vec2 uvC(vec2 p) { vec2 q = (p - CEN) / vec2(3.2, 2.0); return clamp(vec2(q.x + 0.5, 0.5 - q.y), 0.002, 0.998); }
float ondaN() { return T < T0 ? -1.0 : min(floor((T - T0) / 1.5), 3.0); }
float desdeOnda() { return T < T0 || T > TF ? 9.0 : (T - T0 >= 4.5 ? T - T0 - 4.5 : mod(T - T0, 1.5)); }
void por(inout vec4 col, vec4 f, float a) { col = vec4(col.rgb * (1.0 - f.a * a) + f.rgb * a, col.a * (1.0 - f.a * a) + f.a * a); }
const float EXW = 7.0, EXB = 1.35;
void rampa(float e,out vec3 a,out vec3 b,out vec3 c,out vec3 d,out vec3 f){
	f=vec3(1.,.99,.93);
	if(e<.5){
		a=vec3(.030,.014,.016);
		b=vec3(.34,.075,.030);
		c=vec3(1.,.24,.02);
		d=vec3(1.,.68,.16);
	}
	else if(e<1.5){
		a=vec3(.016,.018,.060);
		b=vec3(.13,.17,.50);
		c=vec3(.22,.40,1.);
		d=vec3(.60,.82,1.);
	}
	else if(e<2.5){
		a=vec3(.010,.050,.110);
		b=vec3(.13,.42,.66);
		c=vec3(.16,.72,1.);
		d=vec3(.66,.95,1.);
	}
	else if(e<3.5){
		a=vec3(.010,.036,.014);
		b=vec3(.10,.27,.055);
		c=vec3(.20,.72,.07);
		d=vec3(.62,.96,.20);
		f=vec3(.97,1.,.72);
	}
	else if(e<4.5){
		a=vec3(.030,.001,.006);
		b=vec3(.32,.010,.020);
		c=vec3(.90,.018,.030);
		d=vec3(1.,.20,.13);
		f=vec3(1.,.80,.70);
	}
	else {
		a=vec3(.012,.003,.026);
		b=vec3(.13,.055,.27);
		c=vec3(.36,.08,.86);
		d=vec3(.62,.30,1.);
		f=vec3(.93,.84,1.);
	}
}
vec3 tinta(float e,float v){
	vec3 a,b,c,d,f;
	rampa(e,a,b,c,d,f);
	vec3 z=mix(a,b,smoothstep(.0,.24,v));
	z=mix(z,c,smoothstep(.20,.48,v));
	z=mix(z,d,smoothstep(.46,.74,v));
	return mix(z,f,smoothstep(.74,1.05,v));
}
vec4 quadroE(vec2 uu,float n){
	n=clamp(n,0.,39.);
	return textureLod(expl,vec2(mod(n,8.)+uu.x,floor(n/8.)+1.-uu.y)/vec2(8.,5.),0.0);
}
vec4 fogoE(vec2 q,float n,float eA,float eB,float brilho){
	vec2 uu=vec2(q.x/EXW+.5,(q.y+EXB)/EXW*(512./416.));
	if(uu.x<.006||uu.x>.994||uu.y<.006||uu.y>.994) return vec4(0.);
	float f=floor(n);
	vec4 s=mix(quadroE(uu,f),quadroE(uu,f+1.),n-f);
	if(s.a<.004) return vec4(0.);
	s.rgb/=max(s.a,.004);
	float v=s.g*1.05*brilho+s.r*.46;
	float m=smoothstep(.30,.70,s.b);
	vec3 c=eA==eB?tinta(eA,v):mix(tinta(eA,v),tinta(eB,v),m);
	float bo=smoothstep(.0,.07,min(uu.x,1.-uu.x))*smoothstep(.0,.03,uu.y+.02)*smoothstep(.0,.26,1.-uu.y+(s.r-.5)*.12);
	return vec4(c,1.)*clamp(s.a*1.08,0.,1.)*bo;
}
