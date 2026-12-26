shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// Escudo Elétrico: gaiola, descargas do chão e para fora. origem = peito; frente = false atrás do personagem
uniform bool frente = false;
uniform float calma = 1.0;      // escudo ligado: fica leve (Fogo.acalma)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float liga = ease3(t / 0.6), R = 0.23 * liga;
	vec2 pe0 = vec2(0.0, -0.14);
	gaiola(s, p, vec2(0.0), R, liga, frente ? 1.0 : -1.0);
	if (frente) {
		for (int i = 0; i < 8; i++) {
			float fi = float(i), an = fi * 0.785 + 0.4;
			vec2 pe = pe0 + vec2(cos(an) * 0.29, sin(an) * 0.13);
			descarga(s, p, pe, vec2(cos(an) * R * 0.85, sin(an) * R * 0.75), 0.0036, 0.075, liga * step(0.35, hash(vec2(fi, floor(t * 11.0)))), fi * 13.0 + floor(t * 16.0));
		}
		for (int i = 0; i < 4; i++) {
			float fi = float(i), an = fi * 1.571 + floor(t * 7.0) * 1.9;
			raio(s, p, vec2(cos(an), sin(an)) * R * 0.9, pe0 + vec2(cos(an) * 0.48, sin(an) * 0.2), 0.0038, 0.07, liga * step(0.25, hash(vec2(fi, floor(t * 7.0)))), fi * 31.0 + floor(t * 7.0));
		}
		estrelaRaios(s, p, vec2(0.0), R * 0.92, R * 1.9, 9.0, 0.0036, liga, floor(t * 9.0) * 3.0);
		estrelaRaios(s, p, vec2(0.0), 0.03, R, 6.0, 0.003, liga * 0.85, floor(t * 11.0) * 5.0 + 2.0);
	}
	COLOR = s * borda_quadro(UV) * calma;
}
