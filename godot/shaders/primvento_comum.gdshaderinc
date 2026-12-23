// Base das primordiais de Vento (prompts/previa-primordial-vento-isometrico.html): Vento e Raio juntos.
#include "res://shaders/vento_comum.gdshaderinc"
#define COM_VENTO
#include "res://shaders/raio_comum.gdshaderinc"
vec4 pre(vec4 c) { return vec4(c.rgb * c.a, c.a); }
// pinta uma cor já multiplicada pelo alfa
void por(inout vec4 s, vec4 f, float a) { s.rgb = s.rgb * (1.0 - f.a * a) + f.rgb * a; s.a = s.a * (1.0 - f.a * a) + f.a * a; }
void clarao(inout vec4 s, vec2 p, vec3 k, float r, float f) { if (f > 0.0) s.rgb += k * exp(-length(p) * r) * f; }
vec4 celula(sampler2D tx, vec2 q, vec2 g, float n) {
	if (q.x < 0.004 || q.x > 0.996 || q.y < 0.004 || q.y > 0.996) return vec4(0.0);
	return pre(textureLod(tx, (vec2(mod(n, g.x), floor(n / g.x + 0.001)) + q) / g, 0.0));
}
// meia fita sem emenda na lateral
void meiaFita(inout vec4 s, vec2 p, vec2 c, float rx, float ry, float tomba, float fase, float vao, float larg, float forca_, float lado_) {
	vec2 q = rot(tomba) * (p - c);
	fita(s, p, c, rx, ry, tomba, fase, vao, larg, forca_ * smoothstep(0.02, 0.42, abs(q.y) / ry), lado_);
}
// raio colorido
void fioC(inout vec4 s, float d, float w, float f, vec3 k) {
	float px = pixel();
	w = max(min(w, 0.0032) + max(w - 0.0032, 0.0) * 0.48, px * 0.55);
	if (d > w * 16.0 + 0.06) return;
	float ap = smoothstep(w * 16.0 + 0.06, w * 8.0 + 0.02, d);
	soma(s, k * exp(-d / (w * 3.4 + 0.007)) * 0.42 * f * ap);
	over(s, k, smoothstep(w * 1.8 + px, w * 1.8 - px, d) * f * 0.9);
	over(s, mix(k, vec3(1.0), 0.55), smoothstep(w * 1.15 + px, w * 1.15 - px, d) * f);
	over(s, vec3(1.0), smoothstep(w * 0.6 + px * 0.7, w * 0.6 - px * 0.7, d) * f);
}
void raioC(inout vec4 s, vec2 p, vec2 a, vec2 b, float w, float amp, float f, float sem, vec3 k) {
	if (f <= 0.0) return;
	vec2 ab = b - a;
	float L = length(ab);
	if (L < 0.02) return;
	vec2 d = ab / L, q = p - a;
	float x = dot(q, d), y = dot(q, vec2(-d.y, d.x)), alc = amp + 0.13;
	if (x < -0.04 || x > L + 0.03 || abs(y) > alc) return;
	float pis = floor(T * 15.0) * 7.31 + sem, k1 = clamp(x / L, 0.0, 1.0);
	f *= smoothstep(-0.04, 0.0, x) * smoothstep(L + 0.03, L, x) * smoothstep(alc, alc * 0.6, abs(y));
	float dt = max(abs(y - quebra(x, pis) * amp * smoothstep(0.0, 0.12, k1) * smoothstep(1.0, 0.88, k1)) * 0.8, max(-x, x - L)), ga = 1e3;
	for (int j = 0; j < 2; j++) {
		float n = floor(x / 0.07) - float(j);
		if (n < 0.0) continue;
		float x0 = (n + hash(vec2(n, pis))) * 0.07, v = x - x0, len = 0.05 + 0.11 * hash(vec2(n, pis + 2.0));
		if (x0 > L * 0.92 || v < 0.0 || v > len) continue;
		float lad = hash(vec2(n, pis + 4.0)) < 0.5 ? -1.0 : 1.0, k0 = x0 / L;
		float yb = quebra(x0, pis) * amp * smoothstep(0.0, 0.12, k0) * smoothstep(1.0, 0.88, k0) + lad * (0.4 + hash(vec2(n, pis + 6.0))) * v + (quina(v, n * 9.0 + pis) - quina(0.0, n * 9.0 + pis)) * 0.03;
		ga = min(ga, abs(y - yb) * 0.68 + v / len * w * 0.45);
	}
	fioC(s, ga, w * 0.25, f * 0.85, k);
	fioC(s, dt, w * (1.0 - 0.3 * k1), f, k);
}
vec3 matiz(float i) {
	i = mod(i, 5.0);
	return i < 0.5 ? vec3(0.62, 0.28, 1.0) : i < 1.5 ? vec3(0.22, 0.82, 1.0) : i < 2.5 ? vec3(1.0, 0.22, 0.68) : i < 3.5 ? vec3(0.42, 1.0, 0.50) : vec3(1.0, 0.60, 0.18);
}
// folhas presas num redemoinho: lado_ 1 = metade de trás, -1 = da frente
void folhasGira(inout vec4 s, vec2 p, vec2 c, float R, float alt, float vel_, float f, float lado_, float sem) {
	if (f <= 0.0) return;
	for (int i = 0; i < 13; i++) {
		float fi = float(i) + sem, h = fract(hash(vec2(fi, 1.0)) + T * (0.10 + 0.12 * hash(vec2(fi, 2.0)))), an = fi * 2.4 + T * vel_ * (1.2 - 0.5 * h);
		if (sin(an) * lado_ < 0.0) continue;
		float r = R * (0.75 + 0.5 * hash(vec2(fi, 3.0)) + 0.25 * h);
		folha(s, p, c + vec2(cos(an) * r, sin(an) * r * 0.5 + h * alt), an * 2.0 + fi, 0.014 + 0.012 * hash(vec2(fi, 4.0)), f * smoothstep(0.0, 0.1, h) * smoothstep(1.0, 0.8, h), fi);
	}
}
// ouro da nuvem voadora, em degraus de anime
vec3 ouro(float l) {
	vec3 c = vec3(0.60, 0.37, 0.10);
	c = mix(c, vec3(0.84, 0.60, 0.17), smoothstep(-0.47, -0.40, l));
	c = mix(c, vec3(0.965, 0.80, 0.29), smoothstep(-0.07, 0.02, l));
	c = mix(c, vec3(0.995, 0.92, 0.48), smoothstep(0.32, 0.40, l));
	return mix(c, vec3(1.0, 0.985, 0.78), smoothstep(0.72, 0.80, l));
}
void gomo(inout vec4 s, vec2 p, vec2 c, float r, float f) {
	if (f <= 0.0 || r < 0.001) return;
	vec2 q = (p - c) / r;
	float d = length(q);
	if (d > 1.1) return;
	float l = dot(q, vec2(-0.45, 0.70)) + 0.34 + 0.22 * (1.0 - d * d), px = 0.0016 / r;
	vec3 k = mix(ouro(l), vec3(0.66, 0.40, 0.10), smoothstep(0.86, 0.96, d) * 0.8);
	float e = fract(d * 1.6 - atan(q.y, q.x) / 6.283), tr = smoothstep(0.10, 0.03, min(e, 1.0 - e)) * smoothstep(0.78, 0.62, d) * smoothstep(0.05, 0.2, d) * smoothstep(0.018, 0.026, r);
	over(s, mix(k, vec3(0.66, 0.40, 0.10), tr * 0.7), smoothstep(1.0 + px, 1.0 - px, d) * f);
}
