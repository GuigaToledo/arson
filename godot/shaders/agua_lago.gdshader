shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// alagado no chão com borda de espuma e ondulação. origem = centro
uniform float raio = 0.4;
uniform float dur = 3.0;
uniform float calma = 1.0;      // escudo ligado: fica leve (Fogo.acalma)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 q = vec2(p.x, p.y * 2.0);
	float d = length(q), a = atan(q.y, q.x);
	float r = raio * ease3(t / 0.6);
	float forca = 1.0 - smoothstep(dur - 0.9, dur, t);
	vec4 s = vec4(0.0);
	if (r > 0.005 && d < r * 1.6) {
		float R = r * (1.0 + (fbm(vec2(a * 2.6, t * 0.5)) - 0.5) * 0.55 + (fbm(q * 12.0) - 0.5) * 0.22);
		soma(s, vec3(0.0, 0.3, 0.7) * exp(-max(d - R, 0.0) * 9.0 / max(r * 2.0, 0.4)) * 0.25 * forca * (1.0 - smoothstep(r * 1.2, r * 1.6, d)));
		float ondas = sin(d * 48.0 - t * 11.0);
		vec3 w = agua(q * 10.0 + normalize(q + 0.0001) * (-t * 3.0), 0.3 + 0.25 * smoothstep(R * 0.6, R, d), t);
		w += vec3(0.2, 0.45, 0.6) * smoothstep(0.75, 1.0, ondas) * (1.0 - d / R) * 0.5;
		over(s, w, smoothstep(R + 0.008, R - 0.008, d) * forca * 0.85);
		over(s, ESPUMA, smoothstep(0.03, 0.0, abs(d - R + 0.012)) * forca * 0.9);
	}
	COLOR = s * borda_quadro(UV) * calma;
}
