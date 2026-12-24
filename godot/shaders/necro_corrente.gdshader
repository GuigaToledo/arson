// Correntes do Abismo: o elo 3D repetido ao longo da faixa. UV.x em elos, UV.y atravessado. COLOR = (força, clarão que passa, semente / 32).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
varying vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec4 c = textureLod(TEXTURE, vec2(fract(UV.x), UV.y), 0.0);
	float p = par.g, y = (UV.y - 0.5) * 3.4;
	vec3 k = c.rgb + vec3(0.10, 0.02, 0.22) * (0.20 + 0.30 * ns(vec2(UV.x * 1.4 - TIME * 3.0, par.b * 32.0))) + vec3(0.75, 0.42, 1.0) * p * 1.6;
	float ha = exp(-y * y) * p * 0.8 * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
	COLOR = vec4(k * c.a + vec3(0.42, 0.10, 0.95) * ha * (1.0 - c.a), c.a) * par.r;
}
