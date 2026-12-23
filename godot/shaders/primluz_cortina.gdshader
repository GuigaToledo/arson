shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// onda de sombra: cortina de chamas negras com a crista acesa. O nó fica na altura do arco (lado_ 1 = de trás)
uniform float u_r = 0.1;
uniform float u_h = 0.14;
uniform float u_f = 0.0;
uniform float lado_ = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float x = p.x / max(u_r, 0.001);
	if (abs(x) < 1.0) {
		float c = sqrt(1.0 - x * x), h = (p.y - lado_ * 0.5 * u_r * (c - 1.0)) / u_h;
		if (h > -0.35 && h < 1.9) {
			vec2 g = vec2(atan(lado_ * c, x) * 5.0 * (min(u_r, 1.2) + 0.35), h * 1.1 - t * 1.9);
			g += (vec2(fbm(g * 1.4), fbm(g * 1.4 + 7.0)) - 0.5) * 0.9;
			float n = fbm(g * 1.6), d = 0.95 - h * 0.85 + (n - 0.5) * 2.1, bo = smoothstep(1.0, 0.93, abs(x)), ba = smoothstep(-0.32, 0.05, h + (n - 0.5) * 0.3);
			vec3 k = mix(vec3(0.75, 0.55, 1.0), VIO * 0.85, smoothstep(0.0, 0.16, d));
			k = mix(k, vec3(0.045, 0.012, 0.10), smoothstep(0.10, 0.36, d));
			k = mix(k, vec3(0.012, 0.004, 0.03), smoothstep(0.4, 0.8, d));
			soma(s, VIO * exp(-abs(h) * 2.2) * 0.22 * bo * ba * smoothstep(1.9, 1.2, h));
			over(s, k, smoothstep(0.0, 0.08, d) * bo * 0.94 * ba);
		}
	}
	COLOR = s * u_f;
}
