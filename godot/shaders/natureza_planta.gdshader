shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// a planta que cospe espinhos. origem = o pé dela; dir = para onde a goela aponta (y para cima)
uniform vec2 dir = vec2(0.9, 0.3);
uniform float cospe = 0.0;    // 1 no instante do cuspe
uniform float seca = 0.0;     // 0 viva .. 1 seca
uniform float some = 1.0;
uniform float semente = 11.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float cresce = ease(t / 0.8), se = semente, k_seca = ease(seca);
	vec2 pe = vec2(0.0);
	vec2 cab = vec2(0.012 * sin(t * 2.0 + se), 0.21 * cresce) + dir * (0.04 * cresce - 0.035 * cospe);
	cab = mix(cab, vec2(0.1, 0.035), k_seca);
	terra(s, p, pe, 0.1 * ease(t / 0.25), 1.0, se, 0.0);
	raiz(s, p, pe, vec2(-0.2, -0.055), 0.022, cresce, 1.0, se + 1.0);
	raiz(s, p, pe, vec2(0.19, -0.075), 0.022, cresce, 1.0, se + 2.0);
	raiz(s, p, pe, vec2(0.14, 0.085), 0.018, cresce, 1.0, se + 3.0);
	raiz(s, p, vec2(0.0, 0.005), cab, 0.042, 1.0, cresce, se + 4.0);
	cipo(s, p, vec2(-0.035, -0.01), cab + vec2(-0.04, -0.02), 0.012, 0.03 * (1.0 - k_seca), cresce, 1.0, 0.0, se + 5.0);
	cipo(s, p, vec2(0.04, -0.012), cab + vec2(0.025, -0.05), 0.01, 0.035 * (1.0 - k_seca), cresce, 1.0, 0.0, se + 6.0);
	float ang = atan(dir.y, dir.x) + 3.14159 + k_seca * 1.2;
	flor(s, p, cab - dir * 0.03, 0.085 * cresce * (1.0 - 0.3 * k_seca), 1.0, se * 3.0, 1.0);
	boca(s, p, cab, 0.062 * cresce, ang, mix(0.35 + 0.65 * cospe, 0.15, k_seca), 1.0);
	float lum = dot(s.rgb, vec3(0.3, 0.59, 0.11));
	s.rgb = mix(s.rgb, vec3(lum) * vec3(1.05, 0.86, 0.62) * (1.0 - 0.3 * k_seca), k_seca);
	s *= some;
	COLOR = s * borda_quadro(UV);
}
