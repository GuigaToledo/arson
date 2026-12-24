shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// fênix da aurora: a pintura aprovada com asas que abrem e batem, cauda de fogo ondulando e corpo que se desfaz
uniform sampler2D folha_ : filter_linear_mipmap;
uniform float u_s = 1.26;
uniform float u_abre = 1.0;
uniform float u_bat = 0.0;
uniform float u_f = 1.0;
uniform float u_po = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, q = p / max(u_s, 0.02);
	vec4 s = vec4(0.0);
	float dl = length(p * vec2(0.8, 1.2));
	soma(s, mix(OURO, vec3(1.0, 0.95, 0.8), 0.4) * exp(-dl * 3.2) * 0.42 * smoothstep(0.75, 0.35, dl) * u_f);
	vec2 e = p / max(length(p), 0.001);
	soma(s, OURO * smoothstep(0.45, 0.9, noise(e * 4.0 + vec2(t * 0.25, 0.0))) * exp(-length(p) * 2.4) * 0.30 * u_abre * (1.0 - u_po) * u_f * smoothstep(0.75, 0.4, length(p)));
	float ax = abs(q.x);
	q.y -= (1.0 - u_abre) * ax * 0.9;
	q.x /= mix(0.42, 1.0, u_abre);
	ax = abs(q.x);
	q.y -= u_bat * pow(ax * 2.0, 1.7) * 0.10;
	float cd = smoothstep(-0.02, -0.36, q.y);
	q.x += sin(q.y * 13.0 + t * 5.5) * 0.030 * cd;
	q += (vec2(noise(q * 9.0 + vec2(0.0, -t * 3.0)), noise(q * 9.0 + vec2(7.0, -t * 3.0))) - 0.5) * 0.030 * (cd + smoothstep(0.22, 0.5, ax));
	vec2 w = vec2(0.5 + q.x, 0.42 - q.y * 1.4993);
	if (w.x > 0.002 && w.x < 0.998 && w.y > 0.002 && w.y < 0.998) {
		vec4 c = textureLod(folha_, w, 0.0);
		float er = fbm(q * 13.0 + fbm(q * 9.0) * 2.0) * 0.75 + noise(q * 70.0) * 0.25 - (0.12 - ax * 0.35), v = u_po <= 0.0 ? 1.0 : smoothstep(u_po * 1.5 - 0.32, u_po * 1.5 - 0.24, er);
		if (u_po > 0.0) c.rgb += vec3(1.0, 0.9, 0.6) * smoothstep(0.12, 0.0, er - u_po * 1.5 + 0.24);
		over(s, c.rgb * (0.90 + 0.25 * noise(q * 7.0 + vec2(0.0, -t * 4.0))), c.a * v * u_f);
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
