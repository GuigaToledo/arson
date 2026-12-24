shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// um quadro da folha 3D (onda que se fecha, coroa d'água, jorro) ocupando a área toda
uniform sampler2D folha : filter_linear, repeat_disable;
uniform vec2 grade = vec2(6.0, 1.0);
uniform float u_n = 0.0;         // quadro (com fração)
uniform float u_max = 5.0;
uniform float u_desde = 0.0;     // primeira célula (metade da frente)
uniform float u_f = 1.0;
void fragment() {
	vec4 s = vec4(0.0);
	if (u_f > 0.0 && u_n >= 0.0) por(s, celula2(folha, UV, grade, u_n, u_max, u_desde) * vec4(vec3(1.07), 1.0), u_f);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
