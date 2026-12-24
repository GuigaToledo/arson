// Ossos, crânios, espinhos e lança das magias do Necromancer: recortes de uma folha em lotes.
// COLOR = (força, desfaz ou quanto o espinho saiu / 1,25, semente / 32, luz / 4 + 0,5).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec2 quadro = vec2(160.0);
uniform float espinho = 0.0;      // 1 = brota do chão: o que está abaixo da linha do buraco some
varying flat vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 f = mod(UV / TEXTURE_PIXEL_SIZE, quadro);
	float pb = par.g, ps = par.b * 32.0, pl = (par.a - 0.5) * 4.0, a = c.a;
	vec3 k = c.rgb * 1.12;
	if (espinho > 0.5) {
		float chao = 184.0 - 170.0 * (1.0 - pb * 1.25), dx = (f.x - 88.0) / 76.0;
		a *= smoothstep(1.5, -1.5, f.y - chao - 36.0 * sqrt(max(0.0, 1.0 - dx * dx)) - (ns(vec2(f.x * 0.13, ps)) - 0.5) * 6.0);
		float al = clamp((chao - f.y) / 180.0, 0.0, 1.0);
		k *= mix(0.38, 1.08, smoothstep(0.0, 0.45, al)); k += vec3(0.50, 0.14, 1.0) * pl * 0.22 * (1.0 - al);
	} else {
		float n = fbm(f * 0.05 + ps), cz = smoothstep(n - 0.10, n + 0.02, pb * 1.2 - 0.08);
		k += vec3(0.50, 0.14, 1.0) * pl * 0.12 + vec3(0.55, 0.16, 1.0) * smoothstep(0.09, 0.0, abs(n - pb * 1.2 + 0.08)) * step(0.01, pb);
		a *= 1.0 - cz;
	}
	COLOR = vec4(k * a, a) * par.r;
}
