shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// lascas de gelo (render 3D) voando para fora e caindo. origem = ponto da quebra
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float escala = 1.0;
uniform float semente = 0.0;
uniform int quantas = 16;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(0.7, 1.15, t);
	for (int i = 0; i < quantas; i++) {
		float fi = float(i) + semente, an = float(i) * 2.399 + hash(vec2(fi, 1.0)), v = (0.22 + 0.42 * hash(vec2(fi, 2.0))) * escala;
		vec2 o = vec2(cos(an) * v, sin(an) * v * 0.6 + (0.24 + 0.3 * hash(vec2(fi, 3.0))) * escala) * t - vec2(0.0, 0.8 * t * t * escala);
		float L = (0.009 + 0.02 * pow(hash(vec2(fi, 4.0)), 2.0)) * escala * 2.9;
		vec2 d = q - o;
		if (abs(d.x) > L * 0.7 || abs(d.y) > L * 0.7) continue;
		vec2 g = gira(t * (4.0 + 5.0 * hash(vec2(fi, 5.0))) + fi) * d / L;
		if (abs(g.x) > 0.49 || abs(g.y) > 0.49) continue;
		vec4 c = textureLod(atlas, vec2(g.x + 0.5, 0.5 - g.y), 0.0);
		over(s, c.rgb * 1.12, c.a * vive);
	}
	COLOR = s * borda_quadro(UV);
}
