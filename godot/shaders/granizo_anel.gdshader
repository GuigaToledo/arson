shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// anel de ar gelado no chão: abre (explosão) ou fecha (energia sugada). origem = centro
uniform float raio = 0.8;
uniform float dur = 0.6;
uniform bool fecha = false;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y * 2.0) / u;
	float k = clamp(t / dur, 0.0, 1.0);
	float R = raio * (fecha ? 1.0 - k * k : 0.1 + 0.9 * ease3(k)), forca = fecha ? k * 0.8 : 1.0 - k;
	float d = length(q) - R, n = noise(normalize(q + 0.0001) * 9.0 + t);
	vec4 s = vec4(0.0);
	over(s, vec3(0.75, 0.94, 1.0), smoothstep(0.03 * (0.5 + n), 0.0, abs(d)) * forca * 0.8);
	soma(s, vec3(0.1, 0.45, 0.9) * exp(-abs(d) * 22.0) * forca * 0.35);
	COLOR = s * borda_quadro(UV);
}
