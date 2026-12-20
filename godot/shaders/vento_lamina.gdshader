shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Lâmina de Vento voando: meia-lua, dois ecos, jato e folhas. origem = a lâmina
uniform vec2 dir = vec2(1.0, 0.0);   // y para cima
uniform float cauda = 0.3;
uniform float escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	float forma = ease3(t / 0.15);
	vec4 s = vec4(0.0);
	corrente(s, p, -dir * cauda, vec2(0.0), 0.02, 0.09, forma * 0.9, 1.0);
	lamina(s, p, -dir * min(cauda, 0.16), dir, 0.1 * forma, 0.028, 1.5, 0.4, 9.0);
	lamina(s, p, -dir * min(cauda, 0.085), dir, 0.135 * forma, 0.04, 1.6, 0.65, 5.0);
	lamina(s, p, vec2(0.0), dir, 0.17 * forma, 0.062, 1.75, 1.0, 1.0);
	folhasSoltas(s, p, -dir * cauda, vec2(0.0), 0.14, forma * 0.9, 3.0);
	soma(s, vec3(0.6, 0.85, 0.75) * exp(-length(p) * 10.0) * 0.2 * forma);
	COLOR = s * borda_quadro(UV);
}
