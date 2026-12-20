shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// Rajada Glacial: jorro de neve e gelo saindo do círculo. origem = boca
uniform vec2 rumo = vec2(1.0, 0.0);   // y para cima
uniform float comp = 0.7;
uniform float dur = 1.9;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 n = vec2(-rumo.y, rumo.x);
	float forca = (1.0 - smoothstep(dur - 0.5, dur, t)) * clamp(t * 8.0, 0.0, 1.0);
	vec2 ponta = rumo * comp * ease3(t / 0.7);
	vec4 s = vec4(0.0);
	rastro_neve(s, p, vec2(0.0), ponta, 0.018, 0.115, forca * 0.9);
	for (int i = 0; i < 12; i++) {
		float fi = float(i), k = fract(t * 1.5 + hash(vec2(fi, 2.0)));
		vec2 o = ponta * k + n * (hash(vec2(fi, 5.0)) - 0.5) * 0.4 * k;
		cristal(s, p, o, rumo, 0.05 + 0.06 * k, 0.006 + 0.008 * k, forca * (1.0 - k * k), fi + 80.0);
		float k2 = fract(t * 1.1 + hash(vec2(fi, 32.0)));
		vec2 o2 = ponta * k2 + n * (hash(vec2(fi, 35.0)) - 0.5) * 0.34 * k2;
		floco(s, p, o2, 0.018 + 0.038 * k2, t * 4.0 + fi, vec2(1.0, 0.8), 1.0, forca * (1.0 - k2 * k2 * k2), fi * 3.0);
	}
	po(s, p, ponta + vec2(0.0, -0.06), 0.11, 0.065, forca * 0.65, 41.0);
	COLOR = s * borda_quadro(UV);
}
