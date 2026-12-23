shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// buraco no peito, corrente única com raios vermelhos e o coração congelado. origem = peito do monstro
uniform sampler2D folha : filter_linear, repeat_disable;
uniform sampler2D elos : filter_linear, repeat_enable;
uniform vec2 u_h = vec2(-0.26, 0.10);   // coração
uniform float u_tam = 0.27;
uniform float u_n = 4.0;                // 0-4 batida, 5-8 partindo
uniform float u_sai = 1.0;
uniform float u_bat = 0.0;
uniform float u_bt = 1.0;               // 0..1 dentro da batida
uniform float u_qtd = 0.0;              // vida já roubada
uniform float u_bar = 0.02;             // barriga da corrente
uniform float u_e = 1.0;                // tamanho do monstro
uniform float u_liga = 1.0;             // corrente e buraco (some na explosão)
uniform float u_boom = -1.0;            // segundos desde a explosão
void raio(inout vec4 s, vec2 p, vec2 a, vec2 b, float barriga, float amp, float w, float f, float sem) {
	if (f <= 0.0) return;
	vec2 ab = b - a;
	float L = length(ab);
	if (L < 0.01) return;
	vec2 d = ab / L, v = p - a;
	float x = dot(v, d) / L;
	if (x < -0.02 || x > 1.02) return;
	float k = floor(t * 17.0 + sem * 3.0), y = dot(v, vec2(-d.y, d.x)) - barriga * 4.0 * x * (1.0 - x);
	float z = ((noise(vec2(x * L * 46.0 + sem * 7.0, k * 3.7)) - 0.5) * 2.0 + (noise(vec2(x * L * 120.0, k * 5.1 + sem)) - 0.5) * 0.9) * amp * smoothstep(0.0, 0.14, x) * smoothstep(1.0, 0.86, x);
	float m = abs(y - z), pis = 0.55 + 0.45 * step(0.25, hash_n(vec2(k, sem)));
	soma(s, SANGUE * exp(-m / w * 0.55) * 0.38 * f * pis);
	over(s, mix(SANGUE, vec3(1.0, 0.86, 0.84), smoothstep(w, 0.0, m)), smoothstep(w * 1.25, w * 0.35, m) * f * pis);
}
void corrente(inout vec4 s, vec2 p, vec2 b, float larg, float f) {
	float L = length(b);
	if (f <= 0.0 || L < 0.01) return;
	vec2 d = b / L, n = vec2(-d.y, d.x);
	float x = dot(p, d) / L;
	if (x < -0.03 || x > 1.02) return;
	float meio = u_bar * 4.0 * x * (1.0 - x), y = dot(p, n) - meio, inc = u_bar * 4.0 * (1.0 - 2.0 * x) / L;
	y /= sqrt(1.0 + inc * inc);
	if (abs(y) > larg * 1.4) return;
	float pt = smoothstep(1.01, 0.99, x), sm = abs(dot(p - vec2(0.012, -0.016), n) - meio);
	over(s, vec3(0.0), 0.35 * smoothstep(larg * 0.55, 0.0, sm) * f * pt);
	soma(s, mix(vec3(0.10, 0.34, 0.62), SANGUE, 0.45) * exp(-sm / larg * 2.6) * 0.30 * f * pt * smoothstep(1.4, 1.0, abs(y) / larg));
	if (abs(y) < larg * 0.49) {
		vec4 c = pre(textureLod(elos, vec2(fract(x * L / (larg * 4.0) + 0.15), 0.5 - y / larg), 0.0));
		por(s, vec4(min(c.rgb * 1.45, vec3(1.0)), c.a), f * pt);
	}
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	{
		vec2 w = p / u_e * vec2(1.0, 0.8);
		float r = length(w), n = (noise(p * 70.0) - 0.5) * 0.016, g = noise(vec2(atan(w.y, w.x) * 4.0, floor(t * 15.0)));
		over(s, vec3(0.004, 0.012, 0.035), smoothstep(0.030, 0.016, r + n) * u_liga);
		over(s, NEVE, smoothstep(0.007, 0.0, abs(r + n - 0.030)) * u_liga * 0.5);
		soma(s, SANGUE * exp(-r * 40.0) * u_liga * (0.20 + 0.7 * u_bat));
		soma(s, SANGUE * smoothstep(0.06 + 0.05 * g, 0.02, r) * pow(g, 3.0) * u_liga * u_bat * 1.2);
	}
	float cf = u_sai * u_liga;
	corrente(s, p, u_h + normalize(-u_h + vec2(0.0001)) * 0.037 * u_sai, 0.058, cf);
	if (cf > 0.0 && u_sai > 0.3) {
		vec2 fi = u_h * 0.94;
		float fo = cf * (0.55 + 0.45 * u_bat + 0.25 * u_qtd), x = smoothstep(0.0, 0.55, u_bt);
		raio(s, p, vec2(0.0), fi, u_bar, 0.034, 0.0021, fo, 1.0);
		raio(s, p, vec2(0.0), fi, u_bar, 0.042, 0.0016, fo * 0.8, 4.0);
		raio(s, p, vec2(0.0), fi, u_bar, 0.014, 0.0014, fo * u_bat, 7.0);
		vec2 pu = fi * x + normalize(vec2(-fi.y, fi.x) + vec2(0.0001)) * u_bar * 4.0 * x * (1.0 - x);
		clarao(s, p - pu, mix(SANGUE, vec3(1.0, 0.8, 0.75), 0.35), 55.0, 0.85 * step(u_bt, 0.6) * cf);
		for (int i = 0; i < 3; i++) {
			float f = float(i), k = floor(t * 11.0 + f * 5.0), an = hash_n(vec2(k, f)) * 6.283;
			raio(s, p, u_h, u_h + vec2(cos(an), sin(an)) * (0.085 + 0.03 * hash_n(vec2(k, f + 3.0))), 0.0, 0.018, 0.0016, step(0.45, hash_n(vec2(k, f + 9.0))) * (0.35 + 0.65 * u_bat) * cf, f + 11.0);
		}
	}
	float pre_boom = u_boom < 0.0 ? 1.0 : 0.0, luz = (0.28 + 0.55 * u_bat + 0.4 * u_qtd) * pre_boom * u_sai;
	clarao(s, p - u_h, mix(vec3(0.15, 0.5, 1.0), SANGUE, 0.5 + 0.4 * u_bat), 12.0, luz);
	float S = u_tam * (u_n > 4.5 ? 1.7 : 1.0), al = u_boom < 0.0 ? 1.0 : 1.0 - smoothstep(0.40, 0.62, u_boom);
	vec2 g = (p - u_h) / max(S, 0.001);
	if (al > 0.0 && u_sai > 0.02 && abs(g.x) < 0.5 && abs(g.y) < 0.5) {
		vec4 f = celula2(folha, vec2(g.x + 0.5, 0.5 - g.y), vec2(3.0), u_n, 8.0, 0.0);
		float ver = smoothstep(0.02, 0.35, f.r - f.b), vivo = 0.25 + 0.75 * u_qtd + 0.8 * u_bat;
		if (u_n > 4.5) f *= smoothstep(0.49, 0.40, max(abs(g.x), abs(g.y)) + (noise(g * 14.0) - 0.5) * 0.05);
		f.rgb *= 1.0 + 0.9 * ver * vivo;
		f.rgb += SANGUE * f.a * ver * 0.35 * vivo;
		por(s, f, al);
	}
	if (u_boom >= 0.0) clarao(s, p - u_h, vec3(0.75, 0.93, 1.0), 8.0, (1.0 - clamp(u_boom / 0.25, 0.0, 1.0)) * 1.5);
	COLOR = s * borda_quadro(UV);
}
