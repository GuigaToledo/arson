// Peças das magias do Necromancer dos níveis 72 a 120 e primordiais, nos mesmos lotes de rei_peca.gdshader:
// COLOR = (força, avanço, semente / 32, luz / 4 + 0,5). modo: 32 raio do Olho (de cima para baixo), 33 redemoinho no chão (luz negativa =
// violeta), 34 nuvem negra do céu, 35 rastro da foice no chão (semente = ângulo da ponta / TAU * 32), 36 bafo de podridão, 37 borda de cratera acesa.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 32.0;
varying flat vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float pa = par.r, pb = par.g, ps = par.b * 32.0, pl = (par.a - 0.5) * 4.0;
	vec4 o = vec4(0.0);
	if (modo < 32.5) {
		// miolo branco, sangue em volta e fiapos negros que descem torcidos
		float y = 1.0 - (q.y * 0.5 + 0.5), lg = mix(0.24, 0.42, y) * (0.92 + 0.08 * sin(TIME * 34.0));
		float n = fbm(vec2(q.x * 3.0 + ps, y * 5.0 - TIME * 9.0)), n2 = fbm(vec2(q.x * 7.0 - ps, y * 11.0 - TIME * 15.0));
		float x = q.x + (ns(vec2(y * 6.0 - TIME * 7.0, ps)) - 0.5) * 0.16, d = abs(x) / lg;
		float mi = smoothstep(0.42, 0.0, d + (n - 0.5) * 0.25), co = smoothstep(1.05, 0.25, d + (n - 0.5) * 0.9), hl = exp(-abs(x) * 5.5) * smoothstep(1.0, 0.6, abs(q.x));
		float to = abs(q.x - 0.34 * sin(y * 13.0 - TIME * 11.0 + ps)), t2 = abs(q.x + 0.34 * sin(y * 11.0 - TIME * 9.0));
		float ne = max(smoothstep(0.13, 0.03, to), smoothstep(0.13, 0.03, t2)) * smoothstep(0.2, 0.6, n2);
		vec3 k = vec3(0.92, 0.030, 0.020) * co * (0.35 + 1.1 * n) + vec3(1.0, 0.34, 0.08) * mi + vec3(1.0, 0.90, 0.72) * mi * mi + vec3(0.85, 0.05, 0.03) * hl * 0.42;
		float al = co * 0.35; k = mix(k, vec3(0.030, 0.004, 0.030), ne * 0.85); al = max(al, ne * 0.85);
		float bo = smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.95, y);
		o = vec4(k, al) * bo * pa;
	} else if (modo < 33.5) {
		float r = length(q), a = atan(q.y, q.x), gi = a + log(max(r, 0.02)) * 2.6 + TIME * 2.4;
		float n = fbm(vec2(cos(gi), sin(gi)) * 1.6 + r * 2.0 + ps), n2 = fbm(vec2(cos(gi * 2.0), sin(gi * 2.0)) * 2.2 + r * 5.0 - ps);
		float br = pow(0.5 + 0.5 * sin(gi * 3.0 + (n - 0.5) * 5.0), 2.5), fo = smoothstep(1.0, 0.45, r + (n2 - 0.5) * 0.5);
		vec3 ac = pl < 0.0 ? vec3(0.44, 0.10, 0.92) : vec3(0.95, 0.07, 0.03), cl = pl < 0.0 ? vec3(0.86, 0.62, 1.0) : vec3(1.0, 0.55, 0.22);
		float fi = br * smoothstep(0.42, 0.75, n2) * smoothstep(0.06, 0.4, r);
		vec3 k = vec3(0.010, 0.004, 0.014) + ac * fi * 0.95 + cl * pow(fi, 3.0) * 0.8 + ac * exp(-pow((r - 0.62) * 5.0, 2.0)) * 0.16;
		o = vec4(k * fo, fo * 0.86) * pa;
	} else if (modo < 34.5) {
		float r = length(q * vec2(1.0, 1.15)), n = fbm(q * 2.1 + ps + vec2(TIME * 0.12, 0.0)), n2 = fbm(q * 4.6 - n * 1.8 + ps * 2.0 - vec2(TIME * 0.2, 0.0));
		float m = smoothstep(0.95, 0.25, r + (n - 0.5) * 0.95 + (n2 - 0.5) * 0.45) * smoothstep(1.0, 0.8, length(q));
		float re = smoothstep(0.62, 0.95, ns(vec2(floor(TIME * 7.0), ps))) * smoothstep(0.55, 0.85, n2), bo = exp(-pow((r - 0.42 + (n2 - 0.5) * 0.5) * 4.0, 2.0));
		vec3 k = mix(vec3(0.010, 0.005, 0.013), vec3(0.105, 0.030, 0.060), smoothstep(0.42, 0.75, n2)) + vec3(0.62, 0.045, 0.035) * bo * (0.10 + 0.55 * n2) * 0.55 + vec3(0.70, 0.40, 1.0) * re * 0.5;
		o = vec4(k * m, m * 0.92) * pa;
	} else if (modo < 35.5) {
		float r = length(q), a = atan(q.y, q.x), at = mod(ps / 32.0 * TAU - a, TAU) / TAU;      // 0 = na ponta, 1 = uma volta atrás
		float n = fbm(vec2(at * 14.0, r * 9.0)), n2 = fbm(vec2(at * 9.0 + TIME * 1.5, r * 34.0));
		float te = smoothstep(pb, 0.0, at) * step(at, pb), an = smoothstep(0.44, 0.62, r + (n - 0.5) * 0.22) * smoothstep(1.0, 0.94, r + (n2 - 0.5) * 0.06);
		float fi = exp(-pow((r - 0.93) * 24.0, 2.0)), m = an * te * smoothstep(0.30, 0.62, n2 + te * 0.22 + fi * 0.3);
		vec3 k = mix(vec3(0.050, 0.0, 0.004), vec3(0.52, 0.012, 0.014), te * smoothstep(0.35, 0.75, n2)) + vec3(0.85, 0.10, 0.04) * fi * te * te * n * 1.3;
		o = vec4(k * m, m * 0.78) * pa;
	} else if (modo < 36.5) {
		float r = length(q), n = fbm(q * 1.9 + ps + vec2(0.0, -TIME * 0.5)), n2 = fbm(q * 4.4 - n * 1.5 + ps * 2.0 + vec2(TIME * 0.2, -TIME * 0.7));
		float m = smoothstep(0.0, 0.8, 1.0 - r + (n2 - 0.5) * 1.0 - pb * 0.6) * smoothstep(1.0, 0.7, r);
		vec3 k = mix(vec3(0.030, 0.034, 0.010), vec3(0.30, 0.34, 0.075), smoothstep(0.38, 0.74, n2)) + vec3(0.50, 0.62, 0.12) * pow(max(0.0, 1.0 - abs(n2 - 0.55) * 8.0), 2.0) * 0.45;
		o = vec4(k * m, m * 0.72) * pa;
	} else if (modo > 37.5) {
		// sulco em brasa: comprido, sem borda nas pontas, para emendar com o próximo
		float n = fbm(vec2(q.x * 2.2, q.y * 1.5) + ps), n2 = fbm(vec2(q.x * 5.0, q.y * 3.0) - ps), y = abs(q.y + (n - 0.5) * 0.7), pt = smoothstep(1.0, 0.35, abs(q.x));
		float de = smoothstep(0.62, 0.30, y), bo = exp(-pow((y - 0.55) * 6.0, 2.0));
		vec3 k = vec3(0.012, 0.004, 0.006) * de + (pl < 0.0 ? vec3(0.42, 0.12, 0.90) : vec3(0.95, 0.17, 0.03)) * bo * smoothstep(0.35, 0.7, n2) * (1.0 - pb);
		o = vec4(k, max(de * 0.85, bo * 0.35)) * pt * pa;
	} else {
		float r = length(q), a = atan(q.y, q.x); vec2 u = vec2(cos(a), sin(a)); float n = fbm(u * 3.0 + ps), n2 = fbm(q * 6.0 + ps), R = 0.70 + (n - 0.5) * 0.42;
		float de = smoothstep(R, R - 0.10, r), bo = exp(-pow((r - R) * 13.0, 2.0)), ra = pow(ns(u * 6.0 + ps), 6.0) * smoothstep(1.0, R, r) * step(R, r);
		vec3 k = vec3(0.012, 0.004, 0.006) * de + (pl < 0.0 ? vec3(0.50, 0.14, 1.0) : vec3(1.0, 0.20, 0.04)) * (bo * (0.25 + n2) + ra * 1.6) * (1.0 - pb) + vec3(0.05, 0.03, 0.03) * bo;
		o = vec4(k, max(de * 0.92, bo * 0.6)) * pa;
	}
	COLOR = o;
}
