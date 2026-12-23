shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// quem recebe a vida: claridade no chão e sinais de cura subindo. Origem nos pés
uniform float u_f = 0.0;
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float d = length(plano(p, vec2(0.0)));
	soma(s, vec3(0.45, 1.0, 0.45) * (exp(-abs(d - 0.11) * 55.0) * 0.7 + exp(-d * 13.0) * 0.45) * u_f);
	for (int i = 0; i < 7; i++) {
		float fi = float(i), k = fract(hash_n(vec2(fi, sem)) + T * 0.55), r = 0.0095, a = sin(3.1416 * k) * u_f;
		vec2 q = abs(p - vec2((hash_n(vec2(fi, sem + 1.0)) - 0.5) * 0.17, 0.02 + 0.32 * k));
		if (q.x + q.y > 0.05) continue;
		float m = min(max(q.x - r, q.y - r * 0.33), max(q.y - r, q.x - r * 0.33));
		soma(s, vec3(0.35, 1.0, 0.4) * exp(-max(m, 0.0) * 180.0) * 0.5 * a);
		over(s, vec3(0.88, 1.0, 0.82), smoothstep(0.0014, -0.0014, m) * a);
	}
	COLOR = s * borda_quadro(UV);
}
