shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// Armadura de Gelo: arcos de cristais e flocos orbitando. origem = peito; frente = false atrás do personagem
uniform bool frente = false;
void arco(inout vec4 s, vec2 p, vec2 c, float R, float ini, float vao, float larg, float liga, float sem) {
	for (int i = 0; i < 9; i++) {
		float fi = float(i), k = fi / 9.0, an = ini + vao * k, g = 0.35 + 0.65 * sin(3.1416 * (k + 0.07));
		vec2 e = vec2(cos(an), sin(an) * 0.82);
		vec2 o = c + e * R * liga;
		float g2 = sin(3.1416 * (fi + 0.5) / 9.0);
		cristal(s, p, o, normalize(e), (0.03 + 0.045 * hash(vec2(fi, sem))) * g2 * liga, 0.009 * g2, liga, sem + fi);
		cristal(s, p, o, normalize(vec2(-sin(an), cos(an) * 0.82)), R * vao / 9.0 * 1.75, larg * 0.62 * g, liga, sem + fi * 2.0 + 40.0);
	}
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float liga = ease3(t / 0.6), R = 0.21, giro = sin(t * 1.3) * 0.16;
	vec4 s = vec4(0.0);
	if (frente) {
		arco(s, p, vec2(-0.015, 0.0), R, 2.55 - giro, 1.45, 0.03, liga, 11.0);
		arco(s, p, vec2(0.015, -0.01), R, -0.75 - giro, 1.35, 0.028, liga, 23.0);
	} else {
		arco(s, p, vec2(0.0, 0.04), R * 1.05, 0.75 + giro, 1.65, 0.026, liga, 2.0);
	}
	for (int i = 0; i < 5; i++) {
		float fi = float(i), an = fi * 1.2566 + t * 1.1;
		if ((sin(an) < 0.0) == frente)
			floco(s, p, vec2(cos(an) * 0.23, sin(an) * 0.08 + 0.03 * sin(t * 2.0 + fi) - 0.02), 0.042, t * 0.8 + fi, vec2(1.0, 0.85), liga, liga, fi * 7.0);
	}
	COLOR = s * borda_quadro(UV);
}
