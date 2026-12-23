shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso: a cabeça do dragão bate no chão. chao = raios correndo pelo piso; senão, a coluna de vento
uniform bool chao = false;
uniform float u_r = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float urra = 1.0 - smoothstep(0.5, 1.1, t);
	vec2 o = vec2(0.017, -0.012);
	if (chao) {
		for (int i = 0; i < 9; i++) {
			float fi = float(i), q = floor(T * 12.0 + fi * 0.3), an = fi * 0.698 + 0.6 * (hash(vec2(q, fi)) - 0.5);
			vec2 e = vec2(cos(an), sin(an) * 0.5);
			raio(s, p, o, o + e * (0.25 + u_r * 0.62 * ease3(t / 0.5)), 0.0042, 0.11, urra * step(0.25, hash(vec2(q, fi + 5.0))), fi * 9.0 + q);
		}
	} else {
		for (int i = 0; i < 8; i++) {
			float fi = float(i), an = fi * 0.785 + 0.3, q = clamp(t / 0.55 - fi * 0.03, 0.0, 1.0);
			vec2 e = vec2(cos(an), sin(an) * 0.4);
			corrente(s, p, o + e * 0.05, o + e * (0.10 + 0.30 * q) + vec2(0.0, (0.30 + 0.40 * hash(vec2(fi, 3.0))) * ease3(q)), 0.03, 0.04, (1.0 - q) * 1.3, fi * 7.0);
		}
		for (int i = 0; i < 6; i++) {
			float fi = float(i), an = fi * 1.047 + 0.4;
			poeira(s, p, vec2(cos(an), sin(an) * 0.5) * (0.12 + 0.34 * ease3(t / 0.8)) + vec2(0.0, 0.03), 0.12, 0.055, (1.0 - smoothstep(0.6, 1.5, t)) * 0.6 * step(0.05, t), fi * 9.0);
		}
		estouroVento(s, p, vec2(0.0, 0.15), t, 2.0, 50.0);
		clarao(s, p - o, vec3(0.7, 1.0, 0.94), 4.6, (1.0 - clamp(t / 0.30, 0.0, 1.0)) * 1.25);
	}
	COLOR = s * borda_quadro(UV);
}
