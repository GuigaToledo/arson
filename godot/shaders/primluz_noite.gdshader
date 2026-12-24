shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// o chão escurece em volta e fica manchado de sombra por onde a onda passou
uniform float u_raio = 2.4;
uniform float u_f = 0.0;
uniform float u_onda = 0.0;
void fragment() {
	vec2 g = plano(vec2(vp.x, -vp.y) / u);
	float d = length(g);
	vec4 s = vec4(0.0);
	if (d < u_raio * 1.15) {
		vec2 e = g / max(d, 0.001);
		float lim = smoothstep(u_raio * 1.12, u_raio * 0.55, d), m = smoothstep(u_onda, u_onda - 0.25, d) * lim, v = fbm(g * 4.0 + vec2(t * 0.12, -t * 0.08));
		over(s, vec3(0.045, 0.020, 0.10), 0.56 * lim * (1.0 - 0.35 * exp(-d * 2.0)));
		over(s, vec3(0.02, 0.005, 0.05), m * smoothstep(0.35, 0.65, v) * 0.5);
		soma(s, VIO * smoothstep(0.025, 0.0, abs(v - 0.5)) * m * 0.16);
		soma(s, vec3(0.55, 0.42, 0.95) * smoothstep(0.55, 0.85, noise(e * 5.0 + vec2(t * 0.12, 0.0))) * exp(-d * 2.6) * 0.20);
	}
	COLOR = s * u_f;
	COLOR *= smoothstep(1.0, 0.6, length(UV * 2.0 - 1.0));
}
