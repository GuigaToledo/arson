shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// clima em volta das magias de Água: modo 0 escurece em azul, 1 gotas riscando para fora, 2 chuva pesada
uniform float raio = 1.0;
uniform float dur = 2.0;
uniform int modo = 0;
float risco(vec2 p, float esc, float vel) {
	vec2 g = vec2((p.x + p.y * 0.28) * esc * 3.0, p.y * esc * 0.35 + t * vel);
	vec2 id = floor(g), f = fract(g) - 0.5;
	float h = hash(id);
	if (h < 0.72) return 0.0;
	f.x += (hash(id + 4.0) - 0.5) * 0.6;
	return smoothstep(0.1, 0.0, abs(f.x)) * smoothstep(0.5, 0.0, abs(f.y));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float forca = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(dur - 0.7, dur, t));
	vec2 q = vec2(p.x, p.y * (modo == 1 ? 1.0 : 1.6));
	float d = length(q) / raio;
	vec4 s = vec4(0.0);
	if (d < 1.0 && modo == 0) {
		over(s, vec3(0.004, 0.02, 0.08), 0.55 * (1.0 - smoothstep(0.25, 1.0, d)) * forca);
	} else if (d < 1.0 && modo == 2) {
		float c = risco(p, 11.0, 9.0) * 0.55 + risco(p + 3.7, 19.0, 13.0) * 0.35 + risco(p + 9.1, 31.0, 16.0) * 0.22;
		soma(s, vec3(0.45, 0.72, 0.95) * c * forca * (1.0 - smoothstep(0.6, 1.0, d)));
	} else if (d < 1.0) {
		float a = atan(q.y, q.x) / 6.2832, dd = length(q);
		for (int i = 0; i < 3; i++) {
			float fi = float(i), N = 50.0 + fi * 24.0;
			vec2 g = vec2(fract(a + dd * (0.06 + fi * 0.03)) * N, dd * (8.0 + fi * 4.0) - t * (4.0 + fi * 1.5));
			vec2 id = floor(g), f = fract(g) - 0.5;
			float h = hash(id + fi * 13.0);
			if (h > 0.88) {
				f.x += (hash(id + 2.0) - 0.5) * 0.6;
				soma(s, vec3(0.55, 0.85, 1.0) * smoothstep(0.32, 0.03, length(f * vec2(3.4, 0.75))) * forca * (1.0 - smoothstep(0.55, 1.0, d)) * smoothstep(0.04, 0.16, dd));
			}
		}
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
