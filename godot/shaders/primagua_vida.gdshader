shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// vida roubada: quatro fios de sangue claro da origem até u_b
uniform vec2 u_b = vec2(-0.6, 0.0);
void fio(inout vec4 s, vec2 p, vec2 a, float arco, float ini, float fim, float w, float f, float sem) {
	if (f <= 0.0 || fim <= ini) return;
	vec2 ab = u_b - a;
	float L = max(length(ab), 0.01);
	vec2 d = ab / L, v = p - a;
	float x = dot(v, d) / L;
	if (x < ini - 0.05 || x > fim + 0.06) return;
	float y = dot(v, vec2(-d.y, d.x)) - arco * 4.0 * x * (1.0 - x) - sin(x * 11.0 - t * 8.0 + sem) * 0.014 * sin(3.14 * clamp(x, 0.0, 1.0));
	float e = smoothstep(ini - 0.02, ini + 0.12, x) * smoothstep(fim + 0.03, fim - 0.03, x), ww = w * (0.35 + 0.9 * smoothstep(ini, fim, x));
	if (abs(y) > ww * 9.0) return;
	float m = fluxo(vec2(x * L * 16.0 - t * 8.0, y / ww * 0.8 + sem), vec2(-t, 0.0)), h = (1.0 - abs(y) / ww) + (m - 0.5) * 1.5;
	soma(s, vec3(1.0, 0.08, 0.16) * exp(-abs(y) / ww * 0.7) * 0.42 * e * f);
	vec3 c = mix(vec3(0.42, 0.0, 0.05), vec3(1.0, 0.13, 0.20), smoothstep(0.0, 0.5, h));
	over(s, mix(c, vec3(1.0, 0.72, 0.70), smoothstep(0.65, 1.1, h)), smoothstep(0.0, 0.18, h) * e * f);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float v = clamp(t / 0.88, 0.0, 1.0), a0 = clamp((t - 0.53) / 0.70, 0.0, 1.0), f = 1.0 - clamp((t - 1.08) / 0.2, 0.0, 1.0);
	const float arcos[4] = {0.100, 0.035, -0.045, 0.070};
	for (int i = 0; i < 4; i++) {
		float fi = float(i), at = 0.10 * fi, k = clamp((v - at) / (1.0 - at), 0.0, 1.0);
		fio(s, p, vec2(sin(fi * 2.0), cos(fi * 2.0)) * 0.02, arcos[i], a0 * a0 * (1.0 - at), k * k * (3.0 - 2.0 * k), i == 1 ? 0.015 : 0.0065, f, fi * 1.7);
	}
	COLOR = s * borda_quadro(UV);
}
