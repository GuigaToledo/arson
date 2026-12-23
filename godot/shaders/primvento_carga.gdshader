shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso carregando: fitas, folhas e raios em volta do dragão. lado 1 = metade de trás (com o ar puxado), -1 = da frente
uniform float lado = 1.0;
uniform float u_carga = 0.0;
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float S = mix(0.60, 1.24, pow(u_carga, 0.8));
	if (lado > 0.0 && u_carga > 0.0) for (int i = 0; i < 7; i++) {
		float fi = float(i), an = fi * 0.897 + 0.3;
		vec2 e = vec2(cos(an), sin(an) * 0.6);
		corrente(s, p, vec2(0.0, 0.18) + e * (0.78 - 0.1 * u_carga), vec2(0.0, 0.12) + e * 0.14, 0.075, 0.02, (0.25 + 0.35 * u_carga) * u_f, fi * 5.0);
	}
	folhasGira(s, p, vec2(0.0), 0.20 + 0.13 * u_carga, 0.42, -4.2, u_f, lado, lado > 0.0 ? 0.0 : 30.0);
	for (int i = 0; i < 4; i++) {
		float fi = float(i), h = ((lado > 0.0 ? 0.06 : 0.04) + fi * 0.10) * S;
		meiaFita(s, p, vec2(0.0, h), S * (0.23 + 0.02 * fi), S * (0.115 + 0.01 * fi), 0.05 * sin(fi * 2.0), -T * (6.5 - fi * 0.7) + fi * 1.7, 2.7, 0.0075 * S, u_f * 0.7, -lado);
	}
	if (lado < 0.0) for (int i = 0; i < 4; i++) {
		float fi = float(i), q = floor(T * 8.0 + fi * 0.4), an = 6.283 * hash(vec2(q, fi));
		float li = u_carga * u_f * step(1.05 - u_carga * 0.75, hash(vec2(q, fi + 4.0))) * (1.0 - smoothstep(0.4, 1.0, fract(T * 8.0 + fi * 0.4)));
		vec2 o = vec2(cos(an) * 0.20, sin(an) * 0.09 + 0.05) * S;
		descarga(s, p, o, o + vec2(cos(an + 1.4) * 0.16, 0.10 + 0.12 * hash(vec2(q, fi + 9.0))) * S, 0.0028, 0.10, li, q * 3.0 + fi * 11.0);
	}
	COLOR = s * borda_quadro(UV);
}
