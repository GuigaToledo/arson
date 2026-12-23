shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// a nuvem se desfaz em gominhos
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	for (int i = 0; i < 16; i++) {
		float fi = float(i), an = fi * 2.399, q = clamp((t - 0.018 * fi) / 1.1, 0.0, 1.0);
		if (q <= 0.0 || q >= 1.0) continue;
		vec2 o = vec2(cos(an) * 0.10 * sqrt((fi + 0.5) / 16.0) * (1.0 + 1.1 * q), sin(an) * 0.04 + 0.15 * q * (0.5 + hash(vec2(fi, 1.0))));
		gomo(s, p, o, (0.028 + 0.025 * hash(vec2(fi, 2.0))) * smoothstep(0.0, 0.06, q) * pow(1.0 - q, 0.8), 1.0);
	}
	COLOR = s;
}
