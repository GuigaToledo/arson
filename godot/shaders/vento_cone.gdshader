shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Vendaval: túnel de anéis e espiral até o fim do cone. origem = boca; so_longe = só o último anel (atrás dos alvos)
uniform vec2 rumo = vec2(1.0, 0.0);   // y para cima
uniform float comp = 0.8;
uniform float dur = 2.6;
uniform bool so_longe = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 n = vec2(-rumo.y, rumo.x);
	float sai = ease3(t / 0.55), ativo = clamp(t * 6.0, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.7, dur, t));
	float ang = atan(rumo.y, rumo.x);
	vec4 s = vec4(0.0);
	if (so_longe) {
		float nasce = ease3((sai - 0.752) * 5.0), bate = 1.0 + 0.09 * sin(t * 19.0 - 8.0);
		choque(s, p, rumo * comp * 0.8648, rumo, 0.236 * (0.45 + 0.55 * nasce) * bate, ativo * nasce, 28.0 + floor(t * 12.0) * 3.0);
	} else {
		vec2 ponta = rumo * comp * sai;
		corrente(s, p, vec2(0.0), ponta + n * 0.11, 0.02, 0.14, ativo * 0.8, 2.0);
		corrente(s, p, vec2(0.0), ponta - n * 0.1, 0.02, 0.13, ativo * 0.8, 13.0);
		corrente(s, p, vec2(0.0), ponta, 0.03, 0.19, ativo, 27.0);
		for (int i = 0; i < 4; i++) {
			float fi = float(i), k = 0.14 + 0.2 * fi, nasce = ease3((sai - k * 0.8) * 5.0);
			float bate = 1.0 + 0.09 * sin(t * 19.0 - fi * 2.0);
			choque(s, p, rumo * comp * k * 0.92, rumo, (0.06 + 0.044 * fi) * (0.45 + 0.55 * nasce) * bate, ativo * nasce, fi * 7.0 + floor(t * 12.0) * 3.0);
		}
		for (int i = 0; i < 7; i++) {
			float fi = float(i), k = fract(t * 1.25 + fi / 7.0);
			if (k < sai) fita(s, p, rumo * comp * k, 0.022 + 0.035 * k, 0.05 + 0.15 * k, ang, t * 14.0 + fi * 2.3, 4.8, 0.011 + 0.012 * k, ativo * smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.8, k), 0.0);
		}
		folhasSoltas(s, p, vec2(0.0), ponta, 0.34, ativo, 11.0);
	}
	COLOR = s * borda_quadro(UV);
}
