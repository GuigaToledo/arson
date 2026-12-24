shader_type canvas_item;
render_mode blend_premul_alpha;
// O nome forjado: chamas sobem do contorno, o metal esfria depois da batida e um brilho corre pela lâmina.
#include "fogo_comum.gdshaderinc"
uniform sampler2D nome : filter_linear;
uniform vec2 margem = vec2(0.08, 0.40);     // sobra dos lados e em cima, em frações do logo
uniform float quente = 0.0;
uniform float chamas = 1.0;
uniform float opaco = 1.0;
float al(vec2 q) { return (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) ? 0.0 : texture(nome, q).a; }
void fragment() {
	vec2 q = vec2(UV.x * (1.0 + 2.0 * margem.x) - margem.x, UV.y * (1.0 + margem.y + 0.12) - margem.y);
	float f = 0.0;
	// a altura da chama sai de uma soma suave: quanto do nome existe logo abaixo deste ponto
	float gr = hash_n(floor(FRAGCOORD.xy) + fract(t) * 61.0);
	float sw = fbm(vec2(q.x * 11.0, q.y * 4.5 + t * 1.3)) - 0.5;
	float sw2 = fbm(vec2(q.x * 26.0 + 3.0, q.y * 9.0 + t * 2.2)) - 0.5;
	float pes = 0.0;
	for (int i = 0; i < 14; i++) {
		float k = (float(i) + gr) / 14.0;
		float w = (1.0 - k) * (1.0 - k);
		f += al(q + vec2((sw * 0.12 + sw2 * 0.05) * k, 0.01 + k * 0.40)) * w;
		pes += w;
	}
	f = clamp(f / pes * 2.1, 0.0, 1.0);
	float n = fbm(vec2(q.x * 17.0, q.y * 6.5 + t * 2.1)) * 0.65 + fbm(vec2(q.x * 34.0 + 5.0, q.y * 12.0 + t * 3.0)) * 0.45;
	float h = f * (0.10 + 1.55 * n) - (1.0 - f) * 0.16;
	h *= smoothstep(-margem.y, -margem.y + 0.16, q.y) * smoothstep(-margem.x, -margem.x + 0.05, q.x) * smoothstep(1.0 + margem.x, 0.95 + margem.x, q.x);
	h *= chamas;
	vec4 s = vec4(0.0);
	float ha = 0.0;
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.047; ha += al(q + vec2(cos(a) * 0.022, sin(a) * 0.065)); }
	over(s, vec3(0.02, 0.0, 0.0), ha / 6.0 * 0.75);
	over(s, cor(h * 0.80), smoothstep(0.08, 0.40, h));
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
		vec4 m = texture(nome, q);
		vec3 b = m.rgb;
		float bs = smoothstep(0.55, 0.95, b.r) * smoothstep(0.30, 0.6, b.r - b.b);
		b *= mix(1.0, 0.75 + 0.7 * fbm(vec2(q.x * 20.0, q.y * 8.0 + t * 0.9)), bs);
		float br = smoothstep(0.05, 0.0, abs(q.x + q.y * 0.18 - fract(t * 0.16) * 2.4 + 0.3));
		b += vec3(1.0, 0.75, 0.5) * br * 0.45 * smoothstep(0.2, 0.6, dot(b, vec3(0.33)));
		b = mix(b, cor(0.35 + 0.60 * fbm(q * vec2(9.0, 4.0) + t * 0.3) + 0.25 * quente), quente * 0.9);
		over(s, b, m.a);
	}
	COLOR = s * opaco;
}
