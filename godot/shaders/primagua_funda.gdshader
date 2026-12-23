shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// água funda no chão: beirada de espuma irregular e luz dançando no fundo. origem = centro
uniform float u_raio = 0.2;
uniform float u_f = 1.0;
uniform float u_calma = 0.0;
void fragment() {
	vec2 q = noplano(vec2(vp.x, -vp.y) / u);
	float r = u_raio, d = length(q);
	vec4 s = vec4(0.0);
	if (r > 0.005 && u_f > 0.0 && d < r * 2.0) {
		vec2 e = q / max(d, 0.0001);
		float R = r * (1.0 + (fbm(e * 1.6 + vec2(3.0, t * 0.35)) - 0.5) * 0.55 + (fbm(q * 14.0 + t * 0.3) - 0.5) * 0.16);
		soma(s, vec3(0.0, 0.30, 0.62) * exp(-max(d - R, 0.0) * 13.0) * 0.18 * u_f * smoothstep(r * 2.0, r * 1.4, d));
		float k = d / R, den = smoothstep(R + 0.010, R - 0.014, d) * u_f;
		vec2 w = q * 8.0 + vec2(fbm(q * 7.0 + t * 0.35), fbm(q * 7.0 - t * 0.3)) * 1.5;
		float ca = pow(crista(w + vec2(0.0, t * 0.25)), 3.0), on = sin(d * 74.0 - t * (5.0 + 4.0 * (1.0 - u_calma)) + (fbm(q * 9.0) - 0.5) * 5.0);
		vec3 c = mix(vec3(0.004, 0.030, 0.105), vec3(0.02, 0.30, 0.52), smoothstep(0.40, 1.02, k + (fbm(w * 0.6) - 0.5) * 0.45));
		c += vec3(0.10, 0.50, 0.70) * ca * (0.10 + 0.42 * k * k);
		c += vec3(0.20, 0.5, 0.65) * smoothstep(0.70, 1.0, on) * smoothstep(0.15, 0.45, k) * max(0.0, 1.0 - k) * (0.34 - 0.18 * u_calma);
		float ren = smoothstep(0.60, 0.86, crista(q * 21.0 + vec2(t * 0.5, -t * 0.35) + fbm(q * 15.0) * 1.3)), fa = smoothstep(0.66, 0.98, k + (noise(q * 24.0 - t * 0.4) - 0.5) * 0.22);
		c = mix(c, vec3(0.80, 0.95, 1.0), ren * fa * 0.80);
		over(s, c, den * (0.96 - 0.18 * fa));
		over(s, vec3(0.75, 0.94, 1.0), smoothstep(0.012, 0.0, abs(d - R + 0.006)) * smoothstep(0.34, 0.62, noise(e * 5.0 + vec2(t * 0.4, 2.0)) + 0.12) * u_f * 0.60);
	}
	COLOR = s * borda_quadro(UV);
}
