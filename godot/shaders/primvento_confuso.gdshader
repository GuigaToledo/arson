shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Caos nos pés e na boca do monstro: redemoinho que o leva para o lado errado (u_gira) e raios que o calam (u_cala)
uniform float lado = 1.0;      // 1 = metade de trás, -1 = da frente
uniform float u_gira = 0.0;
uniform float u_cala = 0.0;
uniform float e_ = 1.0;
uniform float u_boca = 0.24;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	p /= e_;
	if (u_gira > 0.01) {
		for (int i = 0; i < 3; i++) { float fi = float(i); meiaFita(s, p, vec2(0.0, 0.012 + 0.035 * fi), 0.105 + 0.018 * fi, 0.050 + 0.009 * fi, 0.0, T * (9.0 - fi) + fi * 2.0, 4.4, 0.011, u_gira, -lado); }
		folhasGira(s, p, vec2(0.0), 0.10, 0.14, 7.0, u_gira, lado, lado > 0.0 ? 60.0 : 80.0);
		if (lado < 0.0) for (int i = 0; i < 2; i++) { float fi = float(i); arco(s, p, vec2(0.0, 0.03 + 0.04 * fi), 0.11, 0.05, 0.0, T * 11.0 + fi * 3.0, 1.6, 0.0030, u_gira * 0.9, 0.0); }
	}
	if (lado < 0.0 && u_cala > 0.01) {
		vec2 b = p - vec2(0.0, u_boca);
		for (int i = 0; i < 4; i++) { float j = float(i), y = (j - 1.5) * 0.011; raioC(s, b, vec2(-0.040, y), vec2(0.040, -y), 0.0022, 0.07, u_cala * step(0.22, hash(vec2(floor(T * 13.0), j))), j * 13.0, matiz(j < 1.5 ? 3.0 : 1.0)); }
		clarao(s, b, matiz(3.0), 34.0, u_cala * 0.5);
	}
	COLOR = s * borda_quadro(UV);
}
