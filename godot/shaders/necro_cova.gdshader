// Mãos da Cova: buraco com parede de terra, névoa violeta dentro e borda de terra revirada.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float un = 234.0;       // pixels por unidade da prévia
uniform float raio = 0.2;       // quanto está aberta, em unidades
uniform float luz = 0.5;
uniform float sem = 2.0;
varying vec2 vp;
void vertex() { vp = VERTEX; }
void fragment() {
	vec2 q = vec2(vp.x, -vp.y * 2.0) / un;
	float g = length(q), r = max(raio, 0.0001), d = borda(q / r, sem);
	vec2 dr = q / max(g, 0.0001);
	vec4 o = vec4(0.0);
	float brilho = exp(-g * 4.2) * 0.85 + exp(-g * 1.5) * 0.13;
	brilho *= smoothstep(1.15, 0.6, g);
	o.rgb += vec3(0.42, 0.13, 1.0) * luz * brilho * 0.26;
	if (raio > 0.012 && d < 2.2) {
		vec2 tq = q + vec2(ns(q * 31.0), ns(q * 31.0 + 7.0)) * 0.03;
		float torr = fbm(tq * 38.0 + sem), lad = torr - fbm((tq + vec2(-0.007, 0.013)) * 38.0 + sem);
		vec3 terra = mix(vec3(0.045, 0.030, 0.026), vec3(0.34, 0.24, 0.18), smoothstep(0.25, 0.75, torr)) * clamp(1.0 + lad * 5.0, 0.25, 2.4);
		terra += vec3(0.42, 0.13, 1.0) * luz * 0.20 * smoothstep(1.35, 1.0, d);
		over(o, vec3(0.0), smoothstep(1.75, 1.05, d) * 0.45);
		over(o, terra, smoothstep(0.40, 0.52, smoothstep(1.62, 1.0, d) * (0.45 + 1.05 * fbm(q * 17.0 + sem))) * step(1.0, d));
		float ra = abs(ns(dr * 4.6 + vec2(sem, g * 5.0)) - 0.5) * 2.0;
		float fen = smoothstep(0.10, 0.02, ra / (1.8 - min(d, 1.5))) * smoothstep(1.62, 1.15, d) * step(1.0, d);
		over(o, vec3(0.012, 0.006, 0.018) + vec3(0.50, 0.14, 1.0) * luz * 0.55 * smoothstep(1.9, 1.0, d), fen * 0.85);
		if (d < 1.03) {
			float par = smoothstep(0.98, 1.03, borda((q + vec2(0.0, r * 0.60)) / r, sem));   // sob a borda de trás: parede
			float cima = borda((q + vec2(0.0, r * 0.60)) / r, sem);
			vec2 w = q * 9.0;
			float n = fbm(w + vec2(fbm(w * 0.8 + TIME * 0.35) * 2.6, -TIME * 0.55) + sem);
			float n2 = fbm(w * 1.9 - vec2(TIME * 0.3, TIME * 0.8) + n * 2.0);
			vec3 nev = mix(vec3(0.006, 0.002, 0.014), vec3(0.16, 0.035, 0.42), smoothstep(0.38, 0.80, n));
			float cl = smoothstep(0.50, 0.86, n2);
			nev += vec3(0.62, 0.22, 1.0) * cl * cl * 0.85;
			nev *= 0.35 + luz * 1.1;
			vec2 e = vec2(q.x * 60.0, q.y * 75.0);
			vec3 pared = mix(vec3(0.022, 0.013, 0.016), vec3(0.135, 0.088, 0.070), ns(e + sem) * 0.6 + ns(e * vec2(0.4, 1.7)) * 0.4);
			float prof = clamp((cima - 1.0) / 0.34, 0.0, 1.0);
			pared = pared * (0.35 + 0.65 * prof) + vec3(0.40, 0.11, 0.95) * luz * (1.0 - prof) * 0.34;
			vec3 dn = mix(nev, pared, par) * (0.45 + 0.55 * smoothstep(1.0, 0.86, d) + par * 0.4);
			over(o, dn, smoothstep(1.02, 0.985, d));
			o.rgb += vec3(0.55, 0.20, 1.0) * luz * 0.40 * smoothstep(0.055, 0.0, abs(d - 0.985)) * (0.4 + 0.6 * ns(dr * 5.0 + TIME * 2.0));
		}
	}
	COLOR = o;
}
