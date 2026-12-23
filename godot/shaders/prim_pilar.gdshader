shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// coluna de fogo em pé. origem = base
uniform float u_larg = 0.1;
uniform float u_alt = 0.6;
uniform float u_dur = 1.0;
uniform float u_sem = 0.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float H = u_alt * ease3(t / min(0.35, u_dur * 0.25)) + 0.001, f = 1.0 - trecho(t, u_dur * 0.4, u_dur), y = q.y / H, tm = t + u_sem;
	vec4 s = vec4(0.0);
	float n = fluxo(vec2(q.x / u_larg * 1.1 + sin(q.y * 9.0 - tm * 8.0) * 0.3, q.y * 5.0 - tm * 5.5), vec2(0.0, -tm * 1.6));
	float h = 1.05 - abs(q.x) / (u_larg * (0.75 + 0.5 * y)) + (n - 0.5) * 2.0 - smoothstep(0.55, 1.2, y) * 1.5 - smoothstep(0.0, -u_larg, q.y) * 1.5 - (1.0 - f) * 1.7;
	soma(s, AMBAR * exp(-abs(q.x) / u_larg * 1.2) * 0.28 * f * (1.0 - smoothstep(0.6, 1.2, y)) * smoothstep(-u_larg, 0.0, q.y));
	fogo(s, h * 0.95);
	COLOR = s * borda_quadro(UV);
}
