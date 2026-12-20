shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// alvo atingido pegando fogo. origem = pés
uniform float escala = 1.0;
uniform float dur = 2.6;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	float f = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(dur - 0.8, dur, t));
	chama(s, p, vec2(-0.05, 0.02), 0.04, 0.13, f * 0.8, 3.0);
	chama(s, p, vec2(0.055, 0.09), 0.035, 0.14, f * 0.75, 11.0);
	chama(s, p, vec2(-0.035, 0.17), 0.038, 0.13, f * 0.7, 23.0);
	chama(s, p, vec2(0.015, 0.25), 0.042, 0.14, f * 0.72, 31.0);
	fagulhas(s, p, vec2(0.0, 0.05), 0.11, 0.5, f);
	soma(s, vec3(1.0, 0.3, 0.02) * exp(-length((p - vec2(0.0, 0.15)) * vec2(1.3, 1.0)) * 9.0) * 0.22 * f);
	COLOR = s * borda_quadro(UV);
}
