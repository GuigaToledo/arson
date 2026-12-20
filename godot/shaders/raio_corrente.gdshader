shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// Corrente Elétrica: feixe grosso com fios soltos. origem = boca; ponta = fim da linha (unidades)
uniform vec2 ponta = vec2(1.0, 0.0);
uniform float dur = 2.2;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float ativo = clamp(t * 12.0, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.6, dur, t));
	float sai = ease3(t / 0.3);
	vec2 fim = ponta * sai, dir = normalize(ponta), n = vec2(-dir.y, dir.x);
	descarga(s, p, vec2(0.0), fim, 0.017, 0.05, ativo, floor(t * 16.0) * 3.0 + 2.0);
	raio(s, p, vec2(0.0), fim, 0.0065, 0.13, ativo, 7.0);
	raio(s, p, vec2(0.0), fim + n * 0.07, 0.0042, 0.2, ativo * 0.85, 101.0);
	raio(s, p, vec2(0.0), fim - n * 0.08, 0.0042, 0.19, ativo * 0.85, 131.0);
	descarga(s, p, vec2(0.0), fim, 0.0035, 0.2, ativo * 0.75, floor(t * 16.0) * 9.0 + 31.0);
	descarga(s, p, vec2(0.0), fim, 0.0028, 0.27, ativo * 0.7, floor(t * 16.0) * 13.0 + 77.0);
	for (int i = 0; i < 4; i++) {
		float fi = float(i), k = (fi + 0.6) / 4.6 * sai;
		vec2 o = ponta * k;
		float lado = i % 2 == 0 ? 1.0 : -1.0;
		descarga(s, p, o, o + n * lado * (0.1 + 0.1 * hash(vec2(fi, floor(t * 9.0)))) + dir * 0.06, 0.003, 0.05, ativo * step(0.3, hash(vec2(fi, floor(t * 9.0) + 3.0))), fi * 41.0 + floor(t * 9.0));
	}
	plasma(s, p, vec2(0.0), 0.04, ativo, 1.0);
	plasma(s, p, fim, 0.03, ativo, 9.0);
	COLOR = s * borda_quadro(UV);
}
