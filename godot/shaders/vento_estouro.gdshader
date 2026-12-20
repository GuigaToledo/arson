shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Rajada: o ar estoura de baixo para cima com arcos rasgando o chão. origem = centro no chão
uniform bool frente = false;
uniform float forca = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	int n = frente ? 5 : 4;
	for (int i = 0; i < 5; i++) {
		if (i >= n) break;
		float fi = float(i);
		float an = frente ? 3.35 + fi * 0.68 : 0.4 + fi * 0.78;
		float sai = ease3((t - fi * 0.035) / 0.22), d = 0.1 + 0.22 * ease3(t / 0.6);
		vec2 e = vec2(cos(an), sin(an) * 0.55);
		corrente(s, p, vec2(0.0, 0.08), vec2(0.0, 0.08) + e * (0.2 + 0.34 * ease3(t / 0.35)), 0.02, 0.11, (1.0 - smoothstep(0.4, 1.3, t)) * 0.8, fi * 7.0);
		lamina(s, p, e * d + vec2(0.0, 0.095 * sai), normalize(vec2(e.x, e.y + 0.4)), 0.14 * (0.4 + 0.6 * sai), 0.05, 1.35, sai * (1.0 - smoothstep(0.55, 1.3, t)), fi * 29.0 + (frente ? 7.0 : 0.0));
	}
	for (int i = 0; i < 3; i++) {
		float fi = float(i), an = fi * 2.094 + (frente ? 4.0 : 0.9), d = 0.08 + 0.26 * ease3(t / 0.5);
		poeira(s, p, vec2(cos(an), sin(an) * 0.5) * d, 0.08 + 0.06 * ease3(t / 0.7), 0.04 + 0.03 * ease3(t / 0.7), (1.0 - clamp(t / 1.6, 0.0, 1.0)) * 0.85, fi * 11.0);
	}
	if (frente) {
		lascas(s, p, vec2(0.0), 0.4, 0.2 * ease3(t / 0.3), 1.0 - clamp(t / 1.3, 0.0, 1.0), 9.0);
		estouroVento(s, p, vec2(0.0, 0.1), t, 1.25, 3.0);
		soma(s, vec3(0.85, 0.95, 0.9) * exp(-length(p - vec2(0.0, 0.12)) * 7.0) * (1.0 - clamp(t / 0.25, 0.0, 1.0)) * 0.8);
	}
	COLOR = s * forca * borda_quadro(UV);
}
