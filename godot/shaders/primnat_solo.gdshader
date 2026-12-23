shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Chão das primordiais de Natureza: rachaduras com luz por baixo, claridade, cratera, onda e o ar que puxa de longe
uniform float raio_ = 0.9;
uniform float u_ab = 0.0;
uniform vec3 cor_ = vec3(0.58, 0.22, 1.0);
uniform float sem = 0.0;
uniform float u_crat = 0.0;
uniform vec3 luz_ = vec3(0.0);
uniform float u_onda = -1.0;
uniform float u_of = 0.0;
uniform vec3 cor_onda = vec3(0.9, 0.7, 1.0);
uniform float u_fora = 0.0;
uniform float u_ff = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, q = plano(p, vec2(0.0));
	vec4 s = vec4(0.0);
	float d = length(q);
	if (u_ff > 0.0 && d < u_fora) {
		vec2 e = rot(d * 1.3 - T * 0.9) * (q / max(d, 0.01));
		float n = noise(e * 9.0 + vec2(0.0, d * 3.0 + T * 3.0)) * 0.65 + 0.35 * noise(e * 23.0 + vec2(5.0, d * 6.0 + T * 5.0));
		float a = smoothstep(0.60, 0.86, n) * smoothstep(u_fora, u_fora * 0.80, d) * smoothstep(0.25, 0.7, d) * u_ff;
		over(s, mix(vec3(0.10, 0.07, 0.10), vec3(0.42, 0.31, 0.34), smoothstep(0.66, 0.9, n)), a * 0.55);
		over(s, vec3(0.02, 0.0, 0.05), 0.24 * u_ff * smoothstep(u_fora, u_fora * 0.35, d));
	}
	soma(s, luz_ * exp(-d * 2.4));
	if (u_ab > 0.0 && raio_ > 0.02 && d < raio_ * 1.25) {
		float md = placas(q * 7.0 + sem + (vec2(noise(q * 14.0), noise(q * 14.0 + 7.0)) - 0.5) * 0.5, 0.8, 0.1);
		float v = smoothstep(raio_ * 1.1, raio_ * 0.55, d + (noise(q * 5.0 + sem) - 0.5) * raio_ * 0.5), la = 0.085 * v * (1.0 - 0.55 * d / raio_) + 0.0001;
		over(s, vec3(0.0), 0.80 * u_ab * v * smoothstep(la + 0.05, la * 0.5, md));
		soma(s, cor_ * u_ab * v * (smoothstep(la * 0.85, 0.0, md) * (1.1 + 0.5 * sin(T * 7.0 - d * 16.0)) + exp(-md * 9.0) * 0.16));
		soma(s, vec3(0.5) * u_ab * v * smoothstep(la * 0.32, 0.0, md));
	}
	if (u_crat > 0.0) over(s, vec3(0.02, 0.012, 0.02), 0.72 * u_crat * smoothstep(0.36, 0.10, d + (noise(q * 9.0) - 0.5) * 0.14));
	if (u_of > 0.0) soma(s, (cor_onda * exp(-abs(d - u_onda) * 16.0) * 0.9 + vec3(0.8) * exp(-abs(d - u_onda) * 55.0)) * u_of);
	COLOR = s * borda_quadro(UV);
}
