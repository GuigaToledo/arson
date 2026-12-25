shader_type canvas_item;
render_mode blend_add, unshaded;
// Luar que desce com a coruja: faixas frias e quebradas entre as nuvens, mais largas no chão. COLOR do vértice: força, idade.
#include "res://shaders/necro_comum.gdshaderinc"
varying vec4 v_c;
void vertex() { v_c = COLOR; }
void fragment() {
	float y = UV.y;
	float x = (UV.x * 2.0 - 1.0) / mix(0.42, 0.95, y);
	float r = ns(vec2(x * 3.4 + 5.0, y * 0.45 + v_c.g * 1.1)) * 0.65 + ns(vec2(x * 9.0 - 3.0, y * 0.8 - v_c.g * 1.6)) * 0.35;
	float bruma = fbm(vec2(x * 1.6, y * 3.0 - v_c.g * 2.0));
	float a = smoothstep(1.0, 0.15, abs(x) + (r - 0.5) * 0.55) * smoothstep(0.18, 0.95, r) * (0.55 + 0.75 * bruma);
	a *= smoothstep(0.0, 0.35, y) * smoothstep(1.0, 0.84, y + 0.10 * x * x);
	COLOR = vec4(vec3(0.42, 0.56, 0.86) * a * v_c.r * 0.27, 1.0);
}
