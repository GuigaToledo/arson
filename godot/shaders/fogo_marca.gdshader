shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// Marca Ardente: símbolo gravado no peito do alvo, com o corte de luz no impacto
uniform float dur = 3.0;
uniform float corte_forca = 0.85;
float laminas(vec2 q, float alt_, float larg_, float onda) {
	float v = -9.0;
	for (int i = 0; i < 3; i++) {
		vec2 g = gira(float(i) * 2.094 + 0.5) * q;
		v = max(v, 1.0 - abs(g.x - 0.01 * sin(g.y * onda)) / (larg_ * max(1.0 - g.y / alt_, 0.0) + 0.001) - step(alt_, g.y) * 3.0 - step(g.y, 0.0) * 3.0);
	}
	return v;
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float d = length(p);
	vec4 s = vec4(0.0);
	float queima = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(dur - 0.5, dur, t));
	float pulso = pow(0.5 + 0.5 * sin(t * 6.28 / 0.8), 6.0);
	float n = fluxo(p * 26.0 + vec2(0.0, -t * 4.0), vec2(0.0, -t * 2.0));
	float corte = (1.0 - smoothstep(0.45, 0.8, t)) * corte_forca;
	if (corte > 0.0) {
		vec2 qc = p / max(ease3(t / 0.14), 0.05);
		float lam = -9.0;
		for (int i = 0; i < 3; i++) {
			vec2 g = gira(float(i) * 2.094 + 0.5) * qc;
			lam = max(lam, 1.0 - abs(g.x - 0.012 * sin(g.y * 60.0)) / (0.012 * (1.0 - g.y / 0.085) + 0.001) - step(0.085, g.y) * 3.0 - step(g.y, 0.0) * 3.0);
		}
		float mc = lam + (n - 0.5) * 0.9;
		// limitado à área em volta do alvo, para não cobrir o combate inteiro
		float area = 1.0 - smoothstep(0.2, 0.44, d);
		soma(s, vec3(1.0, 0.45, 0.02) * exp(-d * 6.0) * 0.5 * corte);
		over(s, cor(mc * 0.8 + 0.25), smoothstep(0.0, 0.1, mc) * corte * area);
	}
	float aro = 1.0 - abs(d - 0.065) / 0.012 + (n - 0.5) * 1.8;
	float m = max(aro, laminas(p, 0.072, 0.011, 70.0) + (n - 0.5) * 0.9);
	soma(s, vec3(1.0, 0.36, 0.0) * exp(-d * 17.0) * (0.45 + 0.7 * pulso) * queima);
	over(s, cor(m * 0.8 + 0.25 + pulso * 0.2), smoothstep(0.0, 0.1, m) * queima);
	soma(s, vec3(1.0, 0.9, 0.55) * exp(-d * 10.0) * (1.0 - clamp(t / 0.3, 0.0, 1.0)) * 1.3);
	COLOR = s * borda_quadro(UV);
}
