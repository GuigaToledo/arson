shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// cipós e flores correndo do mago até o fim do cone. origem = onde nascem; ate = fim (y para cima)
uniform vec2 ate = vec2(0.8, 0.3);
uniform float dur = 3.2;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float corre = ease(t / 1.0), some = 1.0 - smoothstep(dur - 0.8, dur, t);
	vec2 dir = normalize(ate), n = vec2(-dir.y, dir.x), ini = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float fi = float(i), f = (fi + 1.0) / 3.2;
		rachas(s, p, ate * f, (0.08 + 0.17 * f) * clamp((corre - f * 0.6) * 4.0, 0.0, 1.0), some, 30.0 + fi * 5.0);
	}
	canteiro(s, p, ate * 0.66, 0.34, ease(seg(0.6, 2.0)), some, 43.0);
	for (int i = 0; i < 4; i++) {
		float fi = float(i) - 1.5;
		raiz(s, p, ini + n * fi * 0.03, ate + n * fi * 0.17 + dir * 0.03, 0.038, ease(seg(0.05 + abs(fi) * 0.1, 1.3)), some, fi * 23.0 + 41.0);
	}
	for (int i = 0; i < 5; i++) {
		float fi = float(i) - 2.0;
		cipo(s, p, ini + n * fi * 0.015, ate + n * fi * 0.13 + dir * (0.06 - 0.02 * abs(fi)), 0.024 - 0.003 * abs(fi), 0.045, corre, some, 0.12 * mod(abs(fi), 2.0), fi * 6.0 + 13.0);
	}
	for (int i = 0; i < 6; i++) {
		float fi = float(i), f = 0.2 + 0.13 * fi;
		vec2 o = ate * f + n * (hash(vec2(fi, 2.0)) - 0.5) * 0.3 * f;
		espinho(s, p, o, normalize(vec2((hash(vec2(fi, 4.0)) - 0.5) * 0.8, 1.0)), (0.05 + 0.08 * f) * ease((t - 0.3 - fi * 0.1) / 0.2), 0.014, some, fi + 50.0);
		flor(s, p, o + vec2(0.045, -0.015), (0.016 + 0.016 * hash(vec2(fi, 6.0))) * ease((t - 1.0 - fi * 0.12) / 0.4), some, fi, mod(fi, 3.0));
	}
	COLOR = s * borda_quadro(UV);
}
