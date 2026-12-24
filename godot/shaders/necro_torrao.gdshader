// Torrões de terra que as mãos jogam para cima. COLOR = (semente/32, luz, 0, força).
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
varying flat vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(q), s = par.r * 32.0, R = 0.62 + 0.34 * ns(q / max(r, 0.001) * 1.4 + s);
	vec2 n = q / R;
	float l = 0.45 + 0.55 * dot(normalize(vec3(n * 1.1, sqrt(max(0.05, 1.0 - dot(n, n))))), normalize(vec3(-0.5, 0.7, 0.6)));
	vec3 k = mix(vec3(0.045, 0.030, 0.026), vec3(0.30, 0.21, 0.16), l * (0.55 + 0.7 * ns(q * 4.0 + s))) + vec3(0.4, 0.12, 0.9) * par.g * smoothstep(0.0, -0.9, q.y) * 0.35;
	COLOR = vec4(k, smoothstep(R, R - 0.12, r) * par.a);
}
