shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// chão carbonizado com trincas acesas. origem = centro
uniform float u_raio = 0.4;
uniform float u_dur = 3.0;
void fragment() {
	vec2 q = noplano(vec2(vp.x, -vp.y) / u);
	float f = 1.0 - smoothstep(u_dur - 1.0, u_dur, t);
	float m = smoothstep(0.03, -0.03, length(q) - u_raio * ease3(t / 0.3) * (0.75 + fbm(q * 9.0) * 0.5)) * f;
	vec4 s = vec4(0.0);
	over(s, vec3(0.018, 0.007, 0.006), m * 0.85);
	soma(s, vec3(1.0, 0.38, 0.02) * m * smoothstep(0.06, 0.0, abs(fbm(q * 15.0) - 0.5)) * mix(1.0, 0.35, t / u_dur));
	COLOR = s * borda_quadro(UV);
}
