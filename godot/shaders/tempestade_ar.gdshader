shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// ar da Lança da Tempestade: o vento se junta, o túnel fica no caminho e o anel abre no alvo. origem = boca
uniform vec2 rumo = vec2(1.0, 0.0);
uniform float alvo = 0.7;    // distância até o alvo
uniform float longe = 1.3;   // até onde o túnel vai
uniform float vai = 0.3;     // quando dispara
uniform float bate = 0.36;   // quando fura o alvo
uniform float dur = 1.4;
void aro(inout vec4 s, vec2 p, vec2 c, float R, float f, float sem) {
	if (f <= 0.0) return;
	float a = atan(rumo.y, rumo.x);
	fita(s, p, c, R * 0.32, R, a, t * 11.0 + sem, 5.4, 0.0045 + R * 0.035, f * 0.8, 0.0);
	fita(s, p, c + rumo * R * 0.1, R * 0.26, R * 0.8, a, t * 13.0 + sem + 3.0, 4.6, 0.003 + R * 0.025, f * 0.6, 0.0);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (t < vai) {
		float f = ease3(t / (vai * 0.6)), aperta = smoothstep(vai * 0.6, vai, t);
		vec2 meio = rumo * 0.13;
		for (int i = 0; i < 6; i++) {
			float an = float(i) * 1.047 + 0.4;
			vec2 e = vec2(cos(an), sin(an));
			corrente(s, p, meio + e * (0.34 - 0.12 * f), meio + e * 0.04, 0.045, 0.01, f * (1.0 - aperta) * 0.8, float(i) * 5.0);
		}
		for (int i = 0; i < 4; i++) {
			float k = fract(float(i) * 0.25 + t * 2.2), R = (0.04 + 0.1 * k) * (1.0 - 0.45 * aperta);
			fita(s, p, mix(rumo * 0.25, vec2(0.0), k), R * 0.34, R, atan(rumo.y, rumo.x), t * 15.0 + float(i) * 2.0, 4.0, 0.01, f * sin(3.1416 * k), 0.0);
		}
	} else {
		float d = t - vai, some = 1.0 - smoothstep(0.45, dur - vai, d);
		vec2 fim = rumo * longe * clamp(d / 0.1, 0.05, 1.0);
		corrente(s, p, vec2(0.0), fim, 0.025 + 0.03 * ease3(d), 0.04 + 0.05 * ease3(d), some, 2.0);
		corrente(s, p, vec2(0.0), fim, 0.045 + 0.05 * ease3(d), 0.08 + 0.07 * ease3(d), some * 0.6, 9.0);
		for (int i = 0; i < 6; i++) {
			float k = (float(i) + 0.4) / 6.0;
			aro(s, p, rumo * longe * k, (0.028 + 0.055 * ease3((d - k * 0.08) / 0.4)) * (1.0 - 0.25 * k), some * step(k * 0.08, d), float(i) * 2.3);
		}
		float b = t - bate;
		if (b > 0.0) {
			vec2 c = rumo * alvo;
			aro(s, p, c, 0.05 + 0.2 * ease3(b / 0.3), 1.0 - clamp(b / 0.45, 0.0, 1.0), 3.0);
			aro(s, p, c + rumo * 0.07, 0.04 + 0.12 * ease3(b / 0.25), 1.0 - clamp(b / 0.4, 0.0, 1.0), 1.0);
			estouroVento(s, p, c, b, 0.85, 3.0);
			soma(s, vec3(0.7, 0.9, 0.9) * exp(-length(p - c) * 14.0) * (1.0 - clamp(b / 0.16, 0.0, 1.0)) * smoothstep(0.3, 0.1, length(p - c)) * 0.9);
		}
	}
	COLOR = s * borda_quadro(UV);
}
