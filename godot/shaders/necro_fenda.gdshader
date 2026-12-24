// Espinhos de Osso: a rachadura que corre pelo chão do jogador até o fim da linha.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform float un = 234.0;         // pixels por unidade da prévia
uniform vec2 alvo = vec2(1.0, 0.0); // fim, no plano do chão
uniform float avanco = 0.0;
uniform float forca = 1.0;
varying vec2 vp;
void vertex() { vp = VERTEX; }
void fragment() {
	vec2 e = vec2(vp.x, -vp.y * 2.0) / un; vec4 o = vec4(0.0);
	float co = max(length(alvo), 0.01); vec2 d = alvo / co; float x = dot(e, d), y = dot(e, vec2(-d.y, d.x));
	float k = length(d * vec2(1.0, 0.5)); // na vertical a tela achata o comprimento: menos curvas, e mais estreitas
	y += ((ns(vec2(x * k * 16.0, 2.0)) - 0.5) * 0.13 + (ns(vec2(x * k * 55.0, 7.0)) - 0.5) * 0.035) * k;
	float w = 0.042 * mix(0.55, 1.0, (k - 0.5) * 2.0) * smoothstep(0.0, 0.18, x) * (1.0 - smoothstep(avanco * co - 0.14, avanco * co, x)) * (0.6 + 0.8 * ns(vec2(x * k * 9.0, 4.0)));
	float m = smoothstep(w, w * 0.45, abs(y)) * step(0.002, w), t2 = fbm(vp / un * 26.0), mo = smoothstep(w * 3.4 + 0.004, w * 1.2, abs(y) + (t2 - 0.5) * 0.05 * k) * step(0.004, w);
	over(o, mix(vec3(0.030, 0.022, 0.026), vec3(0.21, 0.15, 0.14), smoothstep(0.3, 0.7, t2)), mo * 0.85 * forca);
	over(o, vec3(0.006, 0.003, 0.010) + vec3(0.42, 0.09, 0.85) * smoothstep(w, 0.0, abs(y)) * 0.40 * forca, m * forca);
	COLOR = o;
}
