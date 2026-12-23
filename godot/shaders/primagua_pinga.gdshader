shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// gotas grossas em arco. origem = de onde saltam
uniform float u_e = 1.0;
uniform float u_sem = 0.0;
uniform int u_quantas = 12;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	for (int i = 0; i < u_quantas; i++) {
		float fi = float(i) + u_sem;
		vec2 v = vec2((hash_n(vec2(fi, 1.0)) - 0.5) * 1.1, 0.45 + 0.65 * hash_n(vec2(fi, 2.0))) * u_e;
		vec2 o = vec2((hash_n(vec2(fi, 5.0)) - 0.5) * 0.09, (hash_n(vec2(fi, 6.0)) - 0.5) * 0.05) + v * t + vec2(0.0, -1.9 * t * t);
		if (o.y < -0.13) continue;
		vec2 w = p - o;
		if (dot(w, w) > 0.0016) continue;
		vec2 dr = normalize(v + vec2(0.0, -3.8 * t));
		float l = dot(w, dr), q = dot(w, vec2(-dr.y, dr.x)), r = (0.0045 + 0.006 * hash_n(vec2(fi, 3.0))) * u_e * max(0.0, 1.0 - t * 0.7) * smoothstep(0.02, 0.16, t);
		float d = length(vec2(q, l * (l > 0.0 ? 0.75 : 0.38))) - r;
		if (d > 0.02) continue;
		soma(s, vec3(0.0, 0.35, 0.7) * exp(-max(d, 0.0) * 240.0) * 0.35);
		over(s, mix(vec3(0.05, 0.45, 0.85), vec3(0.85, 0.98, 1.0), smoothstep(-r, r * 0.6, q + l * 0.4)), smoothstep(0.002, -0.002, d));
	}
	COLOR = s * borda_quadro(UV);
}
