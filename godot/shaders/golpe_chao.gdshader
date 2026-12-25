// Marca que o golpe de um chefe deixa no chão. modo: 0 chão rachado com luz nas fendas, 1 poça de líquido, 2 geada, 3 poço de sombra,
// 4 sinal demoníaco queimado no chão, 5 mostrador de relógio partido, 6 teia esticada, 7 aviso de golpe (a borda é o limite exato).
// COLOR = (avanço, semente / 32, força): 0 abre, 1 some.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 0.0;
uniform vec3 c1 = vec3(1.0, 0.3, 0.05);
uniform vec3 c2 = vec3(1.0, 0.85, 0.4);
varying flat vec3 par;
void vertex() { par = COLOR.rgb; }
float beira(vec2 q, float s) { float l = max(length(q), 0.0001); vec2 d = q / l; return l + (ns(d * 1.5 + s) - 0.5) * 0.30 + (ns(d * 4.6 + s * 3.0) - 0.5) * 0.12; }
vec2 placa(vec2 p) {
	vec2 ip = floor(p), fp = fract(p);
	float d1 = 8.0, d2 = 8.0, id = 0.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)), r = g + sorteio2(ip + g) * 0.9 - fp; float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = sorteio(ip + g + 7.0); } else if (d < d2) { d2 = d; }
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
float traco(vec2 p, vec2 a, vec2 b) { vec2 ab = b - a; return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)); }
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float avanco = par.r, sem = par.g * 32.0, T = TIME, abre = 1.0 - pow(1.0 - clamp(avanco * 5.0, 0.0, 1.0), 3.0), some = smoothstep(1.0, 0.62, avanco), r = length(q), n = fbm(q * 3.0 + sem), n2 = fbm(q * 8.0 - sem);
	vec4 o = vec4(0.0);
	if (modo < 0.5) {
		vec2 w = q + (vec2(n, fbm(q * 3.0 - sem * 2.0)) - 0.47) * 0.35, pl = placa(w * 4.2 + sem);
		float al = smoothstep(1.0, 0.30, r / max(abre, 0.01) + (n - 0.5) * 0.55), la = 0.05 + 0.20 * smoothstep(0.7, 0.0, r), fe = smoothstep(la, la * 0.35, pl.x) * al, q1 = exp(-avanco * 3.4);
		over(o, vec3(0.045, 0.030, 0.022), smoothstep(1.0, 0.1, r / max(abre, 0.01) + (n2 - 0.5) * 0.5) * 0.58 * some);
		over(o, mix(vec3(0.10, 0.075, 0.055), vec3(0.32, 0.25, 0.18), pl.y), al * smoothstep(0.62, 0.20, r) * 0.55 * some * (1.0 - fe));
		over(o, vec3(0.010, 0.005, 0.004), fe * 0.94 * some);
		o.rgb += (c1 * smoothstep(la, 0.0, pl.x) * 0.95 + c2 * smoothstep(la * 0.45, 0.0, pl.x) * 0.8) * al * q1 * some * (0.75 + 0.25 * ns(vec2(T * 7.0, sem)));
	} else if (modo < 1.5) {
		float l = beira(q / max(abre * 0.88, 0.01), sem), m = smoothstep(1.0, 0.90, l) * some, n3 = fbm(q * 3.6 + vec2(sem, T * 0.5)), bo = pow(max(0.0, 1.0 - abs(n3 - 0.48) * 8.0), 2.0);
		over(o, mix(c1 * 0.12, c1 * 0.62, smoothstep(0.34, 0.68, n3)), m * 0.86);
		o.rgb += (c2 * smoothstep(0.10, 0.0, abs(l - 0.93)) * 0.62 + mix(c1, c2, 0.5) * bo * m * 0.50) * some;
		vec2 g = q * 7.0, id = floor(g), c = fract(g) - 0.5 - (sorteio2(id) - 0.5) * 0.5; float f = fract(T * 0.8 + hash_n(id)), ra = f * 0.34;
		o.rgb += c2 * smoothstep(0.05, 0.0, abs(length(c) - ra)) * (1.0 - f) * step(0.55, hash_n(id + 4.0)) * m * 0.8;
	} else if (modo < 2.5) {
		float l = r / max(abre, 0.01) + (n - 0.5) * 0.8, m = smoothstep(1.0, 0.35, l) * some, w = ns(q * 6.0 + n * 3.0), fe = pow(max(0.0, 1.0 - abs(w - 0.5) * 5.5), 2.0) * smoothstep(0.35, 0.62, n2);
		over(o, mix(c1 * 0.72, mix(c2, vec3(1.0), 0.5), smoothstep(0.35, 0.68, n2)), m * m * 0.72); o.rgb += c2 * fe * m * 0.45;
	} else if (modo < 3.5) {
		float a = atan(q.y, q.x), gi = a + log(max(r, 0.03)) * 2.4 + T * 1.7, n3 = fbm(vec2(cos(gi), sin(gi)) * 1.7 + r * 2.4 + sem), m = smoothstep(1.0, 0.45, r / max(abre, 0.01) + (n3 - 0.5) * 0.7) * some;
		over(o, mix(vec3(0.006, 0.003, 0.010), c1 * 0.50, smoothstep(0.42, 0.72, n3)), m * 0.90); o.rgb += c2 * pow(max(0.0, 1.0 - abs(n3 - 0.55) * 9.0), 2.0) * m * smoothstep(0.05, 0.4, r) * 0.55;
	} else if (modo < 4.5) {
		float d = 9.0, gi = 0.30; for (int i = 0; i < 5; i++) { float a = float(i) * 1.25664 + gi, b = a + 2.51327; d = min(d, traco(q, vec2(cos(a), sin(a)) * 0.80, vec2(cos(b), sin(b)) * 0.80)); }
		d = min(d, min(abs(r - 0.80), abs(r - 0.92) + 0.012)); d += (n2 - 0.47) * 0.070; float li = smoothstep(abre * 1.1, abre * 0.9, r), q1 = exp(-avanco * 1.6), fa = 0.7 + 0.3 * ns(vec2(T * 8.0, sem));
		over(o, vec3(0.020, 0.004, 0.004), smoothstep(1.0, 0.75, r + (n - 0.5) * 0.4) * 0.62 * some * li);
		over(o, vec3(0.012, 0.002, 0.002), smoothstep(0.075, 0.03, d) * some * li);
		o.rgb += (c1 * exp(-max(d, 0.0) * 20.0) * 0.85 + c2 * smoothstep(0.034, 0.0, d) * 1.05) * li * some * q1 * fa * smoothstep(1.0, 0.93, r);
	} else if (modo > 5.5 && modo < 6.5) {
		// teia: raios presos ao chão e fios caídos entre eles, com a seda juntando no meio
		float a = atan(q.y, q.x) / 6.28318 + 0.5, N = 11.0, s = a * N + (ns(vec2(floor(a * N + 0.5), sem)) - 0.5) * 0.5, f = abs(fract(s + 0.5) - 0.5) / N * 6.28 * r, c = fract(s), barr = 4.0 * c * (1.0 - c);
		float R = abre * (0.80 + 0.18 * hash_n(vec2(floor(s), sem))), an = r * 7.0 + barr * 0.62 + (hash_n(vec2(floor(s), 3.0 + sem)) - 0.5) * 0.35, fi = abs(fract(an) - 0.5) / 7.0;
		float st = max(smoothstep(0.017, 0.005, f), smoothstep(0.013, 0.004, abs(0.5 / 7.0 - fi)) * step(0.10, r) * step(0.12, hash_n(vec2(floor(s), floor(an) + sem)))) * smoothstep(R, R - 0.05, r);
		float ve = smoothstep(0.42, 0.75, n2) * smoothstep(0.75, 0.0, r / max(abre, 0.01)), mi = smoothstep(0.24, 0.0, r + (n2 - 0.5) * 0.2);
		over(o, vec3(0.03, 0.03, 0.04), smoothstep(1.0, 0.2, r) * 0.26 * some * abre); over(o, c1 * 0.62, max(ve * 0.42, mi * 0.8) * some); over(o, c1, st * 0.92 * some); o.rgb += c2 * st * st * 0.16 * some;
	} else if (modo > 6.5) {
		// aviso: o chão esquenta por dentro, uma frente cresce até a borda, e a borda marca o limite do golpe
		float ent = smoothstep(0.0, 0.10, avanco), bo = r + (n2 - 0.47) * 0.030, w = ns(q * 5.0 + n * 3.0 + sem), ve = pow(max(0.0, 1.0 - abs(w - 0.5) * 6.0), 2.0) * smoothstep(0.30, 0.60, n2), fr = r - avanco, pul = 0.80 + 0.20 * sin(T * (7.0 + 9.0 * avanco));
		float den = smoothstep(0.985, 0.93, bo), fre = exp(-fr * fr * (fr > 0.0 ? 900.0 : 60.0));
		over(o, mix(vec3(0.02, 0.008, 0.006), c1 * 0.34, smoothstep(0.30, 0.75, n)), den * (0.36 + 0.24 * avanco) * ent);
		o.rgb += (c1 * smoothstep(0.35, 1.0, bo) * den * 0.34 * pul + mix(c1, c2, 0.4) * ve * den * (0.18 + 0.72 * smoothstep(avanco + 0.05, avanco - 0.35, r)) * pul + c2 * fre * den * 0.42) * ent;
		o.rgb += (c1 * exp(-abs(bo - 0.955) * 42.0) * 0.75 + mix(c2, vec3(1.0), 0.25) * smoothstep(0.022, 0.006, abs(bo - 0.955)) * (0.72 + 0.28 * n2) * 0.95) * ent * smoothstep(1.0, 0.985, r); o.a = max(o.a, smoothstep(0.03, 0.01, abs(bo - 0.955)) * 0.55 * ent);
	} else {
		float a = atan(q.x, q.y) / 6.28318, an = abs(r - 0.86), h = abs(fract(a * 12.0 + 0.5) - 0.5) / 12.0 * r * 6.28, mi = abs(fract(a * 60.0 + 0.5) - 0.5) / 60.0 * r * 6.28, d = min(min(an, abs(r - 0.62)), min(max(h, abs(r - 0.74) - 0.10), max(mi, abs(r - 0.81) - 0.035)));
		vec2 pl = placa(q * 3.1 + sem); d += (n2 - 0.47) * 0.030; float li = smoothstep(abre * 1.1, abre * 0.9, r) * some * step(0.18, hash_n(vec2(floor(pl.y * 40.0), sem)));
		over(o, vec3(0.030, 0.020, 0.008), smoothstep(0.96, 0.88, r) * 0.55 * li); over(o, c1 * 0.75, smoothstep(0.030, 0.012, d) * 0.95 * li); o.rgb += c2 * (exp(-max(d, 0.0) * 34.0) * 0.42 + smoothstep(0.014, 0.0, d) * 0.6) * li * smoothstep(1.0, 0.93, r);
		over(o, vec3(0.006, 0.003, 0.002), smoothstep(0.05, 0.01, pl.x) * smoothstep(0.96, 0.88, r) * 0.9 * some);
	}
	COLOR = o * smoothstep(1.0, 0.985, max(abs(q.x), abs(q.y))) * par.b;
}
