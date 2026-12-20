shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// escurece o ar em azul-violeta durante a magia. origem = centro
uniform float raio_c = 0.8;
uniform float dur = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float f = clamp(t / 0.3, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.6, dur, t));
	float d = length(p * vec2(1.0, 1.4)) / raio_c;
	vec4 s = vec4(0.0);
	over(s, vec3(0.02, 0.012, 0.09), smoothstep(1.0, 0.25, d) * f * 0.5);
	COLOR = s * borda_quadro(UV);
}
