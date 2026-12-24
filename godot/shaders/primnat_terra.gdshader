shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// terra levantada: nuvem de poeira marrom
uniform vec2 u_r = vec2(0.1, 0.07);
uniform float u_f = 1.0;
uniform float sem = 0.0;
uniform vec3 cor_ = vec3(0.0);
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u / u_r;
	float d = length(q);
	vec4 s = vec4(0.0);
	if (d < 1.9 && u_f > 0.0) {
		vec2 w = vec2(fbm(q * 2.0 + sem - T * 0.9), fbm(q * 2.0 + sem + 5.0 + T * 0.4)) - 0.5;
		float n = fbm(q * 2.6 + w * 3.0 + sem), l = fbm(q * 2.6 + w * 3.0 + sem + vec2(0.12, -0.18)), h = 1.0 - d + (n - 0.5) * 2.2;
		over(s, mix(vec3(0.10, 0.075, 0.055), vec3(0.50, 0.40, 0.29), clamp(0.5 + (n - l) * 3.5 + q.y * 0.3, 0.0, 1.0)) + cor_, smoothstep(-0.1, 0.8, h) * smoothstep(1.9, 1.4, d) * u_f * 0.8);
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
