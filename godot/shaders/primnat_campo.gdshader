shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Gênese: o chão floresce em volta da árvore
uniform float raio_ = 1.1;
uniform float u_cresce = 0.0;
uniform float u_some = 1.0;
uniform float u_luz = 0.0;
uniform float u_anel = 0.0;
void fragment() {
	vec2 q = plano(vec2(vp.x, -vp.y) / u, vec2(0.0));
	vec4 s = vec4(0.0);
	float d = length(q), R = raio_ * u_cresce, b = smoothstep(R, R - 0.16, d + (noise(q * 7.0) - 0.5) * 0.16) * u_some, gm = fbm(q * 15.0);
	vec3 gv = mix(vec3(0.02, 0.10, 0.035), vec3(0.10, 0.36, 0.10), smoothstep(0.35, 0.7, gm)) * (0.7 + 0.6 * exp(-d * 1.6));
	over(s, gv, b * smoothstep(0.34, 0.52, gm + 0.25 * exp(-d * 3.0)) * 0.80);
	vec2 g = q * 13.0, id = floor(g), f = fract(g) - 0.5 - (sorte(id) - 0.5) * 0.5;
	float fl = step(0.86, hash_n(id + 3.0)) * b, an = atan(f.y, f.x), rr = length(f);
	over(s, hash_n(id + 5.0) < 0.5 ? vec3(1.0, 0.95, 0.70) : vec3(0.75, 1.0, 0.88), fl * smoothstep(0.03, -0.03, rr - 0.12 - 0.06 * cos(an * 5.0)));
	over(s, vec3(1.0, 0.72, 0.16), fl * smoothstep(0.06, 0.03, rr));
	soma(s, vec3(0.16, 0.38, 0.16) * u_luz * exp(-d * 2.4));
	soma(s, JADE * exp(-abs(d - R) * 22.0) * 0.5 * u_anel);
	COLOR = s * borda_quadro(UV);
}
