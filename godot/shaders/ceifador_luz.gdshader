// Luzes do Ceifador. modo 0 = clarão redondo, modo 1 = chama da lanterna, modo 2 = poça de sombra no chão.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float modo = 0.0;
uniform float forca = 1.0;
uniform float sem = 1.0;
uniform float brilho = 0.0;
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float r = length(q);
	if (modo < 0.5) {
		vec2 d = q / max(r, 0.001);
		float ra = ns(d * 2.2 + sem - r * 1.5 + TIME), m = exp(-r * r * 7.0) * 1.2 + exp(-r * 3.4) * 0.6 * (0.5 + ra) * (1.0 - smoothstep(0.6, 1.0, r));
		m *= 1.0 - smoothstep(0.8, 1.0, r);
		COLOR = vec4(mix(vec3(0.40, 0.12, 1.0), vec3(1.0, 0.90, 1.0), exp(-r * r * 16.0)) * m * forca, 0.0);
	} else if (modo < 1.5) {
		vec2 u = vec2(q.x, 1.0 - UV.y); u.x += (ns(vec2(u.y * 3.0 - TIME * 4.0, sem)) - 0.5) * 0.9 * u.y;
		float w = 0.44 * (1.0 - u.y * 0.88) * smoothstep(-0.02, 0.16, u.y), n = ns(vec2(u.x * 3.0, u.y * 3.0 - TIME * 6.0) + sem);
		float d = abs(u.x) / max(w, 0.01) + (n - 0.5) * 0.9 * u.y, f = (1.0 - smoothstep(0.2, 1.1, d)) * (1.0 - smoothstep(0.35, 1.0, u.y + n * 0.25));
		vec2 e = (u - vec2(0.0, 0.15)) * vec2(1.0, 2.1);
		COLOR = vec4((vec3(0.50, 0.10, 1.0) * f + vec3(0.90, 0.62, 1.0) * exp(-dot(e, e) * 34.0) * 1.5) * forca, 0.0);
	} else {
		float d = r + (fbm(q * 2.6 + sem + TIME * 0.25) - 0.5) * 0.9, m = (1.0 - smoothstep(0.45, 1.0, d)) * (1.0 - smoothstep(0.85, 1.0, r)), n = fbm(q * 4.0 + vec2(TIME * 0.5, sem) - d * 2.0);
		COLOR = vec4(mix(vec3(0.008, 0.003, 0.018), vec3(0.34, 0.10, 0.82), clamp(smoothstep(0.52, 0.80, n) * (0.35 + brilho), 0.0, 1.0)) * m, m * 0.9) * forca;
	}
}
