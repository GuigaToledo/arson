shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// chão varrido em espiral. origem = centro
uniform float raio = 0.3;
uniform float dur = 2.0;
uniform float giro = 7.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float forca = clamp(t / 0.3, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.7, dur, t));
	vec4 s = vec4(0.0);
	varrido(s, p, vec2(0.0), raio * (0.7 + 0.3 * ease3(t / 0.45)), forca, giro);
	COLOR = s * borda_quadro(UV);
}
