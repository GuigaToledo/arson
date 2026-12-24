shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// luz colorida dos cristais dançando no chão
uniform float u_ac = 0.0;
uniform float u_f = 0.0;
void fragment() {
	vec2 g = plano(vec2(vp.x, -vp.y) / u);
	float d = length(g), a = atan(g.y, g.x);
	vec2 e = g / max(d, 0.001);
	float n = noise(e * 4.5 + vec2(t * 0.8, d * 3.0)) * noise(e * 9.0 + vec2(d * 4.0, -t * 0.7));
	COLOR = vec4(tom(fract(a / 6.2832 - t * 0.14), 0.7) * n * (0.10 + 0.55 * u_ac) * smoothstep(0.75, 0.15, d) * smoothstep(0.05, 0.22, d) * u_f, 0.0);
	COLOR *= borda_fina(UV);
}
