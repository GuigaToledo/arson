shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Caos: o chão escurece na zona, raios abrem cicatrizes nele e correm pela beirada
uniform float u_r = 0.96;
uniform float u_f = 1.0;
uniform float u_surto = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 g = plano(p, vec2(0.0));
	float d = length(g), an0 = atan(g.y, g.x), n = noise(g * 9.0 + T);
	over(s, vec3(0.012, 0.003, 0.03), (0.42 * smoothstep(u_r * 0.95, u_r * 0.15, d + (n - 0.5) * 0.14) + 0.30 * smoothstep(0.10, 0.0, abs(d - u_r * 0.93 + (n - 0.5) * 0.07))) * step(d, u_r * 1.2));
	soma(s, matiz(floor(T * 5.0)) * exp(-d * 3.4) * 0.06 * (1.0 + 3.0 * u_surto));
	float cel = floor(an0 * 2.2 + floor(T * 6.0) * 1.7), beira = u_r * 0.94 + quebra(an0 * 0.55 * u_r, floor(T * 13.0) * 3.0) * 0.07;
	if (abs(an0) < 3.10) fioC(s, abs(d - beira) * 0.62, 0.0021, step(0.30, hash(vec2(cel, floor(T * 7.0)))) * 0.85, matiz(cel));
	for (int i = 0; i < 6; i++) {
		float fi = float(i), q = floor(T * 5.0 + fi * 0.37), an = 6.283 * hash(vec2(q, fi + 1.0));
		raioC(s, p, vec2(cos(an + 0.7), sin(an + 0.7) * 0.5) * u_r * 0.18, vec2(cos(an), sin(an) * 0.5) * u_r * (0.42 + 0.5 * hash(vec2(q, fi + 2.0))), 0.0026, 0.10, step(0.35, hash(vec2(q, fi + 6.0))) * (1.0 - smoothstep(0.35, 1.0, fract(T * 5.0 + fi * 0.37))), fi * 13.0, matiz(fi + q));
	}
	COLOR = s * u_f * borda_quadro(UV);
}
