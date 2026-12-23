shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// Relógio Derretido: lava, engrenagens afundadas, mostrador e ponteiros no sentido horário. origem = centro
uniform sampler2D tex_relogio : filter_linear, repeat_disable;
uniform sampler2D tex_rodas : filter_linear, repeat_disable;
uniform float u_k = 0.96;       // escala do mostrador
uniform float u_te = 0.0;       // tempo dentro da área (quase para)
uniform float u_fim = 10.0;     // quando começa a se desfazer
vec4 dente(vec2 q, float i) { if (abs(q.x) > 0.495 || abs(q.y) > 0.495) return vec4(0.0); return pre(textureLod(tex_rodas, vec2((i + q.x + 0.5) / 5.0, 0.5 - q.y), 0.0)); }
void roda(inout vec4 s, vec2 p, vec2 c, float R, float i, float ang, float z, float esp, float alfa) {
	if (length(noplano(p - c - vec2(0.0, z))) > R * 1.9) return;
	mat2 m = rota(ang);
	escurece(s, 0.55 * dente(m * noplano(p - c - vec2(0.02, z - esp * 1.2 - 0.025)) / (2.2 * R), i).a * alfa);
	for (int k = 0; k < 5; k++) {
		float v = float(k) / 4.0;
		vec4 f = dente(m * noplano(p - c - vec2(0.0, z - esp * (1.0 - v))) / (2.2 * R), i);
		f.rgb *= v < 0.99 ? 0.22 + 0.25 * v : 1.05;
		f.rgb += vec3(1.0, 0.25, 0.02) * f.a * (1.0 - v) * 0.55;
		por(s, f, alfa);
	}
}
void ponteiro(inout vec4 s, vec2 p, vec2 c, float R, float i, float ang, float alfa) {
	if (alfa <= 0.0 || length(noplano(p - c)) > R * 1.4) return;
	mat2 m = rota(ang);
	float e = 2.2 * R, br = 0.0;
	escurece(s, 0.75 * alfa * dente(m * noplano(p - c - vec2(0.022, -0.034)) / e, i).a);
	for (int k = 0; k < 6; k++) { float a = float(k) * 1.047; br += dente(m * (noplano(p - c) + vec2(cos(a), sin(a)) * 0.022) / e, i).a; }
	soma(s, AMBAR * br * 0.13 * alfa);
	for (int k = 0; k < 5; k++) {
		float v = float(k) / 4.0;
		vec4 f = dente(m * noplano(p - c - vec2(0.0, -0.014 * (1.0 - v))) / e, i);
		float l = dot(f.rgb, vec3(0.5, 0.4, 0.1));
		f.rgb = v < 0.99 ? vec3(0.36, 0.09, 0.015) * f.a : mix(vec3(0.85, 0.34, 0.05) * f.a, vec3(1.0, 0.92, 0.60) * f.a, smoothstep(0.02, 0.35, l));
		por(s, f, alfa);
	}
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, q = noplano(p);
	float nas = ease3(t), some2 = 1.0 - trecho(t, u_fim, u_fim + 0.5), k = u_k * (0.55 + 0.45 * nas) * (1.0 - 0.12 * trecho(t, u_fim, u_fim + 0.5));
	float d = length(q), a = atan(q.y, q.x), al = nas * some2, sai = clamp(t - u_fim, 0.0, 0.8) * 2.2, te = u_te;
	vec4 s = vec4(0.0);
	// lava em volta, com rachaduras incandescentes
	float r = 1.08 * u_k * nas;
	if (d > k * 0.55 || nas < 1.0) {
		float R = r * (1.0 + (fbm(vec2(cos(a), sin(a)) * 2.3 + vec2(te * 0.21, -te * 0.17)) - 0.5) * 0.55 + (fbm(q * 11.0) - 0.5) * 0.3);
		over(s, vec3(0.0), 0.7 * al * smoothstep(R * 1.4, R, d));
		soma(s, vec3(1.0, 0.34, 0.0) * (1.0 - smoothstep(0.0, 0.035, abs(fbm(q * 7.0 + 3.0) - 0.5))) * smoothstep(R * 1.6, R * 1.02, d) * al * 0.85);
		soma(s, vec3(1.0, 0.27, 0.0) * exp(-max(d - R, 0.0) * 5.0) * 0.35 * al);
		float dentro = smoothstep(R + 0.006, R - 0.006, d);
		if (dentro > 0.0 && d > k * 0.95) over(s, magma(q * 9.0, 0.25, te), dentro * al);
		soma(s, vec3(1.0, 0.78, 0.22) * smoothstep(0.022, 0.0, abs(d - R + 0.01)) * al);
	}
	vec2 b = vec2(0.0, -0.012 * (1.0 - nas)), pb = p - b;
	float db = length(noplano(pb));
	if (db < 0.60 * k + 0.004) {
		vec3 dn = magma(q * 7.0, 0.15, te) * 0.85;
		dn *= 0.45 + 0.55 * smoothstep(0.62 * k, 0.40 * k, length(noplano(pb + vec2(0.0, 0.02))));
		over(s, dn, al);
		float gi = -te * 2.1;
		roda(s, p, b + vec2(-0.22, 0.05) * k, 0.34 * k, 0.0, gi, -0.030, 0.030, al);
		roda(s, p, b + vec2(0.27, 0.09) * k, 0.24 * k, 1.0, -gi * 1.5 + 0.12, -0.026, 0.026, al);
		roda(s, p, b + vec2(0.13, -0.14) * k, 0.22 * k, 1.0, gi * 1.55, -0.018, 0.024, al);
		roda(s, p, b + vec2(-0.19, -0.17) * k, 0.155 * k, 2.0, -gi * 2.2, -0.010, 0.022, al);
		roda(s, p, b + vec2(0.02, 0.20) * k, 0.15 * k, 2.0, gi * 2.3, -0.012, 0.020, al);
		float su = smoothstep(0.50, 0.62, fbm(q * 8.0 + vec2(te * 0.25, 0.0)));
		over(s, magma(q * 7.0, 0.3, te), su * 0.75 * al);
	}
	vec2 w = vec2(pb.x / k / 2.9 + 0.5, 0.5 - pb.y / k / 1.8125);
	if (w.x > 0.002 && w.x < 0.998 && w.y > 0.002 && w.y < 0.998) {
		float da = db / k, rev = nas * 1.7 - 0.15, x = da + (fbm(q * 6.0) - 0.5) * 0.3;
		vec4 f = pre(textureLod(tex_relogio, w, 0.0));
		float vis = smoothstep(rev, rev - 0.10, x) * smoothstep(-0.02, 0.10, 1.3 - x - sai);
		float qn = smoothstep(0.22, 0.0, abs(x - rev)) * step(nas, 0.999) + smoothstep(0.25, 0.0, abs(1.3 - x - sai)) * step(u_fim, t);
		por(s, f, vis);
		soma(s, cor(0.6) * f.a * vis * min(qn, 1.0) * 0.9);
	}
	float gp = -te * te * 1.9, ha = trecho(t, 0.6, 1.0) * some2;
	vec2 h = b + vec2(0.0, 0.055 * k);
	ponteiro(s, p, h, 0.74 * k, 4.0, gp / 12.0 + 2.4, ha);
	ponteiro(s, p, h + vec2(0.0, 0.020), 0.90 * k, 3.0, gp, ha);
	COLOR = s * borda_quadro(UV);
}
