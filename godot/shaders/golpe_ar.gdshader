// Peças dos golpes dos chefes que ficam no ar, desenhadas em lote: COLOR = (força, avanço, semente / 32, variação).
// modo: 0 poeira, 1 labareda em pé, 2 jorro de líquido, 3 alma com cauda (cabeça à direita), 4 língua de sombra, 5 corte em meia-lua,
// 6 raio de cima para baixo, 7 onda no chão, 8 clarão, 9 bolha, 10 feixe (da esquerda para a direita). c1 = cor principal, c2 = destaque.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 0.0;
uniform vec3 c1 = vec3(1.0, 0.3, 0.05);
uniform vec3 c2 = vec3(1.0, 0.85, 0.4);
varying flat vec4 par;
void vertex() { par = COLOR; }
vec3 tons(float h) {      // sombra, cor, destaque e quase branco
	vec3 c = mix(c1 * 0.16, c1 * 0.80, smoothstep(0.02, 0.24, h));
	c = mix(c, mix(c1, c2, 0.55), smoothstep(0.28, 0.46, h));
	c = mix(c, c2, smoothstep(0.52, 0.70, h));
	return mix(c, mix(c2, vec3(1.0), 0.75), smoothstep(0.80, 1.0, h));
}
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float pa = par.r, pb = par.g, ps = par.b * 32.0, pv = par.a, T = TIME;
	vec4 o = vec4(0.0);
	if (modo < 0.5) {
		float r = length(q), n = fbm(q * 1.7 + ps + vec2(0.0, -pb * 1.2)), n2 = fbm(q * 4.2 - n * 1.6 + ps * 2.0 - vec2(0.0, pb * 1.6));
		float m = smoothstep(0.05, 0.75, 1.0 - r + (n2 - 0.5) * 0.95 - pb * 0.55) * smoothstep(1.0, 0.7, r);
		over(o, mix(c1 * 0.30, mix(c1, c2, 0.35), clamp((n2 - 0.32) * 2.2 + q.y * 0.22, 0.0, 1.0)), m * 0.78 * pa);
	} else if (modo < 1.5) {
		float y = q.y * 0.5 + 0.5, w = 0.66 * pow(max(0.0, 1.0 - y), 0.55) + 0.05, x = q.x + (ns(vec2(y * 3.4 - T * 4.2, ps)) - 0.5) * 0.55 * y;
		float n = fbm(vec2(x * 2.6 + ps, y * 2.8 - T * 3.4)), n2 = fbm(vec2(x * 6.0 - ps, y * 5.0 - T * 5.8));
		float h = 1.0 - abs(x) / w * 0.95 - y * 0.42 + (n - 0.47) * 1.9 + (n2 - 0.47) * 0.8 - pb * 1.7;
		h *= smoothstep(0.0, 0.06, y + 0.02);
		over(o, tons(h * 0.62), smoothstep(0.0, 0.13, h) * 0.95 * pa);
		o.rgb += c1 * 0.30 * smoothstep(-0.5, 0.0, h) * (1.0 - smoothstep(0.0, 0.16, h)) * pa * smoothstep(1.0, 0.70, abs(q.x)) * smoothstep(1.0, 0.8, y) * smoothstep(0.0, 0.10, y);
	} else if (modo < 2.5) {
		// coroa de líquido: jatos em leque que sobem e caem com o avanço
		vec2 d = q - vec2(0.0, -0.86); float r = length(d), an = atan(d.x, d.y), k = 4.0 * pb * (1.0 - pb);
		float j = ns(vec2(an * 4.6 + ps, 1.0)), j2 = ns(vec2(an * 11.0 - ps, 4.0)), al = (0.42 + 1.05 * j * j + 0.32 * j2) * k * smoothstep(1.62, 0.95, abs(an)); al = min(al, 0.80 / max(abs(sin(an)), 0.45));
		float n = fbm(vec2(an * 6.0 + ps, r * 4.5 - pb * 7.0)), h = (al - r) * 2.1 + (n - 0.47) * 1.2 * smoothstep(0.1, 0.6, r), go = smoothstep(0.60, 0.70, ns(vec2(an * 15.0 + ps, r * 8.0 - pb * 9.0))) * smoothstep(al + 0.42, al, r) * step(al, r) * step(0.12, k) * smoothstep(1.0, 0.88, abs(q.x));
		float a = smoothstep(0.0, 0.10, h) * smoothstep(0.02, 0.16, r); go *= smoothstep(0.25, 0.5, r); float cl = clamp(h * 0.42 + (n - 0.40) * 1.25, 0.0, 1.0);
		over(o, tons(0.10 + cl * 0.72), max(a * 0.93, go * 0.9) * pa);
		o.rgb += c2 * (smoothstep(0.12, 0.0, abs(h - 0.07)) * 0.75 * a + go * 0.35) * pa;
	} else if (modo < 3.5) {
		float x = q.x * 0.5 + 0.5, on = sin(x * 7.0 - T * 8.0 + ps) * 0.20 * (1.0 - x), n = fbm(vec2(x * 4.0 - T * 3.6 + ps, q.y * 2.4)), w = mix(0.04, 0.40, pow(x, 1.4)) * smoothstep(1.0, 0.86, x);
		float d = abs(q.y - on) / max(w, 0.001), h = 1.0 - d + (n - 0.47) * 1.6 * (1.15 - x), ca = exp(-dot((q - vec2(0.62, on)) * vec2(1.7, 2.0), (q - vec2(0.62, on)) * vec2(1.7, 2.0)) * 5.0);
		over(o, tons(h * 0.5 + 0.12), smoothstep(0.0, 0.45, h) * smoothstep(0.0, 0.35, x) * 0.66 * pa);
		o.rgb += (c1 * exp(-d * 1.3) * 0.32 * smoothstep(0.0, 0.5, x) * smoothstep(1.0, 0.8, x) + c2 * ca * 0.62) * pa;
	} else if (modo < 4.5) {
		float y = q.y * 0.5 + 0.5, cu = sin(y * 3.4 + ps + T * 2.6) * 0.34 * y + sin(y * 7.0 - T * 4.0 + ps * 2.0) * 0.10 * y, w = 0.30 * pow(max(0.0, 1.0 - y), 0.75) + 0.015, n = fbm(vec2(q.x * 4.0 + ps, y * 5.0 - T * 2.4));
		float d = abs(q.x - cu) / w, h = 1.0 - d + (n - 0.47) * 0.95, m = smoothstep(0.0, 0.20, h) * smoothstep(1.0, 0.92, y) * smoothstep(0.0, 0.05, y);
		over(o, mix(vec3(0.010, 0.004, 0.014), c1 * 0.42, smoothstep(0.45, 0.72, n)), m * 0.95 * pa);
		o.rgb += (c2 * smoothstep(0.20, 0.0, abs(h - 0.12)) * 0.75 * m + c1 * 0.20 * smoothstep(-0.7, 0.0, h) * (1.0 - smoothstep(0.0, 0.2, h)) * smoothstep(1.0, 0.8, y) * smoothstep(1.0, 0.7, abs(q.x))) * pa;
	} else if (modo < 5.5) {
		float r = length(q), a = atan(q.y, q.x) / 6.28318 + 0.5, at = fract(pb * 1.25 - a * 0.62 + 0.02), an = (1.0 - smoothstep(0.0, 0.62, at)) * smoothstep(0.0, 0.05, at);
		float s2 = smoothstep(0.62, 0.05, abs(a - 0.5)) * step(at, 0.62), n = fbm(vec2(a * 9.0, r * 16.0 + ps)), de = mix(0.88, 0.60, s2 * an);
		float m = smoothstep(de, de + 0.22, r + (n - 0.5) * 0.12) * smoothstep(0.965, 0.93, r) * s2 * an, fi = exp(-pow((r - 0.935) * 34.0, 2.0)) * s2 * an;
		over(o, tons(0.20 + m * 0.55 * n * 1.6), m * 0.72 * pa); o.rgb += (mix(c2, vec3(1.0), 0.45) * fi * 1.1 + c1 * exp(-abs(r - 0.90) * 9.0) * s2 * an * 0.28 * smoothstep(1.0, 0.95, r)) * pa;
	} else if (modo < 6.5) {
		float y = q.y * 0.5 + 0.5, pas = floor(T * 18.0) + ps, x = q.x; float dx = ((ns(vec2(y * 5.0, pas)) - 0.5) * 0.95 + (ns(vec2(y * 15.0, pas * 1.7)) - 0.5) * 0.34) * smoothstep(0.0, 0.18, y);
		float d = abs(x - dx), y2 = clamp((0.62 - y) / 0.62, 0.0, 1.0), d2 = abs(x - ((ns(vec2(0.62 * 5.0, pas)) - 0.5) * 0.95 + y2 * (pv > 0.5 ? 0.62 : -0.62) + (ns(vec2(y * 17.0, pas * 2.3)) - 0.5) * 0.24)) + step(0.62, y) * 9.0 + step(y, 0.22) * 9.0;
		float hl = exp(-d * 9.0) + exp(-d2 * 15.0) * 0.5, co = smoothstep(0.055, 0.012, d) + smoothstep(0.034, 0.008, d2) * 0.75;
		vec2 b = (q - vec2(0.0, -0.93)) * vec2(1.0, 2.2); float pe = exp(-dot(b, b) * 7.0);
		o.rgb = (c1 * hl * 0.72 + mix(c2, vec3(1.0), 0.6) * co + mix(c1, c2, 0.5) * pe * 1.1) * pa * smoothstep(1.0, 0.72, abs(x));
	} else if (modo < 7.5) {
		float r = length(q), an = atan(q.y, q.x); vec2 u = vec2(cos(an), sin(an)); float n = fbm(u * 3.2 + ps + r * 2.0), n2 = fbm(q * 6.0 + ps), R = 0.12 + 0.80 * pb, g = 0.10 + 0.07 * (1.0 - pb);
		float d = (r - R + (n - 0.47) * 0.16) / g, m = exp(-d * d * (d > 0.0 ? 3.2 : 0.75)) * smoothstep(0.24, 0.62, n2 + 0.16) * smoothstep(1.0, 0.92, r);
		over(o, mix(c1 * 0.30, mix(c1, c2, 0.5), smoothstep(0.3, 0.75, n2)), m * 0.66 * pa); o.rgb += c2 * exp(-pow(d - 0.35, 2.0) * 9.0) * m * 0.62 * pa;
	} else if (modo < 8.5) {
		float r = length(q), an = atan(q.y, q.x), ra = pow(ns(vec2(cos(an), sin(an)) * 5.0 + ps), 3.0) * 2.6;
		o.rgb = (c1 * exp(-r * 3.4) * 0.95 + c2 * exp(-r * r * 26.0) * 1.25 + mix(c1, c2, 0.6) * ra * exp(-r * 2.6) * 0.9) * smoothstep(1.0, 0.55, r) * pa;
	} else if (modo > 9.5) {
		float x = q.x * 0.5 + 0.5, n = fbm(vec2(x * 14.0 - T * 13.0, q.y * 2.4 + ps)), w = (0.34 + 0.10 * sin(T * 40.0)) * (1.0 - pb), d = abs(q.y + (ns(vec2(x * 8.0 - T * 16.0, ps)) - 0.5) * 0.16) / max(w, 0.01), po = smoothstep(0.0, 0.03, x) * smoothstep(1.0, 0.95, x);
		float h = 1.0 - d + (n - 0.47) * 1.1; over(o, tons(h * 0.85), smoothstep(0.0, 0.25, h) * po * pa); o.rgb += (c1 * exp(-d * 1.3) * 0.55 + mix(c2, vec3(1.0), 0.6) * smoothstep(0.45, 0.05, d)) * po * pa * (1.0 - pb) * smoothstep(1.0, 0.7, abs(q.y));
	} else {
		float r = length(q), n = fbm(q * 2.0 + ps + T * 0.5), bo = smoothstep(0.62, 0.86, r) * smoothstep(0.92, 0.87, r); vec2 b = q - vec2(-0.32, 0.36), b2 = q - vec2(0.30, -0.42);
		over(o, mix(c1 * 0.4, c1, n), smoothstep(0.92, 0.86, r) * 0.42 * pa); o.rgb += (mix(c1, c2, 0.6) * bo * 0.95 + vec3(1.0) * exp(-dot(b, b) * 34.0) * 0.95 + c2 * exp(-dot(b2, b2) * 18.0) * 0.35) * pa;
	}
	COLOR = o;
}
