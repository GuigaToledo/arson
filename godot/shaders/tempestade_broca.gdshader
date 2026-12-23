shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
#include "res://shaders/tempestade_folha.gdshaderinc"
// lança de vento em broca (render 3D) com raios por dentro. O nó é girado: +x é o rumo, origem = ponta
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float tam_px = 0.4;
uniform float afina = 1.0;
uniform float visivel = 1.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float L = tam_px / 0.776;
	vec2 g = vec2(q.x / L + 0.448, q.y / (L * 0.375 * afina));
	if (abs(g.x) < 0.49 && abs(g.y) < 0.485) {
		float n = t * 34.0, k = fract(n);
		vec4 a = folhaQ(atlas, g, floor(n), vec2(2.0, 4.0)), b = folhaQ(atlas, g, floor(n) + 1.0, vec2(2.0, 4.0));
		float al = mix(a.a, b.a, k);
		vec3 cr = (a.rgb * a.a * (1.0 - k) + b.rgb * b.a * k) / max(al, 0.01);
		over(s, cr * 1.05, al * 0.96 * smoothstep(-0.34, -0.12, g.x + (noise(vec2(g.y * 18.0, t * 14.0)) - 0.5) * 0.2));
	}
	descarga(s, q, vec2(-tam_px * 0.85, 0.0), vec2(0.0), 0.0034, 0.05, 1.0, floor(t * 18.0) * 3.0 + 2.0);
	descarga(s, q, vec2(-tam_px * 0.7, 0.0), vec2(-0.03, 0.0), 0.0022, 0.10, 0.8, floor(t * 18.0) * 7.0 + 40.0);
	soma(s, vec3(0.5, 0.42, 1.0) * exp(-length(q) * 30.0) * 0.6);
	COLOR = s * visivel * borda_quadro(UV);
}
