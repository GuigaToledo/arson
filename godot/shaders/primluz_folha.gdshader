shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// folha solta: COLOR = cor
void fragment() {
	vec2 id;
	vec2 q = peca(UV, id) * 1.3;
	vec4 s = vec4(0.0);
	float n = q.y - 0.1 * q.x * q.x, m = 0.5 * (1.0 - q.x * q.x) * (1.0 - 0.25 * q.x) - abs(n);
	vec3 c = COLOR.rgb * (q.y < 0.0 ? 1.15 : 0.78);
	c += COLOR.rgb * 0.55 * smoothstep(0.09, 0.0, abs(n)) + COLOR.rgb * 0.30 * smoothstep(0.10, 0.0, abs(fract(q.x * 3.0 - abs(q.y) * 2.0) - 0.5));
	if (abs(q.x) < 1.0) over(s, c, smoothstep(-0.06, 0.06, m));
	over(s, COLOR.rgb * 0.7, smoothstep(0.06, 0.0, abs(q.y)) * step(1.0, q.x) * step(q.x, 1.28));
	COLOR = s * COLOR.a;
}
