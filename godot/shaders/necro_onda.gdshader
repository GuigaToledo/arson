// Onda no chão quando a sombra fica de pé: poeira e, por cima, luz violeta.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float anda = 0.0;
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(q), n = fbm(q / max(r, 0.001) * 3.0 + r * 4.0 - TIME), f = 1.0 - anda;
	float x = (r - (1.0 - f * f) * 0.86) * 7.0, m = exp(-x * x) * (0.25 + 1.1 * n) * f * smoothstep(1.0, 0.88, r);
	COLOR = vec4(vec3(0.13, 0.10, 0.10) * m + vec3(0.35, 0.13, 0.80) * m * 0.9, m * 0.8);
}
