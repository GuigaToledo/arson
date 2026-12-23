shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// lança de gelo (render 3D) com rastro de neve. O nó é girado: +x é o rumo e a origem é a ponta
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float comp = 0.3;
uniform float gelo = 1.0;     // quanto já congelou, da ponta para trás
uniform float rastro = 0.0;   // comprimento do rastro
uniform float alfa = 1.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (rastro > 0.01) {
		float x = -(q.x + comp * 0.5) / rastro;
		if (x > 0.0 && x < 1.0) {
			float larg = mix(0.024, 0.006, x), n = noise(vec2(q.x * 26.0 + t * 30.0, q.y * 60.0));
			float d = (1.0 - abs(q.y) / larg) + (n - 0.5) * 1.3;
			float forma = smoothstep(0.0, 0.7, d) * (1.0 - x) * smoothstep(0.0, 0.12, x);
			over(s, mix(vec3(0.45, 0.68, 0.95), vec3(0.95, 0.99, 1.0), n), forma * 0.6);
			soma(s, vec3(0.1, 0.4, 0.8) * exp(-abs(q.y) / larg) * (1.0 - x) * smoothstep(0.0, 0.12, x) * 0.3);
		}
	}
	float L = comp / 0.94;
	vec2 g = vec2(q.x / L + 0.456, q.y * 1.25 / L);
	if (abs(g.x) < 0.495 && abs(g.y) < 0.18) {
		vec4 c = textureLod(atlas, vec2(g.x + 0.5, 0.5 - g.y / 0.375), 0.0);
		float corte = 0.5 - 1.04 * gelo + (noise(vec2(g.y * 22.0, 3.0)) - 0.5) * 0.1;
		over(s, c.rgb * 1.15 + vec3(0.6, 0.9, 1.0) * smoothstep(0.07, 0.0, g.x - corte) * (1.0 - step(0.999, gelo)), c.a * smoothstep(corte - 0.01, corte + 0.01, g.x));
	}
	soma(s, vec3(0.2, 0.6, 1.0) * exp(-length(q) * 26.0) * 0.45 * gelo);
	COLOR = s * alfa * borda_quadro(UV);
}
