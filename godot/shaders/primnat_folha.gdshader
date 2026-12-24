shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// folha de luz
uniform vec3 cor_ = vec3(0.55, 1.0, 0.35);
uniform float u_an = 0.0;
uniform float u_s = 0.0165;
uniform float u_f = 1.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	soma(s, cor_ * exp(-length(q) / u_s * 1.7) * 0.42 * smoothstep(4.0, 3.0, length(q) / u_s));
	q = rot(u_an) * q / u_s;
	q.y /= 0.4 + 0.6 * abs(cos(T * 5.0 + u_an));
	float m = 0.5 * (1.0 - q.x * q.x) - abs(q.y), px = 0.0022 / u_s;
	if (abs(q.x) < 1.0) over(s, mix(cor_, vec3(1.0), 0.45 + 0.4 * step(0.0, q.y)), smoothstep(-px, px, m) * (1.0 - 0.4 * smoothstep(0.09, 0.03, abs(q.y))));
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
