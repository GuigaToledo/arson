shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// fragmento de elemento: tipo_ 0 folha-lâmina, 1 labareda. O quadro já vem girado para onde ele voa
uniform vec3 cor_ = vec3(0.25, 1.0, 0.40);
uniform float tipo_ = 0.0;
uniform float u_s = 0.036;
uniform float u_f = 1.0;
uniform float sem = 0.0;
void fragment() {
	vec2 l = vec2(vp.x, -vp.y) / u / u_s;
	vec4 s = vec4(0.0);
	soma(s, cor_ * exp(-length(l) * 1.5) * 0.55);
	if (tipo_ < 0.5) {
		float x = l.x * 0.62, w = 0.42 * (1.0 - x * x) * (1.0 - 0.35 * x), m = w - abs(l.y - 0.10 * x * x), ne = smoothstep(0.10, 0.02, abs(l.y - 0.10 * x * x)), ve = smoothstep(0.16, 0.05, abs(fract(l.x * 2.6 - abs(l.y) * 2.2) - 0.5));
		soma(s, cor_ * smoothstep(-5.0, -0.6, l.x) * step(l.x, -0.6) * exp(-abs(l.y) * 5.0) * 0.7);
		if (abs(x) < 1.0) over(s, mix(mix(cor_ * 0.55, cor_, step(0.0, l.y)), vec3(0.92, 1.0, 0.85), max(ne, ve * 0.45)), smoothstep(-0.03, 0.03, m));
	} else {
		float x = -l.x, n = fbm(vec2(x * 1.5 - T * 7.0, l.y * 2.4 + sem * 9.0)), w = 0.62 * smoothstep(-0.75, -0.1, x) * smoothstep(4.6, 0.2, x), h = w - abs(l.y + (n - 0.5) * 0.9 * smoothstep(0.0, 2.0, x)) + (n - 0.5) * 0.55 * smoothstep(-0.2, 1.2, x);
		vec3 c = mix(vec3(0.85, 0.10, 0.01), cor_, smoothstep(0.0, 0.22, h));
		c = mix(c, vec3(1.0, 0.78, 0.25), smoothstep(0.20, 0.42, h));
		c = mix(c, vec3(1.0, 0.98, 0.85), smoothstep(0.42, 0.58, h));
		over(s, c, smoothstep(-0.02, 0.05, h) * smoothstep(-0.9, -0.6, x));
	}
	COLOR = s * u_f * borda_quadro(UV);
}
