shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
// a raiz correndo por baixo: fenda e placas levantadas da origem até u_ate. u_corre = tempo da corrida
uniform vec2 u_ate = vec2(0.6, 0.3);
uniform float u_corre = 0.33;
uniform float u_fim = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(u_fim - 0.8, u_fim, t);
	vec2 rumo = normalize(u_ate + vec2(1e-4, 0.0));
	fenda(s, p, vec2(0.0), u_ate, 0.018, clamp(t / u_corre, 0.0, 1.0), vive, 3.0);
	for (int i = 0; i < 9; i++) {
		float fi = float(i), k = (fi + 0.6) / 9.6, tt = t - k * u_corre;
		if (tt < -0.05) continue;
		vec2 o = u_ate * k + vec2(-rumo.y, rumo.x) * 0.034 * (hash(vec2(fi, 2.0)) - 0.5) * 2.0;
		float sobe = smoothstep(-0.05, 0.02, tt) * (1.0 - 0.62 * smoothstep(0.04, 0.3, tt)), aparece = vive * smoothstep(-0.05, 0.0, tt);
		if (i % 2 == 0) monte(s, p, o, 0.05 + 0.03 * sobe, aparece * 0.9, fi * 5.0);
		if (hash(vec2(fi, 7.0)) > 0.35) {
			float r = 0.040 + 0.012 * hash(vec2(fi, 3.0)), alto = 0.055 * sobe, inc = hash(vec2(fi, 4.0)) * 2.0 - 1.0;
			over(s, vec3(0.0), 0.75 * aparece * smoothstep(1.3, 0.5, length((p - o) / vec2(r * 1.25, r * 0.55))));
			pedra(s, p, o + vec2(0.0, alto * 0.9 * (1.0 + inc * 0.5)), vec2(r * 1.45, r * 0.85 + alto * 1.2), inc * 0.3, 6.0, aparece);
			pedra(s, p, o + vec2(-r * 0.8, 0.005), vec2(r * 0.4, r * 0.32), fi * 3.0, 1.0, aparece);
		}
	}
	s.rgb = mix(s.rgb, vec3(dot(s.rgb, vec3(0.42, 0.42, 0.2))), 0.4);
	COLOR = s * borda_quadro(UV);
}
