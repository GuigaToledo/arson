shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/terra_comum.gdshaderinc"
// estouro de terra: poeira grossa e pedras voando. u_cinza = 1: cacos de estátua. origem = centro
uniform float u_forte = 1.0;
uniform float u_cinza = 0.35;
uniform float u_sem = 0.0;
uniform int u_pedras = 12;
uniform float u_nuvem = 0.16;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float k = ease3(t / 0.45);
	po(s, p, vec2(0.0, 0.02), u_nuvem * (0.45 + 0.55 * k), u_nuvem * 0.6 * (0.45 + 0.55 * k), 0.85 * (1.0 - smoothstep(0.15, 0.85, t)), u_sem);
	estouroPedra(s, p, vec2(0.0), t, u_forte, u_sem, u_pedras);
	s.rgb = mix(s.rgb, vec3(dot(s.rgb, vec3(0.42, 0.42, 0.2))) * vec3(1.15, 1.18, 1.12), u_cinza);
	COLOR = s * borda_quadro(UV);
}
