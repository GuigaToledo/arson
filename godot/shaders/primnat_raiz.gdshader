shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// raiz que corre pelo chão até o alvo e devolve a seiva. Origem na árvore
uniform sampler2D folha_ : filter_linear, repeat_disable;
uniform vec2 u_b = vec2(0.4, 0.1);
uniform float u_g = 0.0;
uniform float u_f = 1.0;
uniform float u_seiva = 0.0;
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, d = plano(u_b, vec2(0.0)), q = plano(p, vec2(0.0));
	vec4 s = vec4(0.0);
	float L = max(length(d), 0.01);
	d /= L;
	float k = dot(q, d) / L, y = dot(q, vec2(-d.y, d.x)) * (mod(sem, 2.0) < 1.0 ? 1.0 : -1.0);
	if (k > 0.0 && k < u_g + 0.02 && abs(y) < 0.17) {
		vec2 c = vec2(0.036 + k * 0.93, 0.5 - y / 0.34);
		vec4 v = pre(textureLod(folha_, c, 0.0));
		float so = textureLod(folha_, c + vec2(-0.004, 0.05), 0.0).a, pu = pow(0.5 + 0.5 * sin(k * 15.0 + T * 9.0 + sem * 2.0), 10.0);
		over(s, vec3(0.0), 0.5 * so * (1.0 - v.a) * u_f * smoothstep(u_g + 0.02, u_g - 0.05, k));
		v *= smoothstep(u_g + 0.02, u_g - 0.05, k) * smoothstep(0.17, 0.13, abs(y));
		v.rgb += v.a * JADE * pu * 0.75 * u_seiva;
		por(s, v, u_f * 0.97);
		soma(s, JADE * exp(-abs(y) * 20.0) * (0.05 + 0.25 * pu) * u_seiva * u_f * smoothstep(u_g, u_g - 0.1, k) * smoothstep(0.17, 0.12, abs(y)));
	}
	if (u_seiva > 0.0) for (int i = 0; i < 6; i++) {      // gotas de vida voltando para a árvore
		float fi = float(i), m = fract(T * 0.68 + hash_n(vec2(fi, 2.0 + sem)));
		vec2 o = mix(u_b + vec2((hash_n(vec2(fi, 4.0)) - 0.5) * 0.10, 0.17), u_b + vec2(0.0, 0.03), smoothstep(0.0, 0.25, m));
		o = mix(o, vec2(0.0, 0.03), smoothstep(0.2, 1.0, m)) + vec2(0.0, 0.03 * sin(m * 3.14));
		centelha(s, p, o, 0.0058, vec3(0.45, 1.0, 0.35), u_seiva * u_f * smoothstep(0.0, 0.08, m) * smoothstep(1.0, 0.9, m));
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
