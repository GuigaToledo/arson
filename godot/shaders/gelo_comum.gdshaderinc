// Base das magias de Gelo (prompts/previa-gelo-isometrico.html). Usa o ruído da base do Fogo.
// Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
#include "res://shaders/fogo_comum.gdshaderinc"
const vec3 NEVE = vec3(0.94, 0.99, 1.0);
uniform sampler2D cristais : filter_linear;   // 4 modelos de cristal lado a lado (base em v = 0)
vec2 plano(vec2 p, vec2 c) { return (p - c) * vec2(1.0, 2.0); }

// cristal de `base` na direção `eixo`
void cristal(inout vec4 s, vec2 p, vec2 base, vec2 eixo, float comp, float larg, float alfa, float sem) {
	if (alfa <= 0.0 || comp < 0.006) return;
	vec2 q = p - base;
	float y = dot(q, eixo) / comp, x = dot(q, vec2(-eixo.y, eixo.x));
	if (y < -0.25 || y > 1.25 || abs(x) > larg * 3.0) return;
	soma(s, vec3(0.14, 0.5, 0.95) * 0.06 * exp(-max(abs(x) - larg, 0.0) / (larg * 0.7)) * alfa * smoothstep(3.0, 1.8, abs(x) / larg) * smoothstep(-0.25, -0.02, y) * smoothstep(1.25, 0.95, y));
	float uu = x / (larg * 2.6) + 0.5, v = (y + 0.1) / 1.25;
	if (uu <= 0.0 || uu >= 1.0 || v <= 0.0 || v >= 1.0) return;
	float modelo = step(0.66, hash(vec2(sem, 9.0))) * 2.0 + step(0.5, hash(vec2(sem, 4.0)));
	vec4 c = textureLod(cristais, vec2((modelo + clamp(uu, 0.004, 0.996)) * 0.25, v), 0.0);
	over(s, c.rgb, c.a * alfa);
	soma(s, vec3(0.5, 0.7, 0.8) * pow(max(0.0, sin(y * 3.5 - t * 3.0 + sem * 2.0)), 22.0) * c.a * alfa * 0.6);
}
// leque de cristais nascendo de um ponto
void touceira(inout vec4 s, vec2 p, vec2 c, float alt, float cresce, float alfa, float sem) {
	if (cresce <= 0.0 || alfa <= 0.0) return;
	vec2 q = p - c;
	if (abs(q.x) > alt * 1.5 || q.y > alt * 1.5 || q.y < -alt * 0.6) return;
	for (int i = 0; i < 6; i++) {
		float fi = float(i), r = hash(vec2(sem, fi));
		float an = (i == 0 ? 0.0 : (i % 2 == 1 ? 1.0 : -1.0) * (0.2 + 0.23 * fi)) + (r - 0.5) * 0.22;
		float comp = alt * (i == 0 ? 1.0 : max(0.3, 1.0 - fi * 0.12) * (0.7 + 0.55 * hash(vec2(fi, sem + 3.0))));
		float k = clamp(cresce * 1.5 - fi * 0.06, 0.0, 1.0);
		cristal(s, p, c + vec2(sin(an) * alt * 0.13, -0.012 * abs(sin(an))), vec2(sin(an), cos(an)), comp * k, comp * 0.12 + alt * 0.018, alfa, sem + fi * 3.0);
	}
}
float segm(vec2 p, vec2 a, vec2 b, float w0, float w1) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return mix(w0, w1, h) - length(pa - ba * h);
}
// floco dendrítico de seis braços
void floco(inout vec4 s, vec2 p, vec2 c, float R, float giro, vec2 esc, float cresce, float alfa, float sem) {
	if (alfa <= 0.0 || cresce <= 0.0 || R < 0.004) return;
	vec2 q = (p - c) / esc;
	float r = length(q);
	if (r > R * 1.45) return;
	q = gira(giro) * q;
	float k = mod(atan(q.y, q.x) + 0.5236, 1.0472) - 0.5236;
	vec2 f = vec2(cos(k), abs(sin(k))) * r / R;
	float m = segm(f, vec2(0.0), vec2(cresce, 0.0), 0.05, 0.012), nerv = segm(f, vec2(0.0), vec2(cresce * 0.96, 0.0), 0.009, 0.002);
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		float x = 0.27 + 0.15 * fi + (hash(vec2(sem, fi)) - 0.5) * 0.05;
		float g = clamp((cresce - x) * 3.0, 0.0, 1.0);
		if (g <= 0.0) continue;
		float L = (0.36 - 0.055 * fi) * (0.55 + 0.8 * hash(vec2(fi, sem + 2.0))) * g;
		vec2 b0 = vec2(x, 0.0), b1 = b0 + vec2(0.5, 0.866) * L;
		m = max(m, segm(f, b0, b1, 0.034, 0.008));
		nerv = max(nerv, segm(f, b0, b1, 0.006, 0.001));
		vec2 t0 = mix(b0, b1, 0.5), t1 = mix(b0, b1, 0.8);
		m = max(m, segm(f, t0, t0 + vec2(L * 0.42, 0.0), 0.018, 0.004));
		m = max(m, segm(f, t1, t1 + vec2(L * 0.22, 0.0), 0.012, 0.003));
	}
	float hex = f.x * 0.866 + f.y * 0.5, placa = 0.23 * min(cresce * 2.0, 1.0) - hex;
	m = max(m, placa);
	float px = 0.0022 / (R * min(esc.x, esc.y));
	soma(s, vec3(0.12, 0.55, 1.0) * 0.22 * exp(-max(-m, 0.0) * 20.0) * alfa);
	float dentro = smoothstep(-px, px, m);
	if (dentro <= 0.0) return;
	vec3 c_ = mix(vec3(0.3, 0.62, 0.9), vec3(0.7, 0.92, 1.0), noise(f * 9.0 + sem));
	c_ += cos(6.283 * (f.x * 1.6 + f.y * 3.0) + vec3(0.0, 2.1, 4.2)) * 0.07;
	c_ = mix(c_, vec3(0.04, 0.2, 0.45), smoothstep(0.022, 0.012, abs(m - 0.022)) * 0.55);
	c_ = mix(c_, NEVE, smoothstep(px * 2.5, 0.0, m));
	c_ = mix(c_, NEVE, smoothstep(-0.004, 0.003, nerv));
	if (placa > 0.0) {
		c_ = mix(c_, NEVE, smoothstep(0.009, 0.0, min(abs(hex - 0.15), abs(hex - 0.085))));
		c_ = mix(c_, vec3(0.03, 0.18, 0.42), smoothstep(0.008, 0.0, abs(hex - 0.118)) * 0.8);
	}
	over(s, c_, dentro * alfa * (0.66 + 0.34 * smoothstep(0.035, 0.0, m)));
}
// geada em samambaia no chão
void samambaia(inout vec4 s, vec2 p, vec2 c, float r, float forca, float sem) {
	if (r <= 0.01 || forca <= 0.0) return;
	vec2 q = plano(p, c);
	if (length(q) > r * 1.35) return;
	float tudo = 0.0, osso = 0.0;
	for (int i = 0; i < 9; i++) {
		float fi = float(i);
		float an = fi * 0.698 + (hash(vec2(fi, sem)) - 0.5) * 0.55;
		vec2 e = vec2(cos(an), sin(an));
		float uu = dot(q, e), v = dot(q, vec2(-e.y, e.x));
		float L = r * (0.62 + 0.62 * hash(vec2(fi, sem + 1.0)));
		if (uu < 0.0 || uu > L) continue;
		v -= (hash(vec2(fi, sem + 2.0)) - 0.5) * 1.3 * uu * uu / L;
		float k = uu / L, av = abs(v);
		float bl = L * 0.24 * (1.0 - k) * smoothstep(0.0, 0.2, k) + 0.008;
		osso = max(osso, smoothstep(0.006 * (1.0 - k) + 0.0022, 0.0, av));
		if (av < bl) {
			float w = uu - av * 0.75 - av * av * 2.2;
			float cel = abs(fract(w * 46.0 + hash(vec2(fi, 7.0)) + (v > 0.0 ? 0.5 : 0.0)) - 0.5);
			float pluma = smoothstep(0.27, 0.08, cel + av / bl * 0.17);
			float fio = smoothstep(0.3, 0.05, abs(fract((av + w * 0.45) * 120.0) - 0.5));
			tudo = max(tudo, (pluma * 0.75 + fio * pluma * 0.5) * smoothstep(bl, bl * 0.45, av));
		}
	}
	soma(s, vec3(0.15, 0.55, 1.0) * tudo * forca * 0.18);
	over(s, vec3(0.8, 0.93, 1.0), clamp(tudo, 0.0, 1.0) * forca * 0.85);
	over(s, NEVE, osso * forca);
}
// grãos soltos de neve
float graos(vec2 p, float esc, vec2 vel) {
	vec2 g = p * esc + vel * t, id = floor(g), f = fract(g) - 0.5;
	float h = hash(id + 31.0);
	f -= (vec2(hash(id + 3.0), hash(id + 8.0)) - 0.5) * 0.6;
	return smoothstep(0.2, 0.02, length(f)) * step(0.72, h);
}
// pó de neve: nuvem rasgada, clara em cima e azulada embaixo
void po(inout vec4 s, vec2 p, vec2 c, float rx, float ry, float forca, float sem) {
	if (forca <= 0.0 || rx < 0.01) return;
	vec2 q = (p - c) / vec2(rx, ry);
	float d = length(q);
	if (d > 1.9) return;
	vec2 w = vec2(fbm(q * 2.1 + sem - t * 0.6), fbm(q * 2.1 + sem + 5.0 + t * 0.5)) - 0.5;
	float n = fbm(q * 3.2 + w * 3.0 + sem), dens = (1.0 - d) + (n - 0.5) * 2.4;
	float alto = fbm(q * 3.2 + w * 3.0 + sem + vec2(0.12, -0.18));
	vec3 c_ = mix(vec3(0.45, 0.62, 0.86), vec3(0.97, 0.99, 1.0), clamp(0.55 + (n - alto) * 3.5 + q.y * 0.3, 0.0, 1.0));
	over(s, c_, smoothstep(-0.25, 0.75, dens) * forca * 0.93);
	soma(s, NEVE * graos(p, 95.0, vec2(1.5, 0.6)) * smoothstep(-0.9, 0.3, dens) * forca * 0.8);
}
// jorro de neve em pó de a (cauda) até b (frente)
void rastro_neve(inout vec4 s, vec2 p, vec2 a, vec2 b, float la, float lb, float forca) {
	if (forca <= 0.0) return;
	vec2 ab = b - a;
	float L = length(ab);
	if (L < 0.01) return;
	vec2 d = ab / L, w = p - a;
	float x = dot(w, d) / L, y = dot(w, vec2(-d.y, d.x));
	if (x < -0.05 || x > 1.2) return;
	float larg = mix(la, lb, clamp(x, 0.0, 1.0)), yy = y / max(larg, 0.005);
	if (abs(yy) > 2.4) return;
	vec2 q = vec2(x * L * 13.0 - t * 11.0, yy * 1.6);
	vec2 wv = vec2(fbm(q * 0.7), fbm(q * 0.7 + 9.0)) - 0.5;
	float n = fbm(q + wv * 2.6), n2 = fbm(q + wv * 2.6 + vec2(0.0, -0.3));
	float dens = (1.0 - abs(yy)) + (n - 0.5) * 2.6 - smoothstep(0.82, 1.12, x);
	float al = smoothstep(-0.1, 0.8, dens) * smoothstep(-0.05, 0.35, x);
	vec3 c_ = mix(vec3(0.4, 0.58, 0.85), vec3(0.97, 0.99, 1.0), clamp(0.55 + (n - n2) * 3.0 + n * 0.3, 0.0, 1.0));
	over(s, c_, al * forca * 0.92);
	soma(s, NEVE * graos(vec2(x * L, y), 105.0, vec2(-8.0, 0.0)) * smoothstep(-1.1, 0.2, dens) * smoothstep(-0.05, 0.2, x) * forca * 0.85);
}
// neve acumulando no chão
void monte(inout vec4 s, vec2 p, vec2 c, float r, float forca) {
	if (r <= 0.01 || forca <= 0.0) return;
	vec2 q = plano(p, c);
	float d = length(q);
	if (d > r * 1.5) return;
	float R = r * (1.0 + (fbm(q * 7.0 + 2.0) - 0.5) * 0.9);
	float a = smoothstep(R + 0.03, R - 0.05, d);
	if (a <= 0.0) return;
	float h = fbm(q * 11.0), h2 = fbm(q * 11.0 + vec2(0.16, -0.2));
	vec3 c_ = mix(vec3(0.3, 0.46, 0.74), vec3(0.93, 0.97, 1.0), clamp(0.62 + (h - h2) * 3.2, 0.0, 1.0));
	c_ = mix(c_, vec3(0.28, 0.45, 0.74), smoothstep(R - 0.09, R, d) * 0.45);
	c_ += NEVE * pow(noise(q * 95.0), 9.0) * (1.0 + sin(t * 6.0 + noise(q * 40.0) * 30.0)) * 1.4;
	over(s, c_, a * forca * 0.9);
}
// placa de gelo no chão
void geada(inout vec4 s, vec2 p, vec2 c, float r, float forca) {
	if (r <= 0.005 || forca <= 0.0) return;
	vec2 q = plano(p, c);
	float d = length(q), a = atan(q.y, q.x);
	if (d > r * 1.7) return;
	float R = r * (1.0 + (fbm(vec2(a * 3.0, 2.0)) - 0.5) * 0.6 + (fbm(q * 14.0) - 0.5) * 0.3);
	float dentro = smoothstep(R + 0.02, R - 0.02, d) * forca;
	float racha = 1.0 - smoothstep(0.0, 0.028, abs(fbm(q * 8.0 + 4.0) - 0.5));
	vec3 g = mix(vec3(0.08, 0.3, 0.6), vec3(0.55, 0.82, 0.98), smoothstep(0.3, 0.75, fbm(q * 5.0)));
	g = mix(g, NEVE, racha * 0.85);
	g += vec3(0.3, 0.4, 0.45) * pow(noise(q * 40.0 + t * 0.6), 8.0) * 3.0;
	over(s, g * 0.8, dentro * 0.68);
	soma(s, vec3(0.2, 0.6, 1.0) * exp(-d / max(r * 0.45, 0.01)) * forca * 0.15);
	float ponta = pow(1.0 - abs(2.0 * noise(vec2(a * 14.0, d * 9.0)) - 1.0), 4.0);
	over(s, NEVE, ponta * smoothstep(R * 1.35, R, d) * (1.0 - dentro) * forca * 0.8);
}
