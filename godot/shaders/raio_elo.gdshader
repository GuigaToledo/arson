shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// salto do Chain Lightning. origem = de onde sai; ponta = onde chega (unidades, y para cima)
uniform vec2 ponta = vec2(0.5, 0.0);
uniform float dur = 0.4;
uniform float semente = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = 1.0 - smoothstep(dur * 0.55, dur, t);
	raio(s, p, vec2(0.0), ponta, 0.0075, 0.11, f, semente);
	raio(s, p, vec2(0.0), ponta + vec2(0.01, 0.04), 0.0042, 0.18, f * 0.85, semente + 61.0);
	descarga(s, p, vec2(0.0), ponta, 0.0028, 0.22, f * 0.65, floor(t * 16.0) * 5.0 + semente + 40.0);
	plasma(s, p, ponta, 0.028, f, semente + 2.0);
	faiscas(s, p, ponta, t, 0.9, semente * 3.0);
	COLOR = s * borda_quadro(UV);
}
