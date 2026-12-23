shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// chão em brasa de luz e as ondas que correm dele
uniform float u_r = 0.0;       // brasa
uniform float u_f = 0.0;
uniform float u_o = 0.0;       // onda
uniform float u_of = 0.0;
uniform float u_luz = 0.0;
void fragment() {
	vec2 g = plano(vec2(vp.x, -vp.y) / u);
	float d = length(g), n = fbm(g * 8.0 - vec2(0.0, t * 0.5)), m = noise(g * 15.0 + t);
	vec4 s = vec4(0.0);
	over(s, mix(OURO, vec3(1.0, 0.97, 0.85), n), smoothstep(u_r, u_r - 0.10, d + (n - 0.5) * 0.18) * u_f * 0.75 * step(0.01, u_r));
	soma(s, OURO * exp(-abs(d - u_r + (n - 0.5) * 0.10) * 16.0) * (0.15 + 1.1 * smoothstep(0.4, 0.7, fbm(g * 11.0 + t * 0.4))) * 0.6 * u_f);
	soma(s, (OURO * exp(-abs(d - u_o + (noise(g * 9.0) - 0.5) * 0.08) * 20.0) * 0.6 + TURQ * exp(-abs(d - u_o + 0.05) * 40.0) * 0.3) * (0.3 + 1.0 * smoothstep(0.35, 0.7, m)) * u_of);
	soma(s, vec3(1.0, 0.78, 0.4) * exp(-d * 2.6) * 0.40 * u_luz * smoothstep(1.0, 0.25, length(UV * 2.0 - 1.0)));
	COLOR = s * borda_quadro(UV);
}
