shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
// buraco com terra revirada e rachaduras em volta. origem = centro
uniform float u_raio = 0.09;
uniform float u_trinca = 0.0;
uniform float u_fim = 2.5;
uniform float u_sem = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(u_fim - 0.8, u_fim, t);
	rachas(s, p, vec2(0.0), u_trinca * ease3(t / 0.2), vive, u_sem);
	monte(s, p, vec2(0.0), u_raio * ease3(t / 0.2), vive, u_sem);
	COLOR = s * borda_quadro(UV);
}
