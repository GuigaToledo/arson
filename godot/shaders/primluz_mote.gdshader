shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// ponto de luz (número da peça 0) ou lasca de cinza de luz (1)
void fragment() {
	vec2 id;
	vec2 q = peca(UV, id) * 9.0;
	vec4 s = vec4(0.0);
	float d = length(q);
	if (id.x < 0.5) {
		soma(s, COLOR.rgb * exp(-d * 1.1) * 0.8 * smoothstep(9.0, 6.0, d));
		over(s, vec3(1.0), smoothstep(0.7, 0.2, d));
	} else {
		q *= 0.22;
		soma(s, vec3(0.75, 0.95, 1.0) * exp(-dot(q, q) * 1.6) * 0.30);
		over(s, COLOR.rgb, smoothstep(-0.15, 0.15, 1.0 - abs(q.x) - abs(q.y) * 1.6));
	}
	COLOR = s * COLOR.a;
}
