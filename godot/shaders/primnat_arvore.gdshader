shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Gênese: a Árvore da Vida, 10 quadros de crescimento. Origem no pé do tronco
uniform sampler2D folha_ : filter_linear;
uniform float u_n = 0.0;
uniform float u_some = 1.0;
uniform float u_luz = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, g = p, G = vec2(5.0, 2.0);
	vec4 s = vec4(0.0);
	soma(s, vec3(0.30, 0.75, 0.28) * exp(-length((p - vec2(0.0, 0.42)) * vec2(1.0, 1.15)) * 5.5) * 0.30 * u_luz * smoothstep(0.46, 0.15, length((p - vec2(0.0, 0.42)) * vec2(1.0, 0.85))));
	g.x += 0.006 * sin(T * 1.6 + p.y * 4.0) * smoothstep(0.1, 0.6, g.y);
	vec2 c = vec2(0.5, 0.85) + vec2(g.x, -g.y / 1.2) / 0.94;
	float a = floor(min(u_n, 9.0)), b = min(a + 1.0, 9.0);
	vec4 v = mix(celula(folha_, c, G, a), celula(folha_, c, G, b), u_n >= 9.0 ? 0.0 : smoothstep(0.0, 1.0, u_n - a));
	float bri = noise(g * 38.0 + T * vec2(0.7, 0.3)), on = pow(0.5 + 0.5 * sin(g.y * 17.0 - T * 5.0), 8.0);
	v.rgb *= 0.98 + 0.30 * u_luz * smoothstep(0.45, 0.85, bri) * smoothstep(0.2, 0.35, g.y);
	v.rgb += v.a * JADE * on * u_luz * 0.35 * smoothstep(0.36, 0.2, g.y) * smoothstep(0.12, 0.02, abs(g.x));
	if (u_some < 1.0) {
		float h = fbm(g * 11.0) + g.y * 0.25, x = u_some * 1.25;
		v.rgb += v.a * vec3(0.7, 1.0, 0.5) * smoothstep(x - 0.24, x - 0.04, h) * 1.4;
		v *= smoothstep(x, x - 0.22, h);
	}
	por(s, v, 1.0);
	for (int i = 0; i < 7; i++) {      // seiva subindo pelo tronco
		float fi = float(i), k = fract(T * 1.1 + hash_n(vec2(fi, 2.0)));
		centelha(s, p, vec2(0.012 * sin(k * 9.0 + fi), 0.03 + 0.40 * k), 0.0058, vec3(0.45, 1.0, 0.35), u_luz * smoothstep(0.0, 0.1, k) * smoothstep(1.0, 0.85, k));
	}
	COLOR = s * borda_quadro(UV);
}
