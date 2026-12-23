shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// luz saltando de um cristal para o outro
void fragment() {
	float y = UV.y * 5.0;
	vec4 s = vec4(0.0);
	soma(s, arcoiris(clamp(y * 0.45, -1.0, 1.0)) * exp(-abs(y) * 1.1) * 0.8 * smoothstep(5.0, 3.0, abs(y)));
	over(s, vec3(1.0), smoothstep(0.6, 0.12, abs(y)));
	COLOR = s * COLOR.a * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
}
