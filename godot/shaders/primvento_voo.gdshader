shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso: o ar que sobe e mergulha junto com o dragão. u_m = 0..1 do voo
uniform float u_m = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		float fi = float(i), x = (fi - 1.5) * 0.05;
		corrente(s, p, vec2(x * 1.6 - 0.05, 0.02), vec2(x - 0.20, 0.55), 0.05, 0.05, smoothstep(0.0, 0.2, u_m) * (1.0 - smoothstep(0.45, 0.7, u_m)), fi * 5.0);
		corrente(s, p, vec2(0.26 + x * 0.6, 0.62), vec2(0.017 + x * 0.5, 0.008), 0.02, 0.03, smoothstep(0.72, 0.95, u_m), fi * 7.0 + 40.0);
	}
	COLOR = s * borda_quadro(UV);
}
