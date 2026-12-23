shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// espírito ancestral de fogo. A folha guarda mapas (R relevo, G contorno, B metal/olhos), 13 quadros x 5 direções
uniform sampler2D tex_espirito : filter_linear, repeat_disable;
uniform vec2 u_c = vec2(0.0, 0.57);
uniform float u_w = 0.98;
uniform float u_quadro = 0.0;
uniform float u_linha = 1.0;
uniform bool u_espelho = false;
uniform float u_nasce = 1.0;
uniform float u_some = 0.0;
uniform float u_ira = 0.0;
vec4 esp(vec2 w) {
	if (w.x < 0.004 || w.x > 0.996 || w.y < 0.004 || w.y > 0.996) return vec4(0.0);
	return pre(textureLod(tex_espirito, vec2((u_quadro + (u_espelho ? 1.0 - w.x : w.x)) / 13.0, (u_linha + 1.0 - w.y) / 5.0), 0.0));
}
void fragment() {
	vec2 w = (vec2(vp.x, -vp.y) / u - u_c) / u_w + 0.5;
	vec4 s = vec4(0.0);
	float vento = t * 1.5;
	vec2 bal = vec2(noise(vec2(w.y * 7.0 - vento * 2.0, 1.0)) - 0.5, noise(vec2(w.x * 7.0, vento * 2.0)) - 0.5) * 0.012;
	vec4 m4 = esp(w + bal);
	float lamb = 0.0;
	for (int i = 1; i <= 8; i++) {
		float k = float(i);
		vec2 o = vec2((noise(vec2(w.x * 9.0 + k * 0.35, w.y * 6.0 - t * 4.0 + k * 0.2)) - 0.5) * 0.0165 * k, -0.0185 * k);
		lamb = max(lamb, esp(w + o).a * (1.0 - k / 9.0));
	}
	float corte = smoothstep(0.10, 0.42, w.y + (fbm(w * 7.0 + vec2(0.0, -t * 1.5)) - 0.5) * 0.30);
	float fr = u_nasce * 1.5 - 0.2, vis = smoothstep(fr, fr - 0.22, w.y + (fbm(w * 6.0) - 0.5) * 0.3);
	if (u_some > 0.0) { float ds = u_some * 1.5 - 0.25 + (fbm(w * 8.0 + vec2(0.0, -t)) - 0.5) * 0.35; vis *= smoothstep(ds - 0.05, ds + 0.12, w.y); }
	soma(s, vec3(1.0, 0.30, 0.04) * pow(max(0.0, 1.0 - length(w - 0.5) / 0.62), 2.0) * 0.32 * vis * (1.0 - u_some));
	if (lamb > 0.0) {
		float lic = (lamb - 0.12) * 1.25 + (fluxo(w * vec2(7.0, 4.5) + vec2(0.0, -t * 1.7), vec2(0.0, -t * 0.5)) - 0.5) * 1.7 - 0.35;
		over(s, cor(clamp(lic * 0.62, 0.0, 0.85)), smoothstep(0.0, 0.25, lic) * (1.0 - smoothstep(0.55, 0.95, m4.a) * 0.6) * vis * corte * 0.80);
		soma(s, vec3(1.0, 0.25, 0.02) * lamb * 0.22 * vis * corte);
	}
	if (m4.a > 0.03) {
		vec3 m = m4.rgb / m4.a;
		float metal = smoothstep(0.25, 0.40, m.b) * (1.0 - smoothstep(0.65, 0.85, m.b)), olh = smoothstep(0.65, 0.9, m.b), rim = pow(m.g, 1.6), lu = m.r;
		float ch = fluxo(w * vec2(6.0, 4.0) + vec2(0.0, -t * 1.1), vec2(0.0, -t * 0.35));
		float h = lu * 0.52 + rim * 0.62 + (ch - 0.5) * 0.42 - 0.02 + u_ira * 0.12;
		vec3 k = cor(clamp(h, 0.0, 1.02)) * mix(0.42, 1.05, smoothstep(0.05, 0.55, lu + rim * 0.7));
		vec3 mt = mix(vec3(0.16, 0.022, 0.012), vec3(0.78, 0.24, 0.045), smoothstep(0.15, 0.95, lu));
		mt = mix(mt, vec3(1.0, 0.80, 0.38), min(1.0, smoothstep(0.80, 1.0, lu) * 0.8 + rim * 0.85));
		k = mix(k, mt, metal * 0.85);
		over(s, k, m4.a * mix(0.66, 0.90, clamp(rim + metal * 0.5 + lu * 0.25, 0.0, 1.0)) * vis * corte);
		soma(s, k * rim * 0.35 * m4.a * vis * corte);
		soma(s, vec3(1.0, 0.95, 0.75) * olh * m4.a * u_nasce * 1.6 * (1.0 - u_some));
	}
	COLOR = s * borda_quadro(UV);
}
