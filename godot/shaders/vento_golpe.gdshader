shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// golpe de vento: anel estourando, dois cortes cruzados, poeira e folhas. origem = o ponto do golpe
uniform vec2 dir = vec2(1.0, 0.0);   // y para cima
uniform float escala = 1.0;
uniform bool cortes = true;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	choque(s, p, -dir * 0.03, dir, 0.09 + 0.19 * ease3(t / 0.3), 1.0 - clamp(t / 0.55, 0.0, 1.0), 4.0);
	lascas(s, p, vec2(0.0, -0.17), 0.16, 0.14 * ease3(t / 0.3), 1.0 - clamp(t / 0.9, 0.0, 1.0), 3.0);
	if (cortes) {
		lamina(s, p, vec2(0.02, 0.0), normalize(vec2(0.9, 0.45)), 0.22 * (0.6 + 0.4 * ease3(t / 0.1)), 0.062, 1.35, 1.0 - smoothstep(0.15, 0.55, t), 21.0);
		lamina(s, p, vec2(-0.01, 0.01), normalize(vec2(0.55, -0.83)), 0.21 * (0.6 + 0.4 * ease3((t - 0.07) / 0.1)), 0.054, 1.3, step(0.07, t) * (1.0 - smoothstep(0.25, 0.65, t)), 33.0);
	}
	corrente(s, p, -dir * 0.05, dir * (0.2 + 0.3 * ease3(t / 0.3)), 0.05, 0.2, (1.0 - smoothstep(0.1, 0.75, t)) * 0.8, 4.0);
	poeira(s, p, vec2(0.0, -0.15), 0.1 + 0.18 * ease3(t / 0.4), 0.05 + 0.06 * ease3(t / 0.4), (1.0 - clamp(t / 1.1, 0.0, 1.0)) * 0.9, 3.0);
	estouroVento(s, p, vec2(0.0), t, 1.1, 7.0);
	soma(s, vec3(0.85, 0.95, 0.9) * exp(-length(p) * 11.0) * (1.0 - clamp(t / 0.22, 0.0, 1.0)) * 0.8);
	COLOR = s * borda_quadro(UV);
}
