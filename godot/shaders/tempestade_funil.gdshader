shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
#include "res://shaders/tempestade_folha.gdshaderinc"
// Furacão Elétrico: funil 3D, pinceladas de vento, detritos e poeira. origem = pé; frente = metade que cobre os alvos
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform sampler2D pecas : filter_linear, repeat_disable;
uniform bool frente = false;
uniform float escala = 1.0;
uniform float vao = 0.7;
uniform float bum = 1.4;
float curva(float h) { return (sin(h * 5.5 - t * 3.4) * 0.04 + sin(h * 13.0 + t * 4.7) * 0.01) * h * 2.0; }
void detrito(inout vec4 s, vec2 p, vec2 c, float L, float ang, float qual, float alfa) {
	vec2 g = rot(ang) * (p - c) / L;
	if (alfa <= 0.0 || abs(g.x) > 0.48 || abs(g.y) > 0.48) return;
	vec4 c_ = folhaQ(pecas, g, qual, vec2(2.0));
	over(s, c_.rgb * 0.9, c_.a * alfa);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	float lado = frente ? 1.0 : -1.0, desce = ease3((t - 0.2) / 0.4), forte = desce * (1.0 - smoothstep(bum - 0.17, bum - 0.08, t));
	float implode = clamp((t - bum + 0.4) / 0.26, 0.0, 1.0); implode *= implode;
	float aperta = mix(1.0, 0.06, implode), solto = forte * (1.0 - implode), junta = 1.0 - 0.75 * implode;
	vec4 s = vec4(0.0);
	if (forte > 0.0) {
		if (!frente) {   // o corpo do funil
			float qx = (p.x - curva(max(p.y, 0.0)) * aperta) / aperta / vao;
			vec2 g = vec2(qx / 1.3, (p.y - 0.52 * vao) / (vao * 1.5));
			if (abs(g.x) < 0.49 && abs(g.y) < 0.49) {
				vec4 c = folhaMix(atlas, g, t * 26.0, vec2(4.0));
				float corte = mix(1.15, -0.12, desce) * vao + (fbm(vec2(p.x * 22.0, t * 3.0)) - 0.5) * 0.12;
				float a = smoothstep(0.03, 0.36, c.b) * smoothstep(corte - 0.03, corte + 0.05, p.y) * smoothstep(0.5, 0.40, g.y) * smoothstep(-0.02, 0.09, p.y + (noise(vec2(p.x * 40.0, t * 6.0)) - 0.5) * 0.05);
				float l = mix(0.5, c.r, smoothstep(0.1, 0.5, c.b)) + (fbm(vec2(g.x * 7.0 + g.y * 9.0 - t * 7.0, g.y * 16.0 - g.x * 8.0 - t * 4.0)) - 0.5) * 0.28;
				vec3 cr = mix(vec3(0.085, 0.10, 0.135), vec3(0.66, 0.74, 0.77), smoothstep(0.36, 0.66, l)) * (0.62 + 0.5 * smoothstep(0.5, -0.35, qx / (0.22 + 0.5 * max(g.y + 0.45, 0.0))));
				float gd = c.g * smoothstep(0.1, 0.5, c.b), onda = noise(vec2(p.y * 9.0 - t * 14.0, floor(t * 13.0)));
				cr += (vec3(0.42, 0.34, 1.0) * gd + vec3(0.8, 0.8, 0.9) * gd * gd * gd * 0.5) * (0.55 + 0.9 * implode) * smoothstep(0.5, 0.9, onda) * 1.1;
				over(s, cr, a * 0.94 * forte);
			}
		}
		for (int i = 0; i < 8; i++) {
			float fi = float(i), k = fract(fi / 8.0 + t * 0.2), h = k * 0.6, R = (0.065 + 0.32 * pow(k, 1.5)) * aperta;
			fita(s, p, vec2(curva(h) * aperta, h + 0.01), R * 1.08, R * 0.36, 0.12 * sin(fi * 2.7), -t * (11.0 - k * 3.0) + fi * 2.4, 3.2 + 1.4 * hash(vec2(fi, 8.0)), 0.009 + 0.014 * k,
				forte * smoothstep(0.0, 0.08, k) * smoothstep(1.0, 0.8, k), lado);
		}
		for (int i = 0; i < 7; i++) {
			float fi = float(i), an = fi * 0.897 + t * 5.0, R = mix(0.15, 0.05, implode);
			if ((sin(an) < 0.0) == frente) poeira(s, p, vec2(cos(an) * R, sin(an) * R * 0.42 + 0.015), 0.1, 0.045, forte * (frente ? 0.85 : 0.55), fi * 7.0);
		}
		for (int i = 0; i < 14; i++) {
			float fi = float(i), h2 = hash(vec2(fi, 2.0)), h3 = hash(vec2(fi, 3.0)), h = 0.03 + 0.42 * fract(hash(vec2(fi, 1.0)) + t * (0.08 + 0.08 * h2)), an = fi * 2.4 + t * (5.6 - h * 4.0 + h3);
			if (sin(an) * lado > 0.0) continue;
			float R = (0.12 + 0.36 * pow(h * 2.0, 1.3) + 0.12 * h3) * junta;
			detrito(s, p, vec2(cos(an) * R + curva(h), h + sin(an) * R * 0.42), (0.035 + 0.05 * h2 * h2) * (1.0 - 0.18 * sin(an)), t * (2.0 + 4.0 * h3) + fi, mod(fi, 4.0), solto * smoothstep(0.45, 0.38, h) * smoothstep(0.03, 0.07, h));
		}
		for (int i = 0; i < 10; i++) {
			float fi = float(i), h = fract(fi * 0.137 + t * (0.2 + 0.09 * hash(vec2(fi, 1.0)))) * 0.5, an = fi * 2.1 + t * (7.0 - h * 4.0);
			if (sin(an) * lado > 0.0) continue;
			float R = (0.1 + 0.36 * pow(h * 2.0, 1.4) + 0.1 * hash(vec2(fi, 7.0))) * junta;
			folha(s, p, vec2(cos(an) * R + curva(h), h + sin(an) * R * 0.4), an * 3.0 + fi, 0.013 + 0.012 * hash(vec2(fi, 4.0)), solto * smoothstep(0.5, 0.42, h), fi * 2.0);
		}
	}
	float d = t - bum;
	if (d > 0.0) {   // poeira e detritos arremessados
		for (int i = 0; i < 10; i++) {
			float fi = float(i), an = fi * 0.628 + 0.2;
			if ((sin(an) < 0.0) != frente) continue;
			poeira(s, p, vec2(cos(an), sin(an) * 0.5) * (0.15 + 0.55 * ease3(d / 0.7)) + vec2(0.0, 0.03), 0.10 + 0.06 * d, 0.05 + 0.04 * d, (1.0 - clamp(d / 1.4, 0.0, 1.0)) * 0.7, fi * 9.0);
		}
		for (int i = 0; i < 14; i++) {
			float fi = float(i), an = fi * 2.399, vv = 0.35 + 0.4 * hash(vec2(fi, 2.0));
			if ((sin(an) < 0.0) != frente) continue;
			vec2 o = vec2(0.0, 0.22) + vec2(cos(an) * vv, sin(an) * vv * 0.5 + 0.3 * hash(vec2(fi, 3.0))) * d * 1.3 - vec2(0.0, 0.75 * d * d);
			o.y = max(o.y, sin(an) * vv * 0.65 * min(d, 0.9));
			detrito(s, p, o, 0.035 + 0.045 * hash(vec2(fi, 4.0)), fi + min(d, 0.75) * 9.0, mod(fi, 4.0), 1.0 - smoothstep(1.1, 1.6, d));
		}
	}
	COLOR = s * borda_quadro(UV);
}
