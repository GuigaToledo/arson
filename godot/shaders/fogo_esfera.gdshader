shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
uniform float raio = 0.12;
uniform vec2 dir = vec2(1.0, 0.0);   // direção do voo (y para cima)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float R = raio * (1.0 + 0.02 * sin(t * 24.0));
	vec2 q = p / R;
	float d = length(q);
	if (d < 3.0) {
		soma(s, vec3(1.0, 0.36, 0.0) * exp(-max(d - 0.85, 0.0) * 2.8) * 0.5 * (1.0 - smoothstep(2.4, 3.0, d)));
		float tras = smoothstep(-0.2, 1.0, dot(q / max(d, 0.001), -dir));
		vec2 rq = gira(d * 1.9 - t * 3.4) * q;
		float n = fluxo(rq * 2.1, vec2(t * 0.7, -t * 1.3)), n2 = fluxo(rq * 4.6 + 3.0, vec2(-t * 1.6, t));
		float borda = (1.0 - d) * 1.5 + (n - 0.5) * (0.9 + 1.6 * tras) + (n2 - 0.5) * (0.35 + 0.9 * tras) + 0.14;
		float z = sqrt(max(0.0, 1.0 - min(d * d, 1.0)));
		vec2 sp = vec2(atan(q.x, z + 0.25) + t * 2.6, asin(clamp(q.y, -1.0, 1.0)));
		float faixa = sin(sp.x * 4.2 + sp.y * 3.6 + fbm(sp * 2.3 - t * 1.5) * 6.5);
		float fina = sin(sp.x * 9.0 - sp.y * 5.0 + n2 * 7.0 - t * 5.0);
		float tom = 0.40 + 0.25 * smoothstep(-0.15, 0.35, faixa) + 0.17 * smoothstep(0.55, 0.9, fina) * z + 0.30 * exp(-dot(q, q) * 2.6) - 0.28 * smoothstep(0.62, 1.05, d) + (n - 0.5) * 0.35;
		over(s, cor(mix(borda * 0.75, tom, smoothstep(0.02, 0.35, 1.0 - d))), smoothstep(-0.03, 0.06, borda));
		soma(s, vec3(1.0, 0.9, 0.6) * exp(-d * d * 5.0) * 0.22);
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
