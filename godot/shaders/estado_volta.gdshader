// Em volta do monstro ou do jogador, atrás (frente = 0) e na frente (frente = 1): poça e fitas de água, geada no chão, redemoinho do
// atordoado, veneno, fumaça e brasas, faíscas que correm no chão, teia que prende, poeira. Medidas em alturas do corpo, y para cima.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float escala = 90.0;      // pixels por altura de corpo
uniform float larg = 0.24;        // meia largura do corpo
uniform float modo = 0.0;
uniform float frente = 0.0;
uniform float forca = 1.0;
uniform float sem = 2.3;
uniform vec3 cor1 = vec3(1.0, 0.55, 0.12);
uniform vec3 cor2 = vec3(1.0, 0.93, 0.70);
varying vec2 vp;
void vertex() { vp = VERTEX; }
vec3 agua(float h) {
	vec3 c = mix(vec3(0.01, 0.07, 0.28), vec3(0.01, 0.24, 0.64), smoothstep(0.04, 0.20, h));
	c = mix(c, vec3(0.03, 0.50, 0.90), smoothstep(0.24, 0.38, h));
	c = mix(c, vec3(0.20, 0.78, 0.99), smoothstep(0.46, 0.60, h));
	return mix(c, vec3(0.94, 1.0, 1.0), smoothstep(0.68, 0.92, h));
}
// arco de fita em volta do corpo: devolve (distância em larguras, posição na volta, fundura)
vec3 volta(vec2 p, float y0, float R, float incl, float grosso) {
	float x = p.x / R;
	if (abs(x) >= 1.0) return vec3(9.0, 0.0, 0.0);
	float z = sqrt(1.0 - x * x), y = y0 + incl * x - z * R * 0.42 * (frente * 2.0 - 1.0);
	float g = grosso * (0.30 + 0.70 * (0.5 + 0.5 * z * (frente * 2.0 - 1.0)));
	return vec3((p.y - y) / g, asin(x) * (frente * 2.0 - 1.0), z);
}
// beira de poça: redonda, com ondulação mansa (sem pontas)
float beira(vec2 q, float s) { float l = max(length(q), 0.0001); vec2 d = q / l; return l + (ns(d * 1.5 + s) - 0.5) * 0.30 + (ns(d * 3.6 + s * 3.0) - 0.5) * 0.09; }
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / escala;
	vec4 o = vec4(0.0);
	float T = TIME;
	if (modo < 0.5) {
		// 0 água
		if (frente < 0.5) {
			vec2 g = p * vec2(1.0, 2.0) / (larg * 2.0);
			float l = beira(g, sem), n = fbm(g * 2.2 + vec2(T * 0.25, sem)), m = smoothstep(1.0, 0.86, l) * forca;
			float on = pow(0.5 + 0.5 * sin(length(g) * 17.0 - T * 5.5 + n * 3.0), 6.0);
			over(o, mix(vec3(0.004, 0.030, 0.10), vec3(0.02, 0.24, 0.52), smoothstep(0.35, 0.72, n)), m * 0.66);
			o.rgb += (vec3(0.35, 0.80, 1.0) * on * 0.42 * smoothstep(1.0, 0.45, l) + vec3(0.75, 0.96, 1.0) * smoothstep(0.09, 0.0, abs(l - 0.93)) * 0.62 * smoothstep(0.35, 0.6, n)) * forca;
		}
		for (int i = 0; i < 3; i++) {
			float k = float(i), R = larg * (1.42 - 0.16 * k), s2 = mod(k, 2.0) * 2.0 - 1.0;
			vec3 v = volta(p, 0.13 + 0.20 * k + 0.018 * sin(T * 2.3 + k * 2.0), R, 0.16 * s2, 0.052 - 0.008 * k);
			if (abs(v.x) < 3.0) {
				float n = fbm(vec2(v.y * 3.4 - T * 4.2 * s2 + k * 7.0 + sem, v.x * 0.9 + k)), n2 = fbm(vec2(v.y * 8.0 - T * 7.0 * s2 + sem, v.x * 1.7 - k));
				float h = (1.0 - abs(v.x)) * 0.85 + (n - 0.47) * 1.9 - 0.10 - (1.0 - forca), m = smoothstep(0.0, 0.09, h) * smoothstep(0.0, 0.30, v.z);
				o.rgb += vec3(0.0, 0.30, 0.75) * 0.22 * smoothstep(-0.55, 0.0, h) * (1.0 - smoothstep(0.0, 0.12, h)) * forca;
				over(o, agua(h * 0.55 + (n2 - 0.35) * 0.85), m * (frente > 0.5 ? 0.90 : 0.70) * forca);
				o.rgb += vec3(0.80, 0.97, 1.0) * smoothstep(0.07, 0.0, abs(h - 0.05)) * 0.60 * m * forca;
			}
		}
	} else if (modo < 1.5) {
		// 1 geada no chão e bafo gelado
		vec2 g = p * vec2(1.0, 2.0) / (larg * 2.3);
		float r = length(g);
		if (frente < 0.5) {
			float n = fbm(g * 2.6 + sem), l = r + (n - 0.5) * 0.85, m = smoothstep(0.95, 0.35, l) * forca;
			float w = ns(g * 5.0 + n * 3.0 + sem), fe = pow(max(0.0, 1.0 - abs(w - 0.5) * 5.5), 2.0) * smoothstep(0.35, 0.65, fbm(g * 9.0 - sem));
			over(o, mix(vec3(0.30, 0.58, 0.88), vec3(0.92, 0.98, 1.0), smoothstep(0.38, 0.70, n + fe * 0.3)), m * m * 0.66);
			o.rgb += vec3(0.65, 0.92, 1.0) * fe * m * m * 0.30;
		} else {
			float n = fbm(vec2(p.x * 5.0 + T * 0.35, p.y * 8.0 - T * 0.22) + sem), m = smoothstep(1.0, 0.1, length(p * vec2(1.0, 3.6) / (larg * 2.4) - vec2(0.0, 0.14)));
			over(o, vec3(0.72, 0.90, 1.0), m * smoothstep(0.38, 0.75, n) * 0.46 * forca);
		}
	} else if (modo < 2.5) {
		// 2 atordoado: cometas de luz rodando em volta da cabeça, com poeira brilhante
		for (int j = 0; j < 2; j++) {
			float k = float(j), R = larg * (1.05 - 0.30 * k) + 0.05, inc = 0.16 * (1.0 - 2.0 * k), sp = (1.0 - 1.9 * k);
			vec2 c = vec2(0.0, 1.06 + 0.075 * k), d = p - c; d.y -= d.x * inc; d.y *= 2.7;
			float l = length(d), an = atan(d.y, d.x), lado = frente > 0.5 ? smoothstep(0.02, -0.02, d.y) : smoothstep(-0.02, 0.02, d.y);
			float w = fract((an / 6.28318 - T * 0.72 * sp) * 3.0 * sign(sp)), rab = pow(1.0 - w, 2.2);
			float n = fbm(vec2(an * 3.0 - T * 4.0 * sp, l * 22.0) + sem), dd = abs(l - R - (n - 0.47) * 0.05) / (0.012 + 0.034 * rab);
			o.rgb += (cor1 * exp(-dd * dd * 0.55) * rab * 1.15 + cor2 * exp(-dd * dd * 3.5) * rab * rab * 1.1 + cor1 * exp(-dd * 0.9) * rab * 0.18) * lado * forca;
			over(o, cor1 * 0.10, exp(-dd * dd * 0.4) * rab * 0.30 * lado * forca);
			for (int i = 0; i < 3; i++) {
				float th = (float(i) / 3.0 + T * 0.72 * sp) * 6.28318; vec2 h = vec2(cos(th), sin(th)) * R; vec2 e = d - h;
				float li = step(0.0, (frente * 2.0 - 1.0) * -h.y); e.y /= 2.7;
				o.rgb += (cor2 * (exp(-dot(e, e) * 5200.0) * 1.5 + 0.0009 / (abs(e.x) * 1.0 + 0.012) * exp(-abs(e.y) * 160.0) * 6.0 * exp(-abs(e.x) * 26.0) + 0.0009 / (abs(e.y) + 0.012) * exp(-abs(e.x) * 160.0) * 6.0 * exp(-abs(e.y) * 26.0)) + cor1 * exp(-length(e) * 34.0) * 0.55) * li * forca * (1.0 - 0.35 * k);
			}
		}
	} else if (modo < 3.5) {
		// 3 veneno: poça borbulhando e vapor que sobe torcido
		vec2 g = p * vec2(1.0, 2.0) / (larg * 1.9);
		if (frente < 0.5) {
			float l = beira(g, sem), n = fbm(g * 2.6 + vec2(sem, T * 0.3)), m = smoothstep(1.0, 0.82, l) * forca;
			over(o, mix(vec3(0.010, 0.035, 0.004), vec3(0.16, 0.36, 0.03), smoothstep(0.38, 0.70, n)), m * 0.74);
			o.rgb += vec3(0.55, 0.95, 0.12) * (smoothstep(0.10, 0.0, abs(l - 0.90)) * 0.35 + pow(max(0.0, 1.0 - abs(n - 0.50) * 9.0), 2.0) * 0.30 * m) * forca;
		}
		vec2 b = vec2(p.x / (larg * 1.9), p.y / 1.15);
		float w = b.x + 0.28 * sin(p.y * 6.0 - T * 1.8 + frente * 2.4) * b.y, n = fbm(vec2(w * 3.0 + sem + frente * 5.0, p.y * 3.4 - T * 0.9)), n2 = fbm(vec2(w * 7.0 - sem, p.y * 7.0 - T * 1.6));
		float m = smoothstep(1.0, 0.2, abs(w)) * smoothstep(0.0, 0.12, b.y) * smoothstep(1.0, 0.45, b.y) * smoothstep(0.44, 0.74, n * 0.65 + n2 * 0.38);
		over(o, mix(vec3(0.045, 0.10, 0.012), vec3(0.46, 0.80, 0.10), smoothstep(0.45, 0.75, n2)), m * 0.52 * forca);
		vec2 q = p * vec2(15.0, 11.0); q.y -= T * 2.4 * (0.7 + 0.6 * hash_n(vec2(floor(q.x), sem))); vec2 id = floor(q), c = fract(q) - 0.5 - (sorteio2(id) - 0.5) * 0.4; float r = 0.10 + 0.20 * hash_n(id + 3.0), d = length(c);
		float li = step(0.66, hash_n(id - sem)) * smoothstep(larg * 1.5, larg * 0.7, abs(p.x)) * smoothstep(0.02, 0.10, p.y) * smoothstep(1.05, 0.7, p.y) * forca;
		o.rgb += (vec3(0.50, 0.95, 0.15) * smoothstep(0.07, 0.0, abs(d - r)) * 0.8 + vec3(0.95, 1.0, 0.75) * smoothstep(0.08, 0.0, length(c - vec2(-r, r) * 0.45)) * 0.9) * li;
	} else if (modo < 4.5) {
		// 4 fumaça escura e brasas subindo do corpo em chamas
		vec2 b = vec2(p.x / (larg * 2.1), (p.y - 0.40) / 1.10);
		float w = b.x + 0.22 * sin(p.y * 4.0 - T * 1.5 + sem) * max(b.y, 0.0), n = fbm(vec2(w * 2.6 + sem, p.y * 2.6 - T * 1.1)), n2 = fbm(vec2(w * 6.0 - sem, p.y * 5.6 - T * 1.9));
		float m = smoothstep(1.0, 0.15, abs(w)) * smoothstep(0.0, 0.30, b.y) * smoothstep(1.0, 0.40, b.y) * smoothstep(0.42, 0.74, n * 0.7 + n2 * 0.32);
		over(o, mix(vec3(0.020, 0.012, 0.012), vec3(0.30, 0.085, 0.030), smoothstep(0.55, 0.05, b.y) * smoothstep(0.4, 0.7, n2)), m * 0.42 * forca);
		if (frente > 0.5) {
			vec2 q = p * vec2(17.0, 12.0) + vec2(sin(p.y * 7.0 + T * 2.0) * 0.8, 0.0); q.y -= T * 6.0 * (0.7 + 0.6 * hash_n(vec2(floor(q.x), sem))); vec2 id = floor(q), c = fract(q) - 0.5 - (sorteio2(id) - 0.5) * 0.5;
			float li = step(0.70, hash_n(id - sem)) * smoothstep(larg * 1.7, larg * 0.6, abs(p.x)) * smoothstep(0.05, 0.3, p.y) * smoothstep(1.55, 0.9, p.y) * forca;
			o.rgb += (vec3(1.0, 0.42, 0.06) * smoothstep(0.26, 0.0, length(c)) * 0.7 + vec3(1.0, 0.92, 0.6) * smoothstep(0.09, 0.0, length(c))) * li;
		}
		vec2 g = p * vec2(1.0, 2.0) / (larg * 2.4); if (frente < 0.5) o.rgb += vec3(1.0, 0.34, 0.05) * exp(-dot(g, g) * 3.0) * 0.30 * forca * (0.85 + 0.15 * sin(T * 13.0 + sem));
	} else if (modo < 5.5) {
		// 5 faíscas correndo no chão em volta dos pés
		vec2 g = p * vec2(1.0, 2.0) / (larg * 2.3); float pa = floor(T * 14.0), r = length(g);
		vec2 w = g + (vec2(ns(g * 4.0 + pa * 3.7), ns(g * 4.0 - pa * 2.1)) - 0.5) * 0.35; float an = atan(w.y, w.x), r1 = 1.0 - abs(2.0 * ns(vec2(an * 2.2 + pa * 1.3, r * 1.4 + pa)) - 1.0);
		float at = smoothstep(1.0, 0.35, r) * smoothstep(0.10, 0.25, r) * step(frente < 0.5 ? -0.02 : -9.0, g.y) * step(frente < 0.5 ? -9.0 : -9.0, g.y) * (frente > 0.5 ? step(g.y, -0.02) : 1.0);
		o.rgb += (vec3(0.40, 0.30, 1.0) * smoothstep(0.72, 0.98, r1) * 0.50 + vec3(0.92, 0.94, 1.0) * smoothstep(0.93, 0.99, r1)) * at * forca;
		if (frente < 0.5) o.rgb += vec3(0.38, 0.32, 1.0) * exp(-r * r * 3.0) * 0.26 * forca * (0.6 + 0.4 * hash_n(vec2(pa, sem)));
	} else if (modo < 6.5) {
		// 6 teia: fios brancos dando a volta nas pernas e esticados até o chão
		float st = 0.0, bv = 0.0;
		for (int i = 0; i < 6; i++) {
			float k = float(i), s2 = mod(k, 2.0) * 2.0 - 1.0; vec3 v = volta(p, 0.10 + 0.088 * k, larg * (1.02 + 0.10 * sin(k * 2.4)), (0.10 + 0.07 * hash_n(vec2(k, 1.0))) * s2, 0.030);
			if (abs(v.x) < 2.0) { float n = ns(vec2(v.y * 9.0 + k * 5.0, v.x * 2.0)); for (int j = 0; j < 3; j++) { float y = v.x + (float(j) - 1.0) * 0.62 + sin(v.y * 5.0 + float(j) * 2.0 + k) * 0.32; st = max(st, smoothstep(0.24, 0.05, abs(y)) * (0.55 + 0.45 * n)); } bv = max(bv, smoothstep(1.3, 0.2, abs(v.x)) * smoothstep(0.42, 0.7, n)); }
		}
		for (int i = 0; i < 7; i++) {
			float an = float(i) * 0.8976 + 0.4; vec2 c = vec2(cos(an) * larg * 2.1, sin(an) * larg * 0.95); if ((c.y > 0.0) == (frente > 0.5)) continue;
			vec2 a = vec2(cos(an) * larg * 0.75, 0.22 + 0.05 * float(i)), ab = c - a; float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0); vec2 e = p - a - ab * h; e.y += 0.035 * sin(h * 3.1416);
			st = max(st, smoothstep(0.017, 0.006, length(e)) * 0.80); st = max(st, smoothstep(0.05, 0.0, length((p - c) * vec2(1.0, 2.0))) * 0.5);
		}
		over(o, vec3(0.58, 0.60, 0.66), bv * 0.40 * forca); over(o, vec3(0.93, 0.94, 0.98), st * 0.92 * forca); o.rgb += vec3(0.5, 0.55, 0.7) * st * st * 0.18 * forca;
	} else {
		// 7 poeira rodando rente ao chão
		for (int i = 0; i < 2; i++) {
			float k = float(i); vec3 v = volta(p, 0.10 + 0.13 * k, larg * (1.65 - 0.2 * k), 0.05 * (1.0 - 2.0 * k), 0.105);
			if (abs(v.x) < 2.5) { float n = fbm(vec2(v.y * 2.4 - T * 2.0 + k * 4.0 + sem, v.x * 1.1)), h = 1.0 - abs(v.x) * 0.75 + (n - 0.47) * 2.2 - 0.45; over(o, mix(vec3(0.20, 0.145, 0.095), vec3(0.72, 0.57, 0.39), smoothstep(0.0, 0.8, h)), smoothstep(0.0, 0.55, h) * smoothstep(0.0, 0.45, v.z) * 0.55 * forca); }
		}
	}
	COLOR = o * smoothstep(0.0, 0.04, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
}
