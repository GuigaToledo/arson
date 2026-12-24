// Cauda da alma: fita que segue o voo. UV.x = 0 na cabeça e 1 na ponta, UV.y = 0..1 de lado a lado.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float forca = 1.0;
uniform float sem = 1.0;
void fragment() {
	float x = UV.x, y = UV.y * 2.0 - 1.0, n = fbm(vec2(x * 4.5 - TIME * 2.6 + sem, y * 1.5 + sem)), n2 = fbm(vec2(x * 9.0 - TIME * 4.5, y * 3.2 + sem * 2.0));
	float m = (1.0 - smoothstep(0.25, 1.0, abs(y) + (n2 - 0.5) * 0.9 * (0.3 + x))) * smoothstep(0.02, 0.55, n + 0.62 * (1.0 - x) - 0.32 * x) * pow(max(1.0 - x, 0.0), 0.8);
	float me = (1.0 - x) * (1.0 - smoothstep(0.0, 0.30, abs(y + (n - 0.5) * 1.5 * x)) + 0.55 * (1.0 - smoothstep(0.0, 0.16, abs(y - 0.45 + (n2 - 0.5) * 1.4))) + 0.45 * (1.0 - smoothstep(0.0, 0.16, abs(y + 0.5 + (n - 0.5) * 1.6))));
	COLOR = vec4(mix(vec3(0.10, 0.025, 0.30), vec3(0.46, 0.17, 0.98), clamp(n2 * 1.25, 0.0, 1.0)) * m * 1.05 + vec3(0.66, 0.42, 1.0) * me * m * 0.85, m * 0.50) * forca;
}
