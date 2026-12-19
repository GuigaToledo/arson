shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// explosão / muralha de chamas em pé, com fumaça de borda acesa. origem = base no chão.
uniform float larg = 0.2;
uniform float alt = 0.3;
uniform float dur = 0.9;
uniform float fumaca = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float k = t / dur;
	float sobe = ease3(t / (dur * 0.3)), baixa = smoothstep(0.55, 1.0, k);
	float L = larg * (0.6 + 0.4 * sobe) * (1.0 - 0.3 * baixa), A = alt * (0.45 + 0.55 * sobe) * (1.0 - 0.6 * baixa);
	vec2 c = vec2(0.0, A * 0.2);
	float fu = massa(p, c + vec2(0.0, A * 0.1 + t * 0.08), L * 1.35, A * 1.25, t * 0.45 + 7.0) - 0.1 - smoothstep(0.65, 1.0, k) * 1.3;
	over(s, mix(vec3(0.11, 0.035, 0.045), vec3(0.95, 0.24, 0.01), smoothstep(0.22, 0.02, fu) * (1.0 - smoothstep(0.5, 0.9, k))), smoothstep(0.0, 0.06, fu) * smoothstep(0.02, 0.3, t) * 0.88 * fumaca);
	fogo(s, massa(p, c, L, A, t) * 0.82 - baixa * 1.2);
	soma(s, vec3(1.0, 0.85, 0.45) * exp(-length(p - c) * 2.4 / larg) * (1.0 - clamp(t / 0.22, 0.0, 1.0)) * 1.4);
	COLOR = s * borda_quadro(UV);
}
