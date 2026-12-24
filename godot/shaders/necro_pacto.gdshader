// Pacto de Sangue: riscos de sangue acesos por cima do corpo ou da roupa (uma cópia do recorte, filha dele).
// COLOR = (quanto já acendeu, pulso / 4, semente / 32, força).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
varying flat vec4 par;
varying vec2 vl;
void vertex() { par = COLOR; vl = VERTEX; }
void fragment() {
	vec2 f = vl, px = TEXTURE_PIXEL_SIZE;
	float a = texture(TEXTURE, UV).a, b = par.r, lz = par.g * 4.0, s = par.b * 32.0;
	vec2 w = f * 0.020 + s; w += vec2(ns(w * 1.7), ns(w * 1.7 + 9.0)) * 1.5;
	float v = ns(w * vec2(1.5, 1.05)), lin = abs(fract(v * 3.4) - 0.5), ri = smoothstep(0.115, 0.055, lin) * smoothstep(0.20, 0.34, ns(f * 0.045 + s * 3.0)), ha = smoothstep(0.34, 0.05, lin);
	float alto = clamp(-f.y / 170.0 + 0.1, 0.0, 1.0), on = smoothstep(0.0, 0.18, b * 1.25 - (1.0 - alto) * 0.9 - 0.10 * ns(f * 0.09));
	float bb = clamp(a - texture(TEXTURE, UV + vec2(0.0, 3.0) * px).a, 0.0, 1.0), bd = clamp(a - texture(TEXTURE, UV + vec2(-2.0) * px).a, 0.0, 1.0) + clamp(a - texture(TEXTURE, UV + vec2(2.0, -2.0) * px).a, 0.0, 1.0);
	float cob = max(ri * on * 0.95, on * 0.22);
	vec3 k = vec3(0.95, 0.035, 0.030) * (0.80 + 0.5 * lz) * ri * on * 0.95 + vec3(1.0, 0.55, 0.40) * smoothstep(0.060, 0.010, lin) * ri * on * (0.35 + 0.6 * lz)
		+ vec3(0.85, 0.03, 0.03) * ha * on * (0.12 + 0.22 * lz) + vec3(1.0, 0.07, 0.04) * (bd * 0.22 + bb * 0.45) * on * (0.7 + 0.8 * lz);
	COLOR = vec4(k * a, cob * a) * par.a;
}
