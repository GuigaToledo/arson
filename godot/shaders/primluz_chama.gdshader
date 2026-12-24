shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// chama de luz: ouro por fora, branca por dentro, fios turquesa. Origem no pé da chama
uniform vec2 u_r = vec2(0.17, 0.36);
uniform float u_f = 0.0;
uniform float u_al = 0.9;
uniform float sem = 0.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u / u_r;
	vec4 s = vec4(0.0);
	if (u_f > 0.003 && abs(q.x) < 1.7 && q.y > -0.45 && q.y < 1.75) {
		float y = max(q.y, 0.0);
		vec2 g = vec2(q.x * 1.7 + sem, q.y * 1.25 - t * 2.4);
		g += (vec2(fbm(g * 1.3), fbm(g * 1.3 + 4.0)) - 0.5) * 1.1;
		float n = fbm(g * vec2(1.7, 0.95)), h = ((1.0 - abs(q.x) * (1.0 + 0.45 * y)) * 1.10 - 0.60 * y + (n - 0.5) * (1.1 + 1.5 * y) - smoothstep(0.0, -0.35, q.y) * 1.3 - smoothstep(0.8, 1.7, q.y) * 1.2) - (1.0 - u_f) * 1.1;
		vec3 k = mix(vec3(0.80, 0.34, 0.04), OURO, smoothstep(0.02, 0.26, h));
		k = mix(k, vec3(1.0, 0.95, 0.72), smoothstep(0.25, 0.55, h));
		k = mix(k, vec3(1.0), smoothstep(0.55, 0.85, h));
		k = mix(k, TURQ, smoothstep(0.07, 0.0, abs(h - 0.07)) * 0.45 * smoothstep(0.45, 0.6, n) * u_f);
		vec2 l = q * vec2(1.0, 0.7) - vec2(0.0, 0.3);
		float bo = smoothstep(1.7, 0.9, abs(q.x)) * smoothstep(1.75, 0.9, q.y) * smoothstep(-0.45, -0.1, q.y);
		soma(s, OURO * exp(-dot(l, l) * 1.6) * 0.25 * u_f * bo);
		over(s, k, smoothstep(0.0, 0.10, h) * u_al * smoothstep(0.0, 0.35, u_f) * smoothstep(1.75, 1.35, q.y) * smoothstep(1.7, 1.3, abs(q.x)));
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
