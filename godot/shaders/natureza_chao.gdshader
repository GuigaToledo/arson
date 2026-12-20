shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// o chão rompido: rachaduras com brasa, a cova e o emaranhado de raízes. origem = centro
uniform float raio = 0.4;
uniform float dur = 3.0;
uniform bool cova = true;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float some = 1.0 - smoothstep(dur - 0.9, dur, t);
	rachas(s, p, vec2(0.0), raio * 1.05 * ease(t / 0.4), some, 11.0);
	if (cova) terra(s, p, vec2(0.0), raio * 0.42 * ease(t / 0.35), some, 3.0, 0.0);
	feixe(s, p, vec2(0.0), vec2(raio * 0.08, raio * 0.04), vec2(raio * 1.2, raio * 0.55), 7.0, 0.04, 0.0, 0.05, 0.05, 0.8, some, 0.15, 0.0);
	COLOR = s * borda_quadro(UV);
}
