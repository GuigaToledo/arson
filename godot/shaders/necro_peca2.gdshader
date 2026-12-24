// Mais peças das magias do Necromancer (prompts/previa-necro-magias2-isometrico.html), nos mesmos lotes de rei_peca.gdshader:
// COLOR = (força, avanço, semente / 32, luz / 4 + 0,5). modo: 27 bola de fogo violeta que vira fumaça negra, 28 cauda de fogo de quem voa
// para +x do quadro, 30 cúpula de escuridão (luz negativa = parte de trás), 31 pena de corvo.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 27.0;
varying flat vec4 par;
void vertex() { par = COLOR; }
void fragment() {
	vec2 q = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float pa = par.r, pb = par.g, ps = par.b * 32.0, pl = (par.a - 0.5) * 4.0;
	vec4 o = vec4(0.0);
	if (modo < 27.5) {
		float g = 1.0 - pow(1.0 - pb, 3.2), r = length(q); vec2 u = q / max(r, 0.0001);
		float n = fbm(u * 1.9 + ps + r * 1.6 - g * 2.4), n2 = fbm(q * 4.4 + ps * 2.0 - u * pb * 2.2), n3 = fbm(q * 9.0 - u * pb * 3.0 + ps);
		float R = mix(0.16, 0.78, g), d = r / R + (n - 0.5) * 1.05 + (n2 - 0.5) * 0.50, m = smoothstep(1.06, 0.72, d) * (1.0 - smoothstep(0.80, 1.0, r));
		float qt = clamp(1.25 - pb * 1.75 - d * 0.55 + (n2 - 0.5) * 1.3 + (n3 - 0.5) * 0.5, 0.0, 1.0);
		vec3 k = mix(vec3(0.018, 0.008, 0.030), vec3(0.36, 0.04, 0.80), smoothstep(0.08, 0.42, qt)); k = mix(k, vec3(0.95, 0.72, 1.0), smoothstep(0.52, 0.95, qt));
		m *= 1.0 - smoothstep(0.30, 1.02, pb + (n2 - 0.5) * 0.9);
		float li = pow(ns(u * 7.0 + ps), 5.0) * smoothstep(1.0, 0.15, r) * (1.0 - smoothstep(0.0, 0.30, pb)), fora = smoothstep(1.0, 0.8, r);
		o = vec4(k * m + vec3(0.55, 0.20, 1.0) * (li * 1.3 + exp(-r * r * 6.0) * (1.0 - smoothstep(0.0, 0.35, pb)) * 0.8) * fora, m * 0.92) * pa;
	} else if (modo < 29.0) {
		float x = (1.0 - q.x) * 0.5, y = q.y + (ns(vec2(x * 5.0 + TIME * 9.0, ps)) - 0.5) * 0.75 * x;
		float n = fbm(vec2(x * 3.6 + TIME * 5.5, y * 2.4 + ps)), n2 = fbm(vec2(x * 8.0 + TIME * 9.0, y * 5.0 + ps * 2.0));
		float lg = 0.50 * sqrt(clamp(x / 0.16, 0.0, 1.0)) * (1.0 - x * 0.62), d = abs(y) / max(lg, 0.02);
		float f = smoothstep(1.15, 0.25, d + (n - 0.5) * 1.1 + (n2 - 0.5) * 0.5) * smoothstep(1.0, 0.35, x + (n2 - 0.5) * 0.7) * smoothstep(0.0, 0.05, x) * smoothstep(1.0, 0.86, abs(q.y)) * smoothstep(1.0, 0.92, x);
		float qt = clamp(1.02 - x * 0.95 - d * 0.42 + (n2 - 0.5) * 1.7, 0.0, 1.0);
		vec3 k = mix(vec3(0.030, 0.008, 0.055), vec3(0.44, 0.07, 0.92), smoothstep(0.12, 0.52, qt)); k = mix(k, vec3(0.93, 0.72, 1.0), smoothstep(0.66, 1.0, qt));
		o = vec4(k * f, f * 0.80) * pa;
	} else if (modo < 30.5) {
		// fumaça girando; a borda é redonda e se dissolve antes de chegar ao limite do quadro
		float ab = max(pb, 0.02); vec2 e = vec2(q.x, q.y > 0.0 ? q.y / 1.02 : q.y / 0.56) / (0.66 * ab); float r = length(e), hz = sqrt(max(0.0, 1.0 - min(r * r, 0.98)));
		vec2 g = vec2(q.x, q.y * (q.y > 0.0 ? 0.95 : 1.7)) * (1.25 - 0.35 * hz); float gi = TIME * 0.32 + 2.2 * (1.0 - min(r, 1.4));
		vec2 w = mat2(vec2(cos(gi), sin(gi)), vec2(-sin(gi), cos(gi))) * g;
		float n = fbm(w * 3.1 + ps), n2 = fbm(w * 6.4 - n * 2.2 + ps * 2.0 + TIME * 0.15), n3 = fbm(w * 12.0 + n2 * 2.0), d = r + (n - 0.5) * 0.62 + (n2 - 0.5) * 0.26;
		float dens = 1.0 - smoothstep(0.42, 1.32, d); dens *= dens * (3.0 - 2.0 * dens) * 0.35 + 0.65; dens *= 1.0 - smoothstep(0.62, 0.97, length(q));
		float fi = pow(max(0.0, 1.0 - abs(n2 - 0.5) * 6.0), 3.0) * smoothstep(0.25, 0.95, r), bx = (d - 0.90) * 3.2, bo = exp(-bx * bx);
		vec3 k = mix(vec3(0.006, 0.003, 0.012), vec3(0.060, 0.016, 0.110), smoothstep(0.42, 0.72, n3)) + vec3(0.34, 0.07, 0.72) * fi * 0.62 + vec3(0.30, 0.07, 0.62) * bo * (0.20 + 0.55 * n2);
		float al = dens * (pl > 0.0 ? mix(0.46, 0.90, smoothstep(0.30, 0.92, r)) : 0.95) * pa;
		o = vec4(k * al * (pl > 0.0 ? 1.05 : 0.9), al);
	} else {
		q.y += q.x * q.x * 0.22 - 0.10; float w = 0.34 * sqrt(max(0.0, 1.0 - pow(abs(q.x), 3.0))) * (q.x < -0.62 ? 0.12 : 1.0) * (0.8 + 0.2 * q.x), d = abs(q.y);
		float ra = smoothstep(0.12, 0.0, ns(vec2(q.x * 7.0 + d * 5.0, ps)) - 0.10) * step(0.12, d), m = smoothstep(w, w - 0.07, d + ra * 0.10), ei = smoothstep(0.055, 0.015, d) * step(abs(q.x), 0.97);
		vec3 k = vec3(0.020, 0.012, 0.034) + vec3(0.20, 0.10, 0.38) * (0.5 + 0.5 * sin((q.x * 2.2 + d * 3.0) * 16.0)) * 0.35 + vec3(0.45, 0.34, 0.62) * ei * 0.6; m = max(m, ei);
		o = vec4(k * m, m) * pa;
	}
	COLOR = o;
}
