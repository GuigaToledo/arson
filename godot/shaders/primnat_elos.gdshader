shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// corrente de elos de luz entre duas colunas (duas alturas)
uniform vec2 u_a;
uniform vec2 u_b;
uniform float u_g = 1.0;
uniform float u_f = 1.0;
uniform float sem = 0.0;
void corrente_(inout vec4 s, vec2 p, vec2 a, vec2 b, float cai, float z) {
	vec2 ab = b - a;
	float L = length(ab), k, y;
	if (abs(ab.x) > abs(ab.y) * 0.8) {
		k = (p.x - a.x) / ab.x;
		if (k < 0.0 || k > u_g || k > 1.0) return;
		y = (p.y - (a.y + ab.y * k - cai * 4.0 * k * (1.0 - k) + 0.004 * sin(T * 3.0 + k * 7.0 + z))) * abs(ab.x) / L;
	} else {      // parede de pé na tela: segue pela altura
		k = (p.y - a.y) / ab.y;
		if (k < 0.0 || k > u_g || k > 1.0) return;
		y = (p.x - (a.x + ab.x * k + 0.004 * sin(T * 3.0 + k * 7.0 + z))) * abs(ab.y) / L;
	}
	if (abs(y) > 0.07) return;
	float w = 0.0125, c = k * L / w, i = floor(c), x = (fract(c) - 0.5) * w, e, px = pixel();
	if (mod(i, 2.0) < 0.5) e = abs(length(vec2(x, y) / vec2(w * 0.86, w * 0.52)) - 1.0) * w * 0.52;
	else e = max(abs(y) - 0.0018, abs(x) - w * 0.62);
	soma(s, JADE * exp(-abs(y) * 85.0) * 0.26 * u_f);
	over(s, JADE * 0.95, smoothstep(0.0036 + px, 0.0036 - px, e) * u_f);
	over(s, vec3(0.88, 1.0, 0.93), smoothstep(0.0017 + px, 0.0017 - px, e) * u_f);
	soma(s, vec3(0.7, 1.0, 0.85) * exp(-abs(fract(k + z * 0.3 - T * 0.8) - 0.5) * 22.0) * exp(-abs(y) * 120.0) * u_f);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	corrente_(s, p, u_a, u_b, 0.032, sem);
	corrente_(s, p, u_a - vec2(0.0, 0.118), u_b - vec2(0.0, 0.118), 0.025, sem + 3.0);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
