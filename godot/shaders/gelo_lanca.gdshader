shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// lança da Nevasca: cai do céu, finca, levanta neve e deixa um cristal. origem = onde finca
uniform float tam = 0.3;
uniform float queda = 0.34;
uniform float dur = 2.0;
uniform float semente = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 dir = normalize(vec2(0.3, -1.0));
	vec4 s = vec4(0.0);
	float k = clamp(t / queda, 0.0, 1.0);
	if (k < 1.0) {
		vec2 ponta = -dir * (1.0 - k * k) * 1.1;
		rastro_neve(s, p, ponta - dir * tam * 2.4, ponta - dir * tam * 0.3, 0.008, 0.035, 0.75);
		cristal(s, p, ponta - dir * tam, dir, tam * 1.15, tam * 0.17, 1.0, semente);
	} else {
		float some = 1.0 - smoothstep(dur - 0.25, dur, t), dt = t - queda;
		cristal(s, p, vec2(-0.04, 0.11) * tam / 0.3, dir, tam * 0.62, tam * 0.15, some, semente);
		touceira(s, p, vec2(0.0), tam * 0.42, ease3(dt / 0.2), some, semente + 5.0);
		po(s, p, vec2(0.0, 0.025), 0.05 + 0.09 * clamp(dt, 0.0, 0.6), 0.03 + 0.05 * clamp(dt, 0.0, 0.6), (1.0 - clamp(dt / 0.6, 0.0, 1.0)) * 0.9, semente * 7.0);
		soma(s, vec3(0.7, 0.9, 1.0) * exp(-length(p) * 16.0) * (1.0 - clamp(dt / 0.25, 0.0, 1.0)) * 1.2);
	}
	COLOR = s * borda_quadro(UV);
}
