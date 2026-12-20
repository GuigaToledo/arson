shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
uniform bool camada_frente = true;
uniform float u_escala = 1.0;
uniform vec2 u_mira = vec2(1.0, 0.4);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_escala);
	vec4 sai_ = vec4(0.0);
  circulo(sai_,p,vec2(0.),emPe(u_mira),.13*ease(seg(.0,.35)),seg(.0,.2)*(1.-seg(.7,1.0)));
	COLOR = sai_ * borda_quadro(UV);
}
