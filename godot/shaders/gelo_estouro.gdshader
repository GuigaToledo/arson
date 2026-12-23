shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// estouro de gelo e neve: pó, cristais em estrela, lascas voando e flocos. origem = o ponto do golpe
uniform float escala = 1.0;
uniform bool estrela = true;   // cristais em estrela e floco grande
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	float solta = ease3(t / 0.35), some = 1.0 - clamp(t / 1.2, 0.0, 1.0);
	po(s, p, vec2(0.0), 0.08 + 0.14 * solta, 0.07 + 0.1 * solta, some * 0.65, 5.0);
	po(s, p, vec2(-0.11, 0.06) * solta, 0.04 + 0.08 * solta, 0.03 + 0.06 * solta, some * 0.55, 17.0);
	if (estrela) {
		float abre = ease3(t / 0.16), fica = 1.0 - smoothstep(0.45, 0.8, t);
		for (int i = 0; i < 7; i++) {
			float fi = float(i), an = fi * 0.8976 + hash(vec2(fi, 2.0)) * 0.3;
			vec2 e = vec2(cos(an), sin(an));
			float comp = (0.08 + 0.1 * hash(vec2(fi, 5.0))) * abre;
			cristal(s, p, e * (0.012 + 0.09 * t), e, comp, comp * 0.1, fica, fi * 4.0 + 40.0);
		}
		floco(s, p, vec2(0.0), 0.17, t * 0.5, vec2(1.0), ease3(t / 0.3), 1.0 - smoothstep(0.55, 1.1, t), 4.0);
	}
	for (int i = 0; i < 12; i++) {
		float fi = float(i), an = fi * 2.399 + hash(vec2(fi, 1.0)), v = 0.25 + 0.4 * hash(vec2(fi, 2.0));
		vec2 vel = vec2(cos(an) * v, sin(an) * v * 0.6 + 0.22 + 0.3 * hash(vec2(fi, 3.0)));
		vec2 o = vel * t + vec2(0.0, -0.75 * t * t);
		cristal(s, p, o, normalize(vel + vec2(0.0, -1.5 * t)), 0.04 + 0.05 * hash(vec2(fi, 4.0)), 0.007 + 0.008 * hash(vec2(fi, 5.0)), 1.0 - smoothstep(0.5, 1.0, t), fi);
		vec2 f = vec2(cos(an + 1.0), sin(an + 1.0) * 0.7) * (0.14 + 0.16 * hash(vec2(fi, 71.0))) * ease3(t / 0.45) + vec2(0.0, -0.13 * t * t);
		floco(s, p, f, 0.016 + 0.02 * hash(vec2(fi, 72.0)), t * 3.0 + fi, vec2(1.0), 1.0, 1.0 - smoothstep(0.5, 1.2, t), fi * 6.0);
	}
	soma(s, vec3(0.75, 0.94, 1.0) * exp(-length(p) * 9.0) * smoothstep(0.38, 0.12, length(p)) * (1.0 - clamp(t / 0.3, 0.0, 1.0)) * 1.4);
	COLOR = s * borda_quadro(UV);
}
