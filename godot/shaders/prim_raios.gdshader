shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// fachos de luz e clarão. origem = centro
uniform float u_f = 1.0;
uniform float u_comp = 0.5;
uniform float u_clarao = 0.0;
uniform float u_sem = 3.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float d = length(q);
	vec2 e = q / max(d, 0.001);
	float r = pow(noise(e * 4.5 + u_sem + t * 0.25), 5.0) * 2.6 + pow(noise(e * 11.0 - u_sem + t * 0.35), 7.0) * 1.8;
	r = r / (1.0 + r * 0.7);
	vec3 c = vec3(1.0, 0.66, 0.22) * r * exp(-d / u_comp) * u_f + vec3(1.0, 0.80, 0.45) * exp(-d * 4.0) * u_clarao;
	vec2 b = abs(UV - 0.5) * 2.0;
	COLOR = vec4(c * (1.0 - smoothstep(0.7, 1.0, length(b))), 0.0);
}
