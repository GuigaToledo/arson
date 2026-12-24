shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// chão derretido que esfria em vidro escuro: faixa de u_a até u_b (iguais = círculo). origem = nó
uniform vec2 u_a = vec2(0.0);
uniform vec2 u_b = vec2(0.0);
uniform float u_raio = 0.27;
uniform float u_quente = 1.0;    // 1 derretido, 0 vidro
uniform float u_f = 1.0;
uniform vec2 u_mundo = vec2(0.0);   // posição do nó no mundo: o desenho não anda com ele
void fragment() {
	vec2 q = noplano(vec2(vp.x, -vp.y) / u), a = noplano(u_a), ab = noplano(u_b) - a, g = q + noplano(u_mundo);
	float k = clamp(dot(q - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0), d = length(q - a - ab * k);
	vec4 s = vec4(0.0);
	float rr = d + (fbm(g * 7.0) - 0.5) * u_raio * 0.45, m = smoothstep(u_raio, u_raio * 0.92, rr);
	if (m > 0.0) {
		float n = fbm(g * 6.0 + 2.0), cr = abs(noise(g * 13.0 + fbm(g * 9.0) * 1.6) - 0.5), cr2 = abs(noise(g * 24.0 + 5.0) - 0.5);
		vec3 vid = mix(vec3(0.020, 0.012, 0.016), vec3(0.17, 0.070, 0.030), smoothstep(0.3, 0.75, n));
		vec2 nn = vec2(noise(g * 8.0 + 1.0) - 0.5, noise(g * 8.0 + 31.0) - 0.5);
		vid += vec3(1.0, 0.70, 0.42) * pow(max(0.0, 1.0 - length(nn + vec2(-0.12, 0.10)) * 2.6), 4.0) * 0.42;
		vid += vec3(1.0, 0.90, 0.75) * pow(max(0.0, 1.0 - length(nn * 1.2 + vec2(0.16, -0.08) + 0.05 * sin(t * 0.7)) * 3.0), 6.0) * 0.75;
		vid += vec3(1.0, 0.33, 0.03) * smoothstep(0.055, 0.0, cr) * (0.30 + u_quente) + vec3(0.9, 0.5, 0.2) * smoothstep(0.02, 0.0, cr2) * 0.18;
		vec3 c = mix(vid, magma(g * 8.0, 0.55 + u_quente * 0.4, t), smoothstep(0.22, 0.70, u_quente + (n - 0.5) * 0.35));
		over(s, c, m);
	}
	soma(s, AMBAR * smoothstep(0.10, 0.0, abs(rr - u_raio * 0.98)) * 0.5 * (0.25 + 0.75 * u_quente));
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
