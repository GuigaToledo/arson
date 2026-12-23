shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// sol encoberto: disco dourado, lua passando na frente e a coroa de fios de luz. Também serve às essências (u_cob = 1)
uniform float u_r = 0.098;
uniform float u_f = 1.0;
uniform float u_cob = 1.0;
uniform float u_brilho = 0.0;    // anel de diamante
uniform float sem = 2.0;
void fragment() {
	vec4 s = vec4(0.0);
	vec2 p = vec2(vp.x, -vp.y) / u, q = p / max(u_r, 0.0005);
	float r = length(q), px = 0.8 / u / max(u_r, 0.0005), x = max(r - 1.0, 0.0), tot = smoothstep(0.92, 1.0, u_cob);
	if (r < 6.5) {
		if (tot < 1.0) {
			float so = smoothstep(1.0 + px, 1.0 - px, r), lua = smoothstep(1.03 + px, 1.03 - px, length(q - vec2(1.0, 0.55) * 2.3 * (1.0 - u_cob))), gr = fbm(q * 4.0 + t * 0.2);
			soma(s, vec3(1.0, 0.80, 0.42) * exp(-x * 1.7) * (1.0 - u_cob * 0.85) * 0.85 * smoothstep(6.5, 4.0, r));
			over(s, mix(vec3(1.0, 0.74, 0.26), vec3(1.0, 0.99, 0.90), smoothstep(1.05, 0.3, r + (gr - 0.5) * 0.5)), so * (1.0 - tot));
			over(s, vec3(0.012, 0.005, 0.025), so * lua);
		}
		vec2 e = q / max(r, 0.001);
		float lg = fbm(e * 1.5 + sem), me = fbm(e * 4.5 + sem + vec2(t * 0.10, -t * 0.07)), fi = noise(e * 17.0 + sem * 3.0 + vec2(r * 0.45, -r * 0.3)) * 0.6 + noise(e * 41.0 + sem + vec2(r * 0.8, r * 0.5)) * 0.4;
		float al = 0.35 + 1.9 * smoothstep(0.30, 0.72, lg) + 0.5 * me, k = exp(-x / al * 2.1), co = k * mix(1.0, 0.30 + 1.25 * fi, smoothstep(0.05, 0.7, x)) * smoothstep(6.5, 3.5, r);
		soma(s, (mix(vec3(0.42, 0.20, 0.95), vec3(0.95, 0.86, 1.0), smoothstep(0.12, 0.75, k)) * co * 0.95 + vec3(1.0, 0.95, 0.85) * exp(-x * 9.0) * 0.9 + VIO * exp(-x * 0.9) * 0.16 * smoothstep(6.5, 3.0, r)) * tot);
		soma(s, vec3(1.0, 0.28, 0.55) * exp(-x * 22.0) * smoothstep(0.62, 0.80, noise(e * 6.0 + sem * 5.0 + t * 0.15)) * 1.3 * tot * step(1.0, r));
		over(s, vec3(0.010, 0.004, 0.022), smoothstep(1.0 + px * 1.5, 1.0 - px * 1.5, r) * tot);
		soma(s, vec3(1.0, 0.97, 0.93) * exp(-abs(r - 1.01) * 42.0) * 0.95 * tot);
		estrela4(s, p + normalize(vec2(1.0, 0.55)) * u_r, u_r * 0.5, vec3(1.0, 0.93, 1.0), u_brilho);
	}
	COLOR = s * u_f * borda_quadro(UV);
}
