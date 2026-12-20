shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// rastro queimado no chão por baixo da Corrente. origem = início; ate = fim da linha (unidades)
uniform vec2 ate = vec2(1.0, 0.0);
uniform float dur = 4.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = 1.0 - smoothstep(dur - 0.9, dur, t);
	rastroQueimado(s, p, vec2(0.0), ate, ease3(t / 0.3), max(t - 0.3, 0.0), f);
	vec2 d = normalize(ate), n = vec2(-d.y, d.x);
	for (int i = 0; i < 6; i++) {
		float fi = float(i), k = (fi + 0.6) / 6.2;
		chama(s, p, ate * k, 0.022 + 0.012 * hash(vec2(fi, 3.0)), 0.055 + 0.035 * hash(vec2(fi, 5.0)),
			step(k * 0.3, t) * f * (1.0 - smoothstep(1.1, 2.6, t - k * 0.3)) * 0.8, fi * 9.0);
	}
	COLOR = s * borda_quadro(UV);
}
