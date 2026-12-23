shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// vulto de luz correndo por baixo do chão, em curva. origem = ponto de partida, até u_b
uniform vec2 u_b = vec2(0.6, 0.0);
uniform float u_lado = 1.0;
uniform float u_k = 0.0;
uniform float u_f = 1.0;
vec2 caminho(float k) {
	vec2 n = normalize(vec2(-u_b.y * 2.0, u_b.x * 0.5) + vec2(0.0001));
	return u_b * k + n * u_lado * 0.115 * sin(3.1416 * k);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, g = noplano(p);
	vec4 s = vec4(0.0);
	float melhor = 9.0, onde = 0.0;
	for (int i = 0; i <= 16; i++) {
		float x = float(i) / 16.0;
		float w = length(noplano(p - caminho(x * u_k))) - (0.018 + 0.050 * x);
		if (w < melhor) { melhor = w; onde = x; }
	}
	if (melhor < 0.16 && u_k > 0.0) {
		float m = melhor + (fbm(g * 17.0 + vec2(-t * 2.0, t)) - 0.5) * 0.05, f = u_f * smoothstep(-0.02, 0.35, onde);
		soma(s, vec3(0.0, 0.38, 0.80) * exp(-max(m, 0.0) * 24.0) * 0.50 * f * smoothstep(0.16, 0.10, melhor));
		over(s, mix(vec3(0.01, 0.12, 0.34), agua(g * 11.0, 0.40, t * 2.0), 0.45), smoothstep(0.006, -0.006, m) * f);
		over(s, vec3(0.80, 0.95, 1.0), smoothstep(0.020, 0.0, abs(m + 0.006)) * smoothstep(0.45, 0.75, crista(g * 19.0 - t)) * f * 0.9);
		soma(s, vec3(0.45, 0.9, 1.0) * exp(-length(noplano(p - caminho(u_k))) * 17.0) * 0.9 * u_f);
	}
	COLOR = s * borda_quadro(UV);
}
