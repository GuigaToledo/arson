shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// Tempestade: nuvem no alto e a cortina de raios verticais. origem = centro da área
uniform float dur = 6.0;
uniform float escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	float ativa = ease3(t / 0.8) * (1.0 - smoothstep(dur - 0.7, dur, t));
	nuvem(s, p, vec2(-0.05, 0.62), 0.9, 0.2, ativa);
	for (int i = 0; i < 4; i++) {
		float fi = float(i), passo = floor(t * 5.0 + fi * 0.55);
		float liga = ativa * step(0.22, hash(vec2(passo, fi + 2.0)));
		float x = -0.66 + fi * 0.42 + (hash(vec2(fi, passo)) - 0.5) * 0.3;
		vec2 topo = vec2(x, 0.59), pe = vec2(x + (hash(vec2(fi, passo + 5.0)) - 0.5) * 0.3, -0.05 + (hash(vec2(fi, passo + 9.0)) - 0.5) * 0.42);
		raioReal(s, p, topo, pe, 0.0036, 0.085, liga * 0.85, passo * 3.0 + fi * 11.0);
		estalo(s, p, pe, liga * 0.5);
		soma(s, vec3(0.55, 0.45, 1.0) * exp(-length((p - topo) * vec2(1.0, 2.2)) * 19.0) * liga * 0.6);
	}
	COLOR = s * borda_quadro(UV);
}
