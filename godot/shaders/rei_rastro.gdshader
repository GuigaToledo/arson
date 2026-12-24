// Rastro da espada do Rei. UV.x = idade (0 agora, 1 velho), UV.y = 0 por dentro e 1 na ponta.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float forca = 1.0;
void fragment() {
	float x=UV.x,y=UV.y; float n=fbm(vec2(x*2.4-TIME*2.4,y*9.0)), n2=fbm(vec2(x*7.0-TIME*4.0,y*22.0+4.0)); float ve=pow(max(0.0,1.0-x),1.25);
	float corpo=smoothstep(0.12+0.55*x,1.02,y+(n-0.5)*0.75)*ve, lin=smoothstep(0.52,0.80,n2)*smoothstep(0.15,0.9,y)*ve, fio=smoothstep(0.84-0.12*x,0.99,y+(n-0.5)*0.10)*smoothstep(1.0,0.975,y)*pow(max(0.0,1.0-x),1.3);
	vec3 k=mix(vec3(0.42,0.008,0.012),vec3(1.0,0.20,0.02),smoothstep(0.25,0.8,n*ve+corpo*0.35))*corpo*1.25+vec3(1.0,0.34,0.05)*lin*0.9+mix(vec3(1.0,0.90,0.66),vec3(1.0,0.10,0.015),smoothstep(0.0,0.45,x))*fio*1.5; float pt=smoothstep(0.0,0.10,x-0.05*(1.0-y)); COLOR=vec4(k,(corpo*0.45+fio*0.5*(1.0-x)*(1.0-x)))*forca*pt;
}
