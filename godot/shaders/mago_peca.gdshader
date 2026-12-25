// Fogo verde e veneno do Mago Esqueleto (world/mago_fx.gd), nos mesmos lotes de rei_peca.gdshader:
// COLOR = (força, avanço, semente / 32, luz / 4 + 0,5). modo: 40 língua de fogo, 41 bola de fogo que vira fumaça, 42 fogo que se junta num
// ponto (o crânio novo chegando), 43 vapores em volta de quem está envenenado, 44 cauda de quem voa para +x, 45 nuvem de veneno no chão,
// 46 luz no chão, 47 onda rasgada, 48 língua de fogo por cima de alguma coisa.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 40.0;
varying flat vec4 par;
void vertex() { par = COLOR; }

vec3 cor_fogo(float q) {
	vec3 k = mix(vec3(0.010, 0.026, 0.008), vec3(0.10, 0.50, 0.035), smoothstep(0.10, 0.46, q));
	k = mix(k, vec3(0.42, 0.95, 0.12), smoothstep(0.42, 0.72, q));
	return mix(k, vec3(0.93, 1.0, 0.66), smoothstep(0.72, 1.0, q));
}

void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float pa = par.r, pb = par.g, ps = par.b * 32.0, r = length(q);
	vec4 o = vec4(0.0);
	if (modo < 40.5 || modo > 47.5) {
		float y = q.y * 0.5 + 0.5, x = q.x + (ns(vec2(y * 2.4 - TIME * 2.8, ps * 1.7)) - 0.5) * 1.15 * y;
		float n = fbm(vec2(x * 1.8 + ps, y * 1.3 - TIME * 2.1)), n2 = fbm(vec2(x * 4.2 + ps * 2.0, y * 2.4 - TIME * 3.6));
		float alt = (0.36 + 0.86 * n) * sqrt(max(0.0, 1.0 - x * x * 1.15)), f = y / max(alt, 0.02);
		float m = smoothstep(1.02, 0.62, f + (n2 - 0.5) * 0.7) * smoothstep(0.02, 0.30, y - q.x * q.x * 0.30) * smoothstep(1.0, 0.80, abs(q.x));
		float qt = clamp(1.12 - f * 0.92 - abs(x) * 0.35 + (n2 - 0.5) * 1.25, 0.0, 1.0);
		o = vec4(cor_fogo(qt) * m, m * mix(0.70, 0.35, qt)) * pa;
	} else if (modo < 41.5) {
		float g = 1.0 - pow(1.0 - pb, 3.2); vec2 u = q / max(r, 0.0001);
		float n = fbm(u * 1.9 + ps + r * 1.6 - g * 2.4), n2 = fbm(q * 4.4 + ps * 2.0 - u * pb * 2.2), n3 = fbm(q * 9.0 - u * pb * 3.0 + ps);
		float R = mix(0.16, 0.78, g), d = r / R + (n - 0.5) * 1.05 + (n2 - 0.5) * 0.50, m = smoothstep(1.06, 0.72, d) * (1.0 - smoothstep(0.80, 1.0, r));
		float qt = clamp(1.28 - pb * 1.65 - d * 0.55 + (n2 - 0.5) * 1.3 + (n3 - 0.5) * 0.5, 0.0, 1.0);
		m *= 1.0 - smoothstep(0.32, 1.02, pb + (n2 - 0.5) * 0.9);
		float li = pow(ns(u * 7.0 + ps), 5.0) * smoothstep(1.0, 0.15, r) * (1.0 - smoothstep(0.0, 0.30, pb)), fora = smoothstep(1.0, 0.8, r);
		o = vec4(cor_fogo(qt) * m + vec3(0.36, 1.0, 0.10) * (li * 1.2 + exp(-r * r * 6.0) * (1.0 - smoothstep(0.0, 0.35, pb)) * 0.8) * fora, m * 0.90) * pa;
	} else if (modo < 42.5) {
		// fios de fogo que giram para dentro; perto do fim só resta o clarão no meio
		float a = atan(q.y, q.x), gi = a + (1.0 - pb) * 4.2 + 2.2 * log(r + 0.12);
		float n = fbm(vec2(cos(gi), sin(gi)) * 2.6 + ps + r * 2.2), n2 = fbm(vec2(cos(gi), sin(gi)) * 5.5 + ps * 2.0 - r * 3.0);
		float raio = mix(0.92, 0.14, smoothstep(0.0, 0.86, pb)), m = smoothstep(0.50, 0.68, n + (n2 - 0.5) * 0.35) * smoothstep(raio + 0.10, raio - 0.22, r) * smoothstep(0.0, 0.12, pb) * smoothstep(1.0, 0.86, pb);
		float cl = exp(-r * r * mix(9.0, 26.0, pb)) * smoothstep(0.35, 0.84, pb) * smoothstep(1.0, 0.86, pb);
		float qt = clamp(0.30 + 0.75 * pb + (n2 - 0.5) * 1.1 - r * 0.25, 0.0, 1.0);
		o = (vec4(cor_fogo(qt) * m, m * 0.55) + vec4(vec3(0.55, 1.0, 0.24) * cl, cl * 0.25)) * smoothstep(1.0, 0.9, r) * pa;
	} else if (modo < 43.5) {
		// vapor subindo colado ao corpo, com bolhas que estouram
		float y = q.y * 0.5 + 0.5, x = q.x + (ns(vec2(y * 1.9 - TIME * 0.9, ps)) - 0.5) * 0.75 * y;
		float n = fbm(vec2(x * 2.2 + ps, y * 1.9 - TIME * 0.62)), n2 = fbm(vec2(x * 4.8 - ps, y * 3.6 - TIME * 1.15));
		float forma = smoothstep(1.0, 0.30, abs(x) * (1.02 + 0.30 * y)) * smoothstep(0.0, 0.14, y) * smoothstep(1.0, 0.42, y);
		float m = smoothstep(0.44, 0.78, n * 0.72 + n2 * 0.42) * forma;
		vec3 k = mix(vec3(0.030, 0.105, 0.018), vec3(0.30, 0.74, 0.10), smoothstep(0.40, 0.72, n2));
		vec2 g = vec2(q.x * 4.5, y * 9.0 - TIME * 0.9), c = floor(g), f = fract(g) - 0.5;
		float hz = ns(c * 7.3 + ps), rb = 0.05 + 0.12 * hz, d = length(f - vec2(sin(TIME * 2.0 + hz * 40.0) * 0.12, 0.0));
		float bo = (smoothstep(rb, rb - 0.10, d) * 0.55 + smoothstep(0.09, 0.0, length(f - vec2(-rb, rb) * 0.45)) * 0.5) * step(0.66, hz) * forma * smoothstep(0.92, 0.6, y);
		o = (vec4(k * m, m * 0.62) + vec4(vec3(0.55, 0.98, 0.26) * bo, bo * 0.4)) * pa;
	} else if (modo < 44.5) {
		float x = (1.0 - q.x) * 0.5, y = q.y + (ns(vec2(x * 5.0 + TIME * 9.0, ps)) - 0.5) * 0.75 * x;
		float n = fbm(vec2(x * 3.6 + TIME * 5.5, y * 2.4 + ps)), n2 = fbm(vec2(x * 8.0 + TIME * 9.0, y * 5.0 + ps * 2.0));
		float lg = 0.50 * sqrt(clamp(x / 0.16, 0.0, 1.0)) * (1.0 - x * 0.62), d = abs(y) / max(lg, 0.02);
		float f = smoothstep(1.15, 0.25, d + (n - 0.5) * 1.1 + (n2 - 0.5) * 0.5) * smoothstep(1.0, 0.35, x + (n2 - 0.5) * 0.7) * smoothstep(0.0, 0.05, x) * smoothstep(1.0, 0.86, abs(q.y)) * smoothstep(1.0, 0.92, x);
		float qt = clamp(1.06 - x * 0.95 - d * 0.42 + (n2 - 0.5) * 1.7, 0.0, 1.0);
		o = vec4(cor_fogo(qt) * f, f * 0.66) * pa;
	} else if (modo < 45.5) {
		vec2 w = q * vec2(1.0, 1.0); float a = atan(q.y, q.x);
		float n = fbm(w * 1.7 + ps + vec2(TIME * 0.10, -TIME * 0.07)), n2 = fbm(w * 3.9 - ps + vec2(-TIME * 0.22, TIME * 0.16));
		float R = mix(0.30, 0.86, 1.0 - pow(1.0 - pb, 4.0)), m = smoothstep(R, R - 0.42, r + (n - 0.5) * 0.75) * smoothstep(0.30, 0.66, n * 0.6 + n2 * 0.55) * smoothstep(1.0, 0.86, r);
		m *= 1.0 - smoothstep(0.55, 1.0, pb + (n2 - 0.5) * 0.35);
		vec3 k = mix(vec3(0.022, 0.075, 0.016), vec3(0.26, 0.60, 0.09), smoothstep(0.42, 0.70, n2 + (0.5 - n) * 0.35));
		o = vec4(k * m, m * 0.66) * pa;
	} else if (modo < 46.5) {
		float g = exp(-r * r * 3.6) * smoothstep(1.0, 0.7, r);
		o = vec4(vec3(0.085, 0.25, 0.035) * g, 0.0) * pa;
	} else {
		float a = atan(q.y, q.x), n = fbm(vec2(cos(a), sin(a)) * 3.2 + ps), n2 = fbm(q * 7.0 + ps);
		float R = pb * 0.86, w = 0.05 + 0.10 * (1.0 - pb), d = r - R - (n - 0.5) * 0.16, m = smoothstep(w, 0.0, abs(d)) + smoothstep(-0.34, 0.0, d) * step(d, 0.0) * 0.40 * n2;
		m *= smoothstep(0.34, 0.60, n2 + 0.10) * smoothstep(1.0, 0.92, r);
		o = vec4(cor_fogo(clamp(0.72 - pb * 0.45 + (n2 - 0.5) * 0.8, 0.0, 1.0)) * m, m * 0.35) * pa;
	}
	COLOR = o;
}
