shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// alvo atingido pela explosão de vento: folhas, poeira e uma descarga pelo corpo. e_ = tamanho
uniform float e_ = 1.0;
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	p /= e_;
	estouroVento(s, p, vec2(0.0, 0.17), t, 0.9, sem);
	descarga(s, p, vec2(-0.07, 0.05), vec2(0.06, 0.27), 0.0026, 0.14, (1.0 - smoothstep(0.4, 1.0, t)) * step(0.5, hash(vec2(floor(T * 14.0), sem))), sem + floor(T * 14.0));
	COLOR = s * borda_quadro(UV);
}
