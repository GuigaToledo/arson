shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// a vida chega: clarão e gotas de luz subindo em volta de quem recebe. origem = pés
uniform float u_dur = 1.9;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = clamp(t / 0.3, 0.0, 1.0) * clamp((u_dur - t) / 0.8, 0.0, 1.0);
	clarao(s, p - vec2(0.0, 0.15), vec3(1.0, 0.28, 0.30), 11.0, 0.55 * f);
	for (int i = 0; i < 12; i++) {
		float fi = float(i), k = fract(t * 0.8 + hash_n(vec2(fi, 3.0)));
		vec2 o = vec2((hash_n(vec2(fi, 1.0)) - 0.5) * 0.24 + 0.015 * sin(k * 9.0 + fi), 0.02 + k * 0.30);
		soma(s, mix(SANGUE, vec3(1.0, 0.8, 0.7), 0.4) * smoothstep(1.0, 0.1, length((p - o) / vec2(0.0055, 0.012))) * (1.0 - k) * f * 1.3);
	}
	COLOR = s * borda_quadro(UV);
}
