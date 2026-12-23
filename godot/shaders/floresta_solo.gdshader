shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
// chão da Floresta: selo, rachaduras, a onda de pedra com o anel verde e as fendas acesas. origem = centro
uniform float u_raio = 0.8;
uniform float u_onda = 0.85;      // a onda de pedra começa
uniform float u_racha0 = 1.25;
uniform float u_bum = 1.6;
uniform float u_fim = 4.6;
const vec3 VERDE = vec3(0.32, 1.0, 0.26);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(u_fim - 1.0, u_fim, t);
	circulo(s, p, vec2(0.0), DEITADO, u_raio * 0.74 * ease3(t / 0.35), clamp(t / 0.2, 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.85, t)));
	rachas(s, p, vec2(0.0), u_raio * 1.1 * ease3((t - 0.05) / 0.5), vive * 0.9, 7.0);
	vec2 q = p * vec2(1.0, 2.0);
	float R = u_raio * 1.5 * clamp((t - u_onda) / 0.5, 0.0, 1.0), bruto = length(q);
	if (R > 0.0) {
		float dq = bruto + (fbm(q * 7.0) - 0.5) * 0.14, m = smoothstep(0.04, -0.04, dq - min(R, u_raio * 1.2)) * vive * (1.0 - 0.75 * smoothstep(u_bum + 0.3, u_bum + 1.4, t));
		float tr = abs(noise(q * 9.0 + fbm(q * 14.0) * 1.3) - 0.5);
		vec3 pe = (vec3(0.17, 0.17, 0.165) + 0.16 * (fbm(q * 24.0) - 0.45)) * (1.0 - 0.65 * smoothstep(0.045, 0.01, tr));
		pe += VERDE * smoothstep(0.06, 0.0, tr) * 0.55 * smoothstep(u_racha0, u_racha0 + 0.2, t) * (1.0 - smoothstep(u_bum, u_bum + 0.8, t));
		over(s, pe, m * 0.88);
		float d = bruto - R + (fbm(q * 12.0) - 0.5) * 0.05;
		soma(s, VERDE * (smoothstep(0.035, 0.0, abs(d)) * 0.8 + exp(-abs(d) * 22.0) * 0.3) * (1.0 - smoothstep(u_onda + 0.42, u_onda + 0.55, t)));
	}
	float kb = (t - u_bum) / 0.6;
	if (kb > 0.0 && kb < 1.0) {
		float d = bruto - u_raio * 1.6 * ease3(kb) + (fbm(q * 12.0) - 0.5) * 0.05;
		soma(s, VERDE * (smoothstep(0.05, 0.0, abs(d)) * 0.8 + exp(-abs(d) * 22.0) * 0.3) * (1.0 - kb));
	}
	COLOR = s * borda_quadro(UV);
}
