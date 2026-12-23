shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// tudo em volta escurece antes do estouro
uniform float u_f = 0.0;
void fragment() { COLOR = vec4(0.0, 0.0, 0.0, u_f * (1.0 - smoothstep(0.35, 1.0, length(UV - 0.5) * 2.0))); }
