shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Escudo Primordial na frente do corpo: coluna de seiva, pulso, placas de luz onde o golpe bate e rachaduras no fim
uniform float u_seiva = 0.0;
uniform float u_pulso = 0.0;
uniform float u_hit = 0.0;
uniform vec2 u_bate = vec2(0.075, 0.17);
uniform float u_racha = 0.0;
uniform float sem = 2.0;
uniform vec3 cor_a = vec3(0.25, 1.0, 0.40);
uniform vec3 cor_b = vec3(1.0, 0.42, 0.08);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (u_seiva > 0.0 && abs(p.x) < 0.24 && p.y > -0.08) {
		float w = noise(vec2(p.x * 30.0, p.y * 5.0 - T * 5.0));
		soma(s, JADE * u_seiva * smoothstep(0.17, 0.02, abs(p.x)) * smoothstep(0.62, 0.0, p.y) * smoothstep(-0.08, 0.0, p.y) * (0.07 + 0.30 * w * w));
	}
	clarao(s, p - vec2(0.0, 0.15), vec3(0.6, 1.0, 0.75), 8.0, 0.8 * u_pulso * smoothstep(0.31, 0.12, length(p - vec2(0.0, 0.15))));
	if (u_hit > 0.003) {
		vec2 q = (p - vec2(0.0, 0.15)) / vec2(0.165, 0.225);
		float r = length(q);
		if (r < 1.05) {
			float md = placas(q / (0.55 + 0.45 * sqrt(max(0.0, 1.0 - r * r))) * 2.6 + sem, 0.35, 0.32), perto = exp(-dot(p - u_bate, p - u_bate) * 95.0), bo = smoothstep(1.04, 0.80, r) * u_hit;
			soma(s, JADE * bo * (smoothstep(0.07, 0.0, md) * (0.35 + 1.5 * perto) + 0.10 * r * r * r + perto * 0.30));
			soma(s, vec3(1.0) * bo * smoothstep(0.03, 0.0, md) * perto);
		}
	}
	for (int i = 0; i < 4; i++) {
		float fi = float(i), an = fi * 1.6 + 0.5;
		vec2 c = vec2(0.0, 0.17);
		if (u_racha > fi * 0.22) raioC(s, p, c + vec2(cos(an), sin(an)) * 0.012, c + vec2(cos(an) * 0.075, sin(an) * 0.12), 0.0022, 0.20, 0.8 * u_racha, fi * 13.0, mod(fi, 2.0) < 0.5 ? cor_a : cor_b);
	}
	COLOR = s * borda_quadro(UV);
}
