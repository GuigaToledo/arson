shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Aceleração: o vento se junta nas costas e dois raios caem ali quando as asas abrem. u_abre = quando
uniform float u_abre = 0.35;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 c = vec2(0.0, 0.17);
	float f = step(u_abre - 0.08, t) * (1.0 - smoothstep(u_abre + 0.1, u_abre + 0.35, t)), g = smoothstep(0.0, u_abre, t) * (1.0 - step(u_abre, t));
	for (int i = 0; i < 5; i++) { float fi = float(i), an = fi * 1.257; corrente(s, p, c + vec2(cos(an), sin(an) * 0.7) * 0.32, c, 0.04, 0.01, g, fi * 4.0); }
	raioReal(s, p, c + vec2(-0.12, 0.75), c, 0.0085, 0.12, f, 3.0);
	raioReal(s, p, c + vec2(0.17, 0.75), c, 0.0065, 0.14, f, 9.0);
	clarao(s, p - c, vec3(0.7, 0.75, 1.0), 7.0, f);
	COLOR = s * borda_quadro(UV);
}
