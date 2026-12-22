shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// lago de lava no chão, com rachaduras incandescentes em volta. origem = centro
uniform float raio = 0.3;
uniform float dur = 4.0;
uniform float quente = 0.35;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 q = vec2(p.x, p.y * 2.0);
	float d = length(q), a = atan(q.y, q.x);
	float r = raio * ease3(t / 0.4);
	float forca = 1.0 - smoothstep(dur - 0.9, dur, t);
	vec4 s = vec4(0.0);
	if (r > 0.005 && d < r * 1.9) {
		float R = r * (1.0 + (fbm(vec2(cos(a), sin(a)) * 2.3 + vec2(t * 0.21, -t * 0.17)) - 0.5) * 0.75 + (fbm(q * 11.0) - 0.5) * 0.35);
		over(s, vec3(0.03, 0.006, 0.006), 0.7 * forca * smoothstep(R * 1.5, R, d));
		float rach = 1.0 - smoothstep(0.0, 0.035, abs(fbm(q * 7.0 + 3.0) - 0.5));
		soma(s, vec3(1.0, 0.34, 0.0) * rach * smoothstep(R * 1.75, R * 1.05, d) * forca * 0.85);
		soma(s, vec3(1.0, 0.27, 0.0) * exp(-max(d - R, 0.0) * 9.0 / max(r * 2.0, 0.5)) * 0.4 * forca * smoothstep(r * 1.9, r, d));
		over(s, magma(q * 11.0, quente, t), smoothstep(R + 0.006, R - 0.006, d) * forca);
		soma(s, vec3(1.0, 0.78, 0.22) * smoothstep(0.022, 0.0, abs(d - R + 0.01)) * forca);
	}
	COLOR = s * borda_quadro(UV);
}
