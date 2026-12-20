shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// fim do escudo: raios para todos os lados. origem = peito
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float e = ease3(t / 0.2), f = 1.0 - smoothstep(0.15, 0.7, t);
	estrelaRaios(s, p, vec2(0.0), 0.04, 0.3 + 0.45 * e, 19.0, 0.0055, f, floor(t * 16.0));
	estrelaRaios(s, p, vec2(0.0), 0.04, 0.2 + 0.35 * e, 13.0, 0.0035, f, floor(t * 16.0) + 9.0);
	faiscas(s, p, vec2(0.0), t, 1.4, 3.0);
	COLOR = s * borda_quadro(UV);
}
