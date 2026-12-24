// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
// rastro da lança de vidro: vai de u_o até u_b (unidades, a partir do mago)
uniform vec2 u_o;
uniform vec2 u_b;
uniform float u_ini = 0.0;
uniform float u_e = 0.0;
uniform float u_s = 1.0;
vec2 pontoL(vec2 a,vec2 b,float uu){
	vec2 m=vec2(mix(a.x,b.x,.30),a.y+.06);
	return mix(mix(a,m,uu),mix(m,b,uu),uu*uu);
}
void cauda(inout vec4 col,vec2 p,vec2 h,vec2 dv,float L,float w,float e,vec3 k,float s){
	vec2 q=p-h;
	float x=-dot(q,dv), y=dot(q,vec2(-dv.y,dv.x));
	if(x<-w*2.||x>L||abs(y)>w*4.5) return;
	float uu=clamp(x/L,0.,1.);
	bool r=e>.5&&e<1.5;
	float n=fb3(vec2(x*9.+T*14.,y*20.+s)), n2=ns(vec2(x*34.+T*30.,y*52.+s));
	float la=w*pow(1.-uu,.8)*smoothstep(-w*1.4,w*.4,x);
	float hh=(la-abs(y+(n-.5)*.11*uu))/w+(n2-.5)*.7*smoothstep(0.,.3,uu);
	col.rgb+=k*exp(-abs(y)/w*1.25)*(1.-uu)*(1.-uu)*.42*smoothstep(-w*2.,0.,x)*smoothstep(4.5,3.,abs(y)/w);
	vec3 z=mix(k*.6,k,smoothstep(.0,.3,hh));
	z=mix(z,mix(k,vec3(1.),.8),smoothstep(.35,.8,hh));
	over(col,z,smoothstep(0.,.12,hh)*(1.-uu*.5)*(r?.55:.95));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 col = vec4(0.0);
	float v = (T - u_ini) / 0.46;
	if (v > 0.0 && v < 1.0) {
		vec2 h = pontoL(u_o, u_b, v), g = pontoL(u_o, u_b, max(0.0, v - 0.03));
		cauda(col, p, h, normalize(h - g + vec2(0.0, -1e-4)), 0.42 * smoothstep(0.0, 0.4, v) + 0.03, 0.030, u_e, mod(u_e, 2.0) < 0.5 ? KA : KB, u_s);
	}
	COLOR = col;
	COLOR *= borda_fina(UV);
}
