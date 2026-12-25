shader_type canvas_item;
// Poeira clara que as asas da coruja varrem do chão. COLOR do vértice: força, semente, idade.
#include "res://shaders/necro_comum.gdshaderinc"
varying vec4 v_c;
void vertex() { v_c = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float sem = v_c.g * 37.0;
	float n = fbm(p * 1.9 + sem + vec2(0.0, v_c.b * 0.9));
	float f = fbm(p * 5.2 - sem + n * 1.4);
	float d = length(p) + (n - 0.5) * 0.85;
	float a = smoothstep(0.88, 0.10, d) * (0.35 + 0.95 * f) * smoothstep(1.0, 0.80, length(p));
	a *= mix(1.0, smoothstep(0.30, 0.62, f + 0.25), v_c.b);
	vec3 c = mix(vec3(0.50, 0.50, 0.54), vec3(0.86, 0.85, 0.83), clamp(f * 1.1 - p.y * 0.30, 0.0, 1.0));
	COLOR = vec4(c, clamp(a * v_c.r, 0.0, 1.0));
}
