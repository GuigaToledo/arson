shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// sombra e brilho dourado da nuvem no chão, menores e mais fracos conforme ela sobe
uniform float u_z = 0.13;
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float d = length(p * vec2(1.0, 2.0)) + (noise(p * 30.0) - 0.5) * 0.03;
	soma(s, vec3(0.16, 0.10, 0.02) * exp(-d * 6.0) * smoothstep(0.34, 0.2, d));
	over(s, vec3(0.0), max(0.15, 0.55 - 1.2 * u_z) * smoothstep(0.135 + u_z * 0.2, 0.075, d));
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
