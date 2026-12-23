shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// a esfera do caos estoura de vez: raios de todas as cores, folhas e clarão
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	for (int i = 0; i < 9; i++) {
		float j = float(i), an = j * 0.698 + 0.2;
		vec2 e = vec2(cos(an), sin(an) * 0.7);
		raioC(s, p, e * 0.05, e * (0.30 + 0.35 * hash(vec2(j, 8.0))), 0.0058, 0.18, 1.0 - clamp((t - 0.05) / 0.45, 0.0, 1.0), j * 13.0, matiz(j));
	}
	clarao(s, p, vec3(0.8, 0.6, 1.0), 5.5, (1.0 - clamp(t / 0.5, 0.0, 1.0)) * 0.9);
	estouroVento(s, p, vec2(0.0), t, 1.6, 9.0);
	COLOR = s * borda_quadro(UV);
}
