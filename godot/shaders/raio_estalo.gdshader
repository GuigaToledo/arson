shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// faíscas e plasma no ponto do golpe. origem = o ponto
uniform float escala = 1.0;
uniform float semente = 5.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	plasma(s, p, vec2(0.0), 0.035, 1.0 - smoothstep(0.1, 0.45, t), semente);
	faiscas(s, p, vec2(0.0), t, 1.1, semente * 3.0);
	COLOR = s * borda_quadro(UV);
}
