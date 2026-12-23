shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// bola de fogo estourando, com fumaça. origem = centro
uniform float u_raio = 0.3;
uniform float u_dur = 1.0;
uniform float u_sem = 0.0;
void fragment() {
	vec4 s = vec4(0.0);
	explode(s, vec2(vp.x, -vp.y) / u, u_raio, t, u_dur, u_sem);
	COLOR = s * borda_quadro(UV);
}
