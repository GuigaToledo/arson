shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// raio caindo do céu sobre um ponto. origem = onde bate
uniform float largura = 0.0085;
uniform float desvio = 0.0;
uniform float semente = 1.0;
uniform float altura = 1.05;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = 1.0 - smoothstep(0.2, 0.55, t);
	vec2 topo = vec2(desvio, altura);
	raioReal(s, p, topo, vec2(0.0), largura, 0.13, f, semente * 7.0 + 1.0 + floor(t * 9.0) * 0.01);
	estalo(s, p, vec2(0.0), f);
	faiscas(s, p, vec2(0.0, 0.02), t, 0.9, semente * 3.0);
	COLOR = s * borda_quadro(UV);
}
