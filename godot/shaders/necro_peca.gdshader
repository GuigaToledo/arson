// Peças das magias do Necromancer (prompts/previa-necro-magias-isometrico.html), nos mesmos lotes de rei_peca.gdshader:
// COLOR = (força, avanço, semente / 32, luz / 4 + 0,5). modo: 22 grito violeta, 23 estouro de sangue líquido, 25 garras (luz negativa) ou corte, 26 mancha no chão.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 23.0;
varying flat vec4 par;
void vertex() { par = COLOR; }
float sangue(vec2 q, float b, float s) {
	q += (vec2(fbm(q * 2.6 + s), fbm(q * 2.6 + s + 7.0)) - 0.5) * 0.26; q.y += b * b * 0.30;
	float g = 1.0 - pow(1.0 - b, 2.4), d = 9.0;
	for (int i = 0; i < 15; i++) {
		float n = float(i), r1 = hash_n(vec2(n, s)), r2 = hash_n(vec2(n + 31.0, s)), an = (n + r1 * 0.9) * 0.4189;
		vec2 u = vec2(cos(an), sin(an)); float al = (0.34 + 0.52 * r2) * g;
		vec2 a = u * al * smoothstep(0.12, 0.95, b) * 0.92, v = u * al - a;
		float h = clamp(dot(q - a, v) / max(dot(v, v), 1e-4), 0.0, 1.0);
		float ra = mix(0.055 * (1.0 - b) + 0.004, 0.050 + 0.045 * r1, h * h) * (1.0 - 0.62 * b) * smoothstep(0.0, 0.10, b);
		float e = length(q - a - v * h) - ra, k = 0.075 * (1.0 - b * 0.7), m = clamp(0.5 + 0.5 * (d - e) / k, 0.0, 1.0);
		d = mix(d, e, m) - k * m * (1.0 - m);
	}
	float bo = length(q) - 0.27 * g * (1.0 - smoothstep(0.10, 0.55, b)), m2 = clamp(0.5 + 0.5 * (d - bo) / 0.10, 0.0, 1.0);
	return mix(d, bo, m2) - 0.10 * m2 * (1.0 - m2);
}
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float pa = par.r, pb = par.g, ps = par.b * 32.0, pl = (par.a - 0.5) * 4.0;
	vec4 o = vec4(0.0);
	if (modo < 22.5) {
		float r = length(q), s = 0.0; vec2 u = q / max(r, 0.0001);
		for (int i = 0; i < 4; i++) { float k = float(i), R = fract(pb + k * 0.25), n = ns(u * 4.0 + vec2(k * 7.0, TIME * 2.0)), g = smoothstep(0.30, 0.62, ns(u * 2.4 + k * 11.0 + ps)); float x = (r - R * 0.95 + (n - 0.5) * 0.05) * (30.0 - 15.0 * R); s += exp(-x * x) * g * (1.0 - R) * smoothstep(0.0, 0.12, R); }
		float ra = pow(ns(u * 13.0 + vec2(0.0, ps)), 4.0) * (1.0 - r) * smoothstep(0.05, 0.25, r);
		s = (s + ra * 1.2) * smoothstep(1.0, 0.85, r);
		o = vec4(mix(vec3(0.40, 0.09, 0.85), vec3(0.88, 0.70, 1.0), clamp(s * 0.75, 0.0, 1.0)) * s * pa, s * 0.18 * pa);
	} else if (modo < 24.0) {
		if (dot(q, q) < 1.15) {
			float d = sangue(q, pb, ps), m = smoothstep(0.012, -0.012, d);
			if (d < 0.02) {
				vec2 gr = vec2(sangue(q + vec2(0.012, 0.0), pb, ps) - d, sangue(q + vec2(0.0, 0.012), pb, ps) - d); gr /= max(length(gr), 1e-4);
				float al = sqrt(clamp(-d / 0.055, 0.0, 1.0)), n = fbm(q * 9.0 + ps);
				vec3 no = normalize(vec3(gr * (1.0 - al), 0.35 + al)); no = normalize(no + vec3((n - 0.5) * 0.9, (fbm(q * 9.0 + ps + 4.0) - 0.5) * 0.9, 0.0));
				float df = clamp(dot(no, normalize(vec3(-0.5, 0.7, 0.6))), 0.0, 1.0), sp = pow(clamp(dot(no, normalize(vec3(-0.35, 0.55, 0.9))), 0.0, 1.0), 26.0);
				o = vec4((mix(vec3(0.085, 0.0, 0.004), vec3(0.62, 0.012, 0.018), df * 0.85 + 0.10) + vec3(1.0, 0.70, 0.64) * sp * 0.75) * m, m) * pa * (1.0 - smoothstep(0.80, 1.0, pb));
			}
			o.rgb += vec3(0.85, 0.05, 0.03) * exp(-dot(q, q) * 7.0) * (1.0 - smoothstep(0.0, 0.22, pb)) * pa * smoothstep(1.1, 0.8, dot(q, q));
		}
	} else if (modo < 25.5) {
		float m = 0.0, h = 0.0, br = 0.0, nq = pl > 0.0 ? 1.0 : 3.0;
		for (int i = 0; i < 3; i++) {
			if (float(i) >= nq) continue;
			float k = float(i) - (nq - 1.0) * 0.5, x = q.x + k * 0.16, y = q.y - k * 0.36 + x * x * 0.34 - 0.10 + (ns(vec2(x * 3.0, k * 5.0 + ps)) - 0.5) * 0.014;
			float ini = smoothstep(pb * 2.6 - 1.1, pb * 2.6 - 1.6, x), fim = smoothstep(pb * 2.6 - 3.1, pb * 2.6 - 2.2, x), se = max(0.0, 1.0 - x * x);
			float w = 0.095 * pow(se, 0.8) * ini * fim * (0.88 + 0.24 * ns(vec2(x * 9.0, k + ps))), d = abs(y) / max(w, 0.004);
			m = max(m, smoothstep(1.0, 0.55, d) * step(0.006, w)); br = max(br, smoothstep(0.45, 0.0, d) * step(0.006, w) * pow(max(0.0, 1.0 - abs(x - pb * 2.6 + 1.7)), 2.0)); h += exp(-abs(y) * 8.0) * ini * fim * se;
		}
		vec3 k = pl < 0.0 ? mix(vec3(0.50, 0.12, 0.95), vec3(0.012, 0.003, 0.022), smoothstep(0.2, 0.9, m)) : mix(vec3(0.85, 0.03, 0.03), vec3(0.22, 0.0, 0.006), smoothstep(0.2, 0.9, m));
		k = mix(k, pl < 0.0 ? vec3(0.95, 0.82, 1.0) : vec3(1.0, 0.80, 0.72), br); h *= smoothstep(1.0, 0.75, length(q));
		o = vec4(k * m + (pl < 0.0 ? vec3(0.42, 0.10, 0.85) : vec3(0.95, 0.05, 0.03)) * h * 0.34 * (1.0 - m), m * 0.97) * pa;
	} else {
		// mancha de sangue com respingos, escura na borda e molhada no meio; o quadro vai até 1,7 raio
		vec2 w = q * 1.7; float r = length(w), R = 0.60 + (fbm(w * 1.9 + ps) - 0.5) * 1.05 + (ns(w * 7.0 + ps) - 0.5) * 0.14, m = smoothstep(R, R - 0.07, r), go = 0.0;
		for (int j = 0; j < 7; j++) { float n = float(j), z1 = hash_n(vec2(n, ps)), z2 = hash_n(vec2(n + 9.0, ps)), aa = n * 0.8976 + z1 * 0.8, rg = 0.045 + 0.075 * z2; vec2 k = vec2(cos(aa), sin(aa)), v = w - k * (0.92 + 0.48 * z1); go = max(go, smoothstep(rg, rg * 0.75, length(vec2(dot(v, k) * 0.55, dot(v, vec2(-k.y, k.x)))))); }
		m = max(m, go) * smoothstep(1.7, 1.5, r) * pa; float sh = max(R - r, go * 0.12), n = fbm(w * 4.0 + ps), n2 = fbm(w * 4.0 + ps + vec2(0.12, 0.20));
		vec3 c = mix(vec3(0.050, 0.001, 0.004), vec3(0.30, 0.006, 0.012), smoothstep(0.0, 0.35, sh)) + vec3(1.0, 0.62, 0.58) * smoothstep(0.10, 0.20, n2 - n) * 0.35 * step(0.05, sh);
		o = vec4(c, 1.0) * m * 0.94;
	}
	COLOR = o;
}
