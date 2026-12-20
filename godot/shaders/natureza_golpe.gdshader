shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// espinho cravando: lascas e o espinho preso. origem = o ponto do golpe
uniform vec2 dir = vec2(1.0, 0.0);
uniform float semente = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	espinho(s, p, -dir * 0.055, dir, 0.062, 0.014, 1.0 - smoothstep(0.8, 1.3, t), semente);
	estouroMata(s, p, vec2(0.0), t, 0.6, semente * 9.0);
	soma(s, vec3(0.85, 0.3, 0.15) * exp(-length(p) * 26.0) * (1.0 - clamp(t / 0.16, 0.0, 1.0)));
	COLOR = s * borda_quadro(UV);
}
