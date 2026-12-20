shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// leque de cristais brotando do chão. origem = base
uniform float alt = 0.2;
uniform float dur = 2.0;
uniform float semente = 5.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float forca = 1.0 - smoothstep(dur - 0.2, dur, t);
	touceira(s, p, vec2(0.0), alt, ease3(t / 0.3), forca, semente);
	float k = (t - 0.05) / 0.4;
	po(s, p, vec2(0.0, 0.015), alt * (0.35 + 0.4 * ease3(k)), alt * 0.2, clamp(1.0 - k, 0.0, 1.0) * 0.8, semente);
	COLOR = s * borda_quadro(UV);
}
