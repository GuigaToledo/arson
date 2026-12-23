shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Singularidade: tudo esmagado num ponto; o mundo escurece por um instante
uniform float u_sil = 0.0;
uniform float u_anel = 0.5;
uniform float u_af = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float r = length(p);
	over(s, vec3(0.03, 0.02, 0.06), 0.72 * u_sil);
	soma(s, VIO * exp(-abs(r - u_anel) * 38.0) * u_af * 0.7);
	soma(s, (vec3(1.0, 0.9, 1.0) * exp(-r * 70.0) + vec3(0.8, 0.6, 1.0) * exp(-abs(p.y) * 260.0) * exp(-abs(p.x) * 5.0) * 0.9) * u_sil);
	over(s, vec3(1.0), smoothstep(0.007, 0.003, r) * u_sil);
	COLOR = s * smoothstep(1.0, 0.55, length(UV * 2.0 - 1.0));
}
