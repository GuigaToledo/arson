// Meia-lua do corte da foice. UV.x = idade (0 agora, 1 velho), UV.y = 0 por dentro e 1 no fio.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float forca = 1.0;
void fragment() {
	float x = UV.x, y = UV.y, n = fbm(vec2(x * 2.2 - TIME * 1.5, y * 13.0)), n2 = fbm(vec2(x * 5.0 - TIME * 3.0, y * 30.0 + 4.0)), ve = pow(max(1.0 - x, 0.0), 1.3);
	float corpo = smoothstep(0.10 + 0.45 * x, 0.98, y + (n - 0.5) * 0.55) * ve, fio = smoothstep(0.90 - 0.05 * x, 0.985, y) * (1.0 - smoothstep(0.985, 1.0, y)) * pow(max(1.0 - x, 0.0), 0.8);
	float ris = smoothstep(0.55, 0.80, n2) * smoothstep(0.2, 0.9, y) * ve;
	vec3 k = vec3(0.20, 0.045, 0.55) * corpo * 1.15 + vec3(0.62, 0.30, 1.0) * ris * 0.8 + vec3(1.0, 0.93, 1.0) * fio * 1.25 + vec3(0.75, 0.02, 0.10) * smoothstep(0.72, 0.86, y) * (1.0 - smoothstep(0.88, 0.95, y)) * ve * n * 0.9;
	COLOR = vec4(k, corpo * 0.55 + fio * 0.6) * forca * smoothstep(0.0, 0.11, x - 0.05 * (1.0 - y));
}
