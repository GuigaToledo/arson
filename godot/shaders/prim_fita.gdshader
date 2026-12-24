shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// golpe do espírito: rastro de fogo de u_a até a cabeça, que vai a u_b em u_voo segundos
uniform vec2 u_a = vec2(0.0);
uniform vec2 u_b = vec2(1.0, 0.0);
uniform float u_voo = 0.14;
uniform float u_raio = 0.1;
uniform float u_arco = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float k = clamp(t / u_voo, 0.0, 1.0), z = max(0.0, k - 0.4), f = 1.0 - trecho(t, u_voo, u_voo + 0.08);
	vec2 c = mix(u_a, u_b, k) + vec2(0.0, u_arco * sin(3.1416 * k)), r = mix(u_a, u_b, z) + vec2(0.0, u_arco * sin(3.1416 * z)), g = p - c;
	vec4 s = vec4(0.0);
	fita(s, p, r, c, u_raio * 0.55, u_raio * 0.2, 2.0, f, t);
	if (length(g) < u_raio * 3.0) {
		soma(s, AMBAR * exp(-length(g) / u_raio * 1.3) * 0.7 * f * smoothstep(u_raio * 3.0, u_raio * 2.0, length(g)));
		fogo(s, 1.3 - length(g) / u_raio + (fluxo(g * 1.15 / u_raio - vec2(t * 6.0, 0.0), vec2(t, 0.0)) - 0.5) * 1.5 - (1.0 - f) * 2.0);
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
