shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// brasas subindo devagar por uma área. origem = centro no chão
uniform float u_dur = 10.0;
uniform float u_vel = 0.16;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 g = (p + vec2(sin(t + p.y * 6.0) * 0.02, -t * u_vel)) * vec2(13.0, 11.0), id = floor(g), f = fract(g) - 0.5;
	float h = hash(id);
	vec3 c = vec3(0.0);
	if (h > 0.84) {
		f += vec2(hash(id + 2.0) - 0.5, hash(id + 5.0) - 0.5) * 0.6;
		float m = length(f);
		c = vec3(1.0, 0.58, 0.14) * (smoothstep(0.10, 0.03, m) + 0.30 * smoothstep(0.42, 0.0, m));
	}
	COLOR = vec4(c * (1.0 - smoothstep(0.5, 1.0, length(UV - 0.5) * 2.0)) * trecho(t, 0.0, 0.8) * (1.0 - trecho(t, u_dur - 0.8, u_dur)), 0.0);
}
