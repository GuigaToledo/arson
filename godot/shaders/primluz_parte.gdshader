shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// a luz se parte no alvo: raios de prisma e estilhaços
uniform vec3 cor_ = vec3(1.0);
uniform float sem = 0.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = clamp(1.0 - t / 0.75, 0.0, 1.0), r = length(q), R = 0.21 * ease3(t / 0.35), x = r / max(R, 0.001);
	estrela4(s, q, 0.026 * (1.0 + t), cor_, pow(1.0 - clamp(t / 0.30, 0.0, 1.0), 1.5));
	vec2 e = q / max(r, 0.001);
	float ra = smoothstep(0.50, 0.80, noise(e * 5.0 + sem * 3.1) * 0.65 + noise(e * 15.0 + sem) * 0.35);
	soma(s, mix(vec3(1.0), arcoiris(clamp(x * 2.2 - 1.1, -1.0, 1.0)), smoothstep(0.0, 0.35, x)) * ra * smoothstep(1.0, 0.35, x) * smoothstep(0.0, 0.12, x) * f * f * 1.15);
	for (int n = 0; n < 7; n++) {
		float h = hash_n(vec2(float(n), sem * 3.0)), an = float(n) * 0.8976 + h * 0.9 + sem;
		vec2 c = vec2(cos(an), sin(an)) * (0.05 + 0.16 * h) * ease3(t / 0.5) - vec2(0.0, 0.30 * t * t), l = gira(-an - t * (4.0 + 6.0 * h)) * (q - c) / (0.013 + 0.012 * h);
		over(s, mix(tom(fract(sem * 0.083 + h * 0.5), 0.7), vec3(1.0), step(0.0, l.y) * 0.6), smoothstep(-0.1, 0.1, 1.0 - abs(l.x) - abs(l.y) * 2.1) * f);
	}
	COLOR = s * borda_quadro(UV);
}
