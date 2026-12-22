shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// chuva de brasas em arco saindo da cratera. origem = boca
uniform float dur = 3.2;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float k = smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(dur - 0.7, dur, t));
	float brilho = 0.0, nucleo = 0.0;
	for (int i = 0; i < 40; i++) {
		float fi = float(i);
		float vida = 1.4 + 0.4 * hash(vec2(fi, 21.0));
		float idade = fract(t / vida + hash(vec2(fi, 22.0))) * vida;
		float vx = (hash(vec2(fi, 23.0)) - 0.5) * 1.0, vy = 0.6 + 0.78 * hash(vec2(fi, 24.0));
		float queda = 0.22 + 0.2 * hash(vec2(fi, 25.0));
		float acaba = (vy + sqrt(vy * vy + 3.8 * queda)) / 1.9;
		float t1 = min(idade, acaba), t0 = max(t1 - 0.13, 0.0);
		vec2 a = vec2(vx * t1, vy * t1 - 0.95 * t1 * t1), b = vec2(vx * t0, vy * t0 - 0.95 * t0 * t0);
		vec2 ab = b - a;
		float hh = clamp(dot(q - a, ab) / max(dot(ab, ab), 0.000001), 0.0, 1.0);
		float d = length(q - a - ab * hh) + hh * 0.0025;
		float apaga = 1.0 - smoothstep(acaba, acaba + 0.18, idade);
		nucleo += smoothstep(0.0075, 0.002, d) * apaga;
		brilho += 0.000008 / (d * d + 0.00008) * (1.0 - hh * 0.8) * apaga * 0.6;
	}
	vec4 s = vec4(0.0);
	soma(s, (vec3(1.0, 0.8, 0.3) * min(nucleo, 1.0) + vec3(1.0, 0.3, 0.0) * min(brilho, 0.9)) * k);
	COLOR = s * borda_quadro(UV);
}
