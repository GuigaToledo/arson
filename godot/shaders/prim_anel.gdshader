shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// anel de luz correndo pelo chão (ou no ar, com u_ar). origem = centro
uniform float u_raio = 0.5;
uniform float u_larg = 0.04;
uniform float u_dur = 0.6;
uniform bool u_ar = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float k = clamp(t / u_dur, 0.0, 1.0), d = length(u_ar ? p : noplano(p));
	COLOR = vec4(vec3(1.0, 0.72, 0.22) * smoothstep(u_larg, 0.0, abs(d - u_raio * ease3(k))) * (1.0 - k), 0.0);
	COLOR *= borda_fina(UV);
}
