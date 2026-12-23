shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// raízes que enlaçam o alvo: lado_ 0 = atrás, 1 = na frente. Origem nos pés
uniform sampler2D folha_ : filter_linear;
uniform float lado_ = 0.0;
uniform float u_s = 0.6;
uniform float u_g = 0.0;
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 c = celula(folha_, vec2(0.5, 0.78) + vec2(p.x, -p.y) / u_s, vec2(8.0, 2.0), min(7.0, floor(u_g * 8.0)) + 8.0 * lado_);
	c.rgb *= 1.05 + 0.25 * sin(T * 8.0 - p.y * 40.0);
	COLOR = c * u_f * step(0.001, u_g);
}
