shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// Estilhaço de Gelo: floco girando na frente, miolo de pó, pontas de cristal e cauda de neve. origem = a cabeça
uniform vec2 dir = vec2(1.0, 0.0);   // y para cima
uniform float cauda = 0.3;           // comprimento atual da cauda
uniform float escala = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec2 n = vec2(-dir.y, dir.x);
	vec2 fim = -dir * cauda;
	float forma = ease3(t / 0.12);
	vec4 s = vec4(0.0);
	rastro_neve(s, p, fim, dir * 0.02, 0.012, 0.055 * forma, forma);
	for (int i = 0; i < 10; i++) {
		float fi = float(i), k = (fi + 0.5) / 10.0, fase = k * 11.0 - t * 17.0;
		floco(s, p, fim * k + n * sin(fase) * (0.028 + 0.065 * k) * forma, (0.032 - 0.02 * k) * forma, t * 8.0 + fi, vec2(1.0), 1.0, 1.0 - k * k, fi * 4.0);
	}
	for (int i = 0; i < 5; i++) {
		float fi = float(i) - 2.0;
		cristal(s, p, n * fi * 0.02, normalize(dir + n * fi * 0.32), (0.12 - 0.028 * abs(fi)) * forma, (0.017 - 0.003 * abs(fi)) * forma, 1.0, fi + 11.0);
	}
	po(s, p, -dir * 0.015, 0.065 * forma, 0.056 * forma, 0.95, 3.0);
	floco(s, p, dir * 0.015, 0.1 * forma, t * 7.0, vec2(1.0, 0.9), 1.0, 1.0, 7.0);
	soma(s, vec3(0.35, 0.7, 1.0) * exp(-length(p) * 11.0) * 0.4 * forma);
	COLOR = s * borda_quadro(UV);
}
