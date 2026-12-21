shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// marca incandescente no chão, que esfria. origem = onde o raio bateu
uniform float raio_m = 0.25;
uniform float dur = 3.0;
uniform float semente = 3.0;
uniform bool com_fogo = false;    // pequenas labaredas
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = 1.0 - smoothstep(dur - 0.8, dur, t);
	lichtenberg(s, p, vec2(0.0), raio_m * ease3(t / 0.2), f, semente, t);
	if (com_fogo) chama(s, p, vec2(0.0), 0.04, 0.1, f * (1.0 - smoothstep(0.8, 2.2, t)) * 0.85, semente * 7.0);
	COLOR = s * borda_quadro(UV);
}
