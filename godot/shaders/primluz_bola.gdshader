shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// magia inimiga pega pelo silêncio: a chama para no ar (u_tl), perde a cor (u_g) e vira cinza (u_po)
uniform float u_tl = 0.0;
uniform float u_g = 0.0;
uniform float u_po = 0.0;
uniform vec2 u_dir = vec2(0.0);
uniform float sem = 0.0;
uniform vec3 cor_ = vec3(1.0, 0.36, 0.04);
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u / 0.056;
	float cd = length(u_dir) > 0.5 ? 1.0 : 0.0, x = cd > 0.5 ? dot(q, -u_dir) : q.y, y = cd > 0.5 ? dot(q, vec2(-u_dir.y, u_dir.x)) : q.x, al = max(x, 0.0) * mix(0.55, 0.33, cd);
	vec2 g = vec2(x * 0.9 - u_tl * 4.6, y * 1.25 + sem);
	g += (vec2(fbm(g * 1.2), fbm(g * 1.2 + 3.0)) - 0.5) * 1.3;
	float n = fbm(g * 1.35), h = 1.05 - length(vec2(x < 0.0 ? x : x * 0.12, y * (1.0 + al * 0.35))) - al * 0.62 + (n - 0.5) * (0.8 + 1.3 * min(al, 1.4));
	float er = noise(q * 4.5 + sem) * 0.6 + noise(q * 11.0 + sem) * 0.4, v = smoothstep(u_po * 1.25 - 0.12, u_po * 1.25 - 0.06, er);
	vec3 k = mix(cor_ * 0.55, cor_, smoothstep(0.0, 0.22, h));
	k = mix(k, mix(cor_, vec3(1.0, 1.0, 0.7), 0.6), smoothstep(0.2, 0.48, h));
	k = mix(k, vec3(1.0, 0.98, 0.9), smoothstep(0.48, 0.85, h));
	if (u_po > 0.0) k += vec3(1.0) * smoothstep(0.10, 0.0, er - u_po * 1.25 + 0.06);
	vec4 s = vec4(0.0);
	soma(s, cor_ * exp(-dot(q, q) * 0.28) * 0.45 * (1.0 - u_po));
	over(s, k, smoothstep(0.0, 0.09, h) * v);
	s.rgb = mix(s.rgb, vec3(dot(s.rgb, vec3(0.32, 0.52, 0.16))) * vec3(0.94, 1.02, 1.12) * 1.08, u_g);
	COLOR = s * borda_quadro(UV);
}
