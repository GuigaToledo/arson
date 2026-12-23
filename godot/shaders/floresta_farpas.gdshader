shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// farpas de madeira e espinhos arrancados no golpe, com clarão verde. origem = peito do alvo
uniform float u_forte = 1.0;
uniform float u_sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(0.6, 1.0, t);
	for (int i = 0; i < 14; i++) {
		float fi = float(i) + u_sem, an = float(i) * 2.399 + hash(vec2(fi, 1.0)), v = (0.3 + 0.5 * hash(vec2(fi, 2.0))) * u_forte, g = an + t * 11.0;
		vec2 o = vec2(cos(an) * v, sin(an) * v * 0.7 + (0.15 + 0.3 * hash(vec2(fi, 3.0))) * u_forte) * t + vec2(0.0, -1.1 * t * t * u_forte);
		espinho(s, p, o, vec2(cos(g), sin(g)), 0.03 + 0.03 * hash(vec2(fi, 5.0)), 0.006, vive, fi);
	}
	float dl = length(p);
	soma(s, vec3(0.95, 1.0, 0.7) * exp(-dl * 16.0) * (1.0 - clamp(t / 0.14, 0.0, 1.0)) * 1.3 + vec3(0.35, 0.8, 0.2) * exp(-dl * 8.0) * (1.0 - clamp(t / 0.4, 0.0, 1.0)) * 0.5);
	COLOR = s * borda_quadro(UV);
}
