shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// sombra viva agarrada nos pés: lado_ 0 = poça e labaredas de trás, 1 = labaredas da frente
uniform float u_f = 0.0;
uniform float lado_ = 0.0;
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = u_f;
	if (f > 0.003) {
		if (lado_ < 0.5) {
			vec2 g = plano(p), w = vec2(fbm(g * 7.0 + vec2(t * 0.25, sem)), fbm(g * 7.0 + vec2(sem, -t * 0.22))) - 0.5;
			float po = 0.20 * f - length(g) + w.x * 0.13;
			over(s, vec3(0.012, 0.004, 0.03), smoothstep(-0.05, 0.07, po) * 0.92);
			soma(s, VIO * smoothstep(0.09, 0.0, abs(po)) * smoothstep(0.35, 0.7, fbm(g * 13.0 + w * 3.0 - t * 0.2)) * 0.55 * f);
		}
		vec2 q = (p + vec2(0.0, lado_ < 0.5 ? -0.02 : 0.035)) / vec2(0.115, 0.165 * f);
		if (abs(q.x) < 1.6 && q.y > -0.3 && q.y < 1.6) {
			vec2 h = vec2(q.x * 2.1 + sem * 3.0 + lado_ * 5.0, q.y * 1.5 - t * 1.15);
			h += (vec2(fbm(h * 1.3), fbm(h * 1.3 + 6.0)) - 0.5) * 1.3;
			float n = fbm(h * vec2(1.8, 1.0)), cv = lado_ < 0.5 ? 1.0 - abs(q.x) * 0.9 : 0.25 + abs(q.x) * 0.75 - max(abs(q.x) - 0.95, 0.0) * 3.0;
			float k = cv - max(q.y, 0.0) * 0.85 + (n - 0.5) * 2.0 - smoothstep(0.0, -0.3, q.y) * 1.2 - (lado_ < 0.5 ? 0.10 : 0.18);
			vec3 z = mix(vec3(0.78, 0.58, 1.0), VIO * 0.8, smoothstep(0.0, 0.10, k));
			z = mix(z, vec3(0.03, 0.008, 0.07), smoothstep(0.07, 0.24, k));
			z = mix(z, vec3(0.010, 0.003, 0.024), smoothstep(0.3, 0.6, k));
			over(s, z, smoothstep(0.0, 0.06, k) * f * 0.95 * smoothstep(-0.22, 0.10, q.y + (n - 0.5) * 0.35) * smoothstep(1.6, 1.2, q.y));
		}
	}
	COLOR = s * borda_quadro(UV);
}
