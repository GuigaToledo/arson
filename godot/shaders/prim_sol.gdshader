shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// sol nascendo atrás do mago, com o disco escuro do círculo mágico na frente dele. origem = pés do mago
uniform vec2 u_c = vec2(-0.07, 0.66);
uniform float u_raio = 0.235;
uniform float u_f = 1.0;
uniform vec2 u_foco = vec2(0.0, 0.6);
uniform vec4 u_plano = vec4(1.0, 0.0, 0.0, 1.0);
uniform float u_disco = 0.3;
uniform float u_vidro = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, q = (p - u_c) / u_raio;
	float d = length(q);
	vec2 e = q / max(d, 0.001);
	vec4 s = vec4(0.0);
	float ra = noise(e * 5.0 + t * 0.3) * 0.6 + noise(e * 13.0 - t * 0.4) * 0.4;
	soma(s, vec3(1.0, 0.55, 0.14) * (exp(-max(d - 1.0, 0.0) * 1.1) * 0.62 + exp(-max(d - 1.0, 0.0) * 0.55) * pow(ra, 3.0) * 1.3) * u_f);
	if (d < 2.4 && d > 0.9) {
		float n = fluxo(e * 2.4 + vec2(d * 1.4 - t * 0.8, d), vec2(t * 0.25, -t * 0.2)), fi = 1.0 - abs(2.0 * noise(e * 8.0 + vec2(d * 2.6 - t * 1.6, n * 3.0)) - 1.0);
		fogo(s, ((1.42 - d) * 1.35 + (n - 0.5) * 2.3 + (fi - 0.5) * 0.6) * 0.95 - (1.0 - u_f) * 1.5);
	}
	if (d < 1.02) {
		float z = sqrt(max(0.0, 1.0 - d * d));
		vec2 g = vec2(atan(q.x, z + 0.05), asin(clamp(q.y, -1.0, 1.0))) * 3.0 + vec2(t * 0.32, 0.0);
		float gr = crista(g * 1.5 + fbm(g * 1.2 + t * 0.2) * 1.2), mn = smoothstep(0.60, 0.74, fbm(g * 0.9 + 9.0));
		vec3 c = cor(clamp(0.34 + z * 0.34 + (gr - 0.5) * 0.95 - mn * 0.42, 0.14, 1.05)) + vec3(0.9, 0.55, 0.2) * z * z * 0.10;
		over(s, c, smoothstep(1.02, 0.98, d) * u_f);
		soma(s, vec3(1.0, 0.7, 0.25) * smoothstep(0.72, 1.0, d) * 0.55 * u_f * smoothstep(1.02, 0.98, d));
	}
	float dq = length(mat2(u_plano.xy, u_plano.zw) * (p - u_foco)), vd = u_vidro * smoothstep(u_disco * 1.05, u_disco * 0.95, dq);
	s.rgb *= mix(vec3(1.0), vec3(0.40, 0.24, 0.15), vd);
	s.a = mix(s.a, max(s.a, 0.6), vd);
	COLOR = s * borda_quadro(UV);
}
