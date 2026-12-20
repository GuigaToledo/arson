shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// o alvo preso num grande prisma translúcido. origem = pés
uniform float alt = 0.36;
uniform float larg = 0.12;
uniform float dur = 2.6;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float sobe = ease3(t / 0.4);
	float forca = 1.0 - smoothstep(dur - 0.1, dur, t);
	cristal(s, p, vec2(0.0, -0.02), vec2(0.0, 1.0), alt * sobe, larg, 1.0, 5.0);
	s *= 0.45;
	cristal(s, p, vec2(-larg * 0.95, -0.024), normalize(vec2(-0.2, 1.0)), alt * 0.6 * sobe, larg * 0.34, 0.95, 12.0);
	cristal(s, p, vec2(larg * 0.95, -0.016), normalize(vec2(0.24, 1.0)), alt * 0.72 * sobe, larg * 0.3, 0.95, 27.0);
	COLOR = s * forca * borda_quadro(UV);
}
