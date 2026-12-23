shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso no chão: riscos de vento varrido, claridade e a sombra do dragão que mergulha
uniform float raio_ = 0.3;
uniform float u_f = 1.0;
uniform float u_luz = 0.0;
uniform float u_sombra = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float d = length(plano(p, vec2(0.0)));
	varrido(s, p, vec2(0.0), raio_, u_f, 5.0);
	soma(s, vec3(0.10, 0.26, 0.25) * exp(-d * 3.0) * smoothstep(1.02, 0.35, d) * u_luz);
	over(s, vec3(0.0, 0.02, 0.03), 0.6 * u_sombra * smoothstep(0.30, 0.05, length((p - vec2(0.017, -0.032)) * vec2(1.0, 2.0))));
	COLOR = s * borda_quadro(UV);
}
