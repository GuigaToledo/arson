shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// golfada de lava líquida voando: cabeça gorda e rabo que escorre. origem = cabeça
uniform vec2 dir = vec2(0.0, 1.0);
uniform float raio = 0.045;
void fragment() {
	vec2 w = vec2(vp.x, -vp.y) / u;
	float r = raio * smoothstep(0.0, 0.12, t);
	float al = dot(w, dir), la = dot(w, vec2(-dir.y, dir.x));
	float L = raio * 6.5 * min(1.0, t * 3.0 + 0.05);
	vec4 s = vec4(0.0);
	if (length(w) < L + raio * 3.0) {
		float n = fbm(vec2(al * 38.0 + t * 9.0, la * 44.0));
		float kk = clamp(-al / max(L, 0.001), 0.0, 1.0);
		float d = al > 0.0 ? length(vec2(al * 0.85, la)) - r
			: abs(la + sin(al * 70.0 + t * 14.0) * r * 0.45 * kk) - r * (1.0 - 0.86 * kk) + step(L, -al);
		d += (n - 0.5) * r * 0.45;
		soma(s, vec3(1.0, 0.3, 0.0) * exp(-max(d, 0.0) * 55.0) * 0.55);
		over(s, vec3(0.4, 0.02, 0.01), smoothstep(0.013, 0.006, d));
		vec3 liq = magma(vec2(al * 34.0 - t * 5.0, la * 40.0), 0.95, t);
		liq = mix(liq, vec3(1.0, 0.34, 0.0), smoothstep(-r * 0.6, 0.0, d) * 0.75);
		liq = mix(liq, vec3(1.0, 0.9, 0.45), smoothstep(-r * 0.25, -r * 0.9, d) * (1.0 - kk) * 0.6);
		over(s, liq, smoothstep(0.003, -0.003, d));
	}
	COLOR = s * borda_quadro(UV);
}
