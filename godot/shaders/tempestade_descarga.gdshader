shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// raio que percorre o túnel da lança e estoura no alvo. origem = boca; destino = alvo
uniform vec2 destino = vec2(0.6, 0.1);
uniform float chega = 0.08;
uniform float dur = 0.7;
uniform float semente = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 f = destino * clamp(t / chega, 0.02, 1.0);
	float forca = 1.0 - smoothstep(dur * 0.5, dur * 0.85, t), pisca = floor(t * 16.0), b = t - chega;
	descarga(s, p, vec2(0.0), f, 0.009, 0.05, forca, pisca * 3.0 + semente);
	raio(s, p, vec2(0.0), f, 0.0055, 0.11, forca, semente + 7.0);
	descarga(s, p, vec2(0.0), f, 0.0030, 0.17, forca * 0.75, pisca * 9.0 + 31.0);
	descarga(s, p, vec2(0.0), f, 0.0026, 0.12, forca * 0.7, pisca * 13.0 + 77.0);
	if (b > 0.0) {
		float d = length(p - destino);
		estrelaRaios(s, p, destino, 0.03, 0.22, 11.0, 0.003, forca * (1.0 - smoothstep(0.2, 0.42, b)), pisca);
		plasma(s, p, destino, 0.034, forca, 5.0);
		faiscas(s, p, destino, b, 1.1, semente * 3.0);
		soma(s, vec3(0.62, 0.6, 1.0) * exp(-d * 7.0) * smoothstep(0.42, 0.12, d) * (1.0 - clamp(b / 0.22, 0.0, 1.0)));
	}
	COLOR = s * borda_quadro(UV);
}
