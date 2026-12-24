// Noite Eterna: a treva fecha a tela pelas bordas, com veias, e olhos se abrem nela. Tela inteira, por cima do mundo e abaixo dos botões.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float forca = 0.0;            // 0 a 1
uniform float prop = 1.78;
// um olho por casa da grade: devolve cor e cobertura
vec4 olho(vec2 g, float s) {
	vec2 c = floor(g), q = fract(g) - 0.5;
	float a = hash_n(c + s), b = hash_n(c + s + 17.0), d = hash_n(c + s + 41.0);
	if (a < 0.45) { return vec4(0.0); }
	float tm = mix(0.13, 0.30, b), ab = TIME * mix(0.10, 0.22, d) + b * 9.0;
	float fa = fract(ab), abre = smoothstep(0.0, 0.10, fa) * smoothstep(1.0, 0.86, fa) * (1.0 - 0.95 * smoothstep(0.0, 0.03, abs(fa - 0.5)) * 0.0 - 0.9 * (1.0 - smoothstep(0.0, 0.025, abs(fa - 0.52))));
	q -= (vec2(b, d) - 0.5) * (1.0 - tm * 2.0) * 0.9;
	float gi = (d - 0.5) * 0.9; q = mat2(vec2(cos(gi), sin(gi)), vec2(-sin(gi), cos(gi))) * q / tm;
	float bo = 0.46 * abre * (1.0 - q.x * q.x), r = length(q * vec2(1.0, 1.0));
	float den = smoothstep(0.0, 0.10, bo - abs(q.y)) * step(abs(q.x), 1.0);
	float ir = smoothstep(0.46, 0.36, r), pu = smoothstep(0.10, 0.04, abs(q.x) + abs(q.y) * 0.10);
	vec3 co = b > 0.5 ? vec3(1.0, 0.10, 0.03) : vec3(1.0, 0.42, 0.06);
	vec3 k = mix(vec3(0.20, 0.03, 0.03), co * (0.55 + 0.7 * smoothstep(0.42, 0.12, r)), ir) * (1.0 - pu * ir) * den;
	k += co * exp(-r * 2.6) * 0.16 * abre;
	return vec4(k, den);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q * vec2(0.92, 1.0)), n = fbm(vec2(q.x * prop, q.y) * 1.7 + vec2(TIME * 0.05, -TIME * 0.03)), n2 = fbm(vec2(q.x * prop, q.y) * 4.5 - n * 2.0 - TIME * 0.06);
	float bo = mix(1.75, 0.80, forca), t = smoothstep(bo - 0.34, bo + 0.36, r + (n - 0.5) * 0.75 + (n2 - 0.5) * 0.25);
	float ve = pow(max(0.0, 1.0 - abs(n2 - 0.5) * 11.0), 3.0) * smoothstep(0.05, 0.6, t);
	vec3 k = mix(vec3(0.012, 0.004, 0.022), vec3(0.070, 0.012, 0.050), n2) + vec3(0.42, 0.02, 0.05) * ve * 0.55;
	vec4 o = vec4(k * t, t * 0.96) + vec4(0.0, 0.0, 0.0, 0.22 * forca);
	vec4 e = olho(vec2(UV.x * prop, UV.y) * 5.0, 3.0) + olho(vec2(UV.x * prop, UV.y) * 9.0 + 0.37, 60.0) * 0.8;
	o.rgb += e.rgb * smoothstep(0.45, 0.85, t) * forca * 1.15;
	COLOR = o * smoothstep(0.0, 0.08, forca);
}
