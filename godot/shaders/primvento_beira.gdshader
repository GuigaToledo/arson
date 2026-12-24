shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso carregando: até onde a explosão vai chegar, um fio de vento rasgado que cresce no chão
uniform float u_r = 0.8;
uniform float u_f = 1.0;
void fragment() {
	vec2 g = vec2(vp.x, -vp.y * 2.0) / u;
	float d = length(g), dr = d - u_r;
	vec4 s = vec4(0.0);
	if (abs(dr) < 0.12) {
		vec2 c = g / max(d, 0.001);
		float n = noise(c * u_r * 7.0 + T * 0.8), m = noise(c * u_r * 3.0 - T * 1.3 + 7.0), fio_ = abs(dr + (n - 0.5) * 0.07);
		over(s, MENTA, smoothstep(0.018, 0.002, fio_) * smoothstep(0.30, 0.62, m) * 0.55);
		over(s, AR, smoothstep(0.006, 0.0015, abs(dr + 0.018 + (m - 0.5) * 0.06)) * smoothstep(0.42, 0.66, n) * 0.6);
		soma(s, MENTA * exp(-abs(dr) * 40.0) * 0.07);
	}
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
