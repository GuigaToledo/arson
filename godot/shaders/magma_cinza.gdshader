shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// nuvem de cinza iluminada por baixo, com raios vulcânicos. origem = boca
uniform float dur = 3.6;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float k = smoothstep(0.0, 0.8, t) * (1.0 - smoothstep(dur - 1.0, dur, t));
	vec4 s = vec4(0.0);
	float h = q.y / (0.9 * (0.25 + 0.75 * k));
	if (k > 0.0 && q.y > -0.02 && h < 1.35) {
		float larg = 0.09 + 0.14 * h + 0.4 * smoothstep(0.55, 0.95, h);
		float x = q.x - 0.08 * h * h + (noise(vec2(h * 5.0 - t * 1.1, 2.0)) - 0.5) * 0.08;
		vec2 g = vec2(x * 7.0, q.y * 7.0 - t * 1.5);
		float n = fbm(g + fbm(g * 1.7 + vec2(0.0, -t * 0.6)) * 1.4);
		float d = abs(x) / larg + (0.5 - n) * 1.5;
		float m = smoothstep(1.0, 0.62, d) * smoothstep(-0.02, 0.12, q.y) * smoothstep(1.35, 1.0, h);
		float n2 = fbm(g + vec2(0.0, -0.45) + fbm(g * 1.7 + vec2(0.0, -t * 0.6)) * 1.4);
		float baixo = clamp((n - n2) * 3.0 + 0.35, 0.0, 1.0);
		float perto = exp(-h * 2.4);
		vec3 cinza = mix(vec3(0.025, 0.016, 0.022), vec3(0.24, 0.16, 0.15), smoothstep(0.3, 0.75, n));
		cinza += vec3(1.0, 0.3, 0.02) * baixo * baixo * (0.4 + 1.1 * perto) + vec3(1.0, 0.5, 0.05) * perto * perto * 0.6;
		over(s, cinza, m * min(1.0, k * 1.4) * 0.85);
	}
	for (int j = 0; j < 3; j++) {
		float fj = float(j);
		float passo = floor(t * 2.3 + fj * 0.37), fase = fract(t * 2.3 + fj * 0.37);
		if (hash(vec2(passo, fj + 4.0)) > 0.72 || fase > 0.42) continue;
		float pisca = (1.0 - fase / 0.42) * (0.55 + 0.45 * step(0.5, fract(fase * 17.0))) * k;
		vec2 a = vec2((hash(vec2(passo, fj)) - 0.5) * 0.5, 0.45 + 0.25 * hash(vec2(passo, fj + 1.0)));
		vec2 ab = vec2((hash(vec2(passo, fj + 2.0)) - 0.5) * 0.34, -0.16 - 0.2 * hash(vec2(passo, fj + 3.0)));
		float u0 = clamp(dot(q - a, ab) / dot(ab, ab), 0.0, 1.0);
		vec2 nrm = normalize(vec2(-ab.y, ab.x));
		float torto = (noise(vec2(u0 * 9.0, passo + fj * 7.0)) - 0.5) * 0.09 + (noise(vec2(u0 * 27.0, passo)) - 0.5) * 0.03;
		float d = length(q - (a + ab * u0 + nrm * torto * sin(3.1416 * u0)));
		soma(s, (vec3(1.0, 0.95, 1.0) * smoothstep(0.0075, 0.002, d) + vec3(0.7, 0.55, 1.0) * exp(-d * 40.0) * 0.7) * pisca);
	}
	COLOR = s * borda_quadro(UV);
}
