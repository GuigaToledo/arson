shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Escudo de Vento: esfera riscada, aros largos, fitas e folhas. origem = peito; frente = false atrás do personagem
uniform bool frente = false;
uniform float calma = 1.0;      // escudo ligado: fica leve (Fogo.acalma)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float liga = ease3(t / 0.7), R = liga, gira_ = t * 6.0, lado = frente ? 1.0 : -1.0;
	vec2 pe = vec2(0.0, -0.13);
	vec4 s = vec4(0.0);
	float d = length(p * vec2(1.0, 0.92));
	if (!frente) {
		over(s, vec3(0.3, 0.44, 0.4), smoothstep(0.235, 0.2, d) * R * 0.12);
		float raia = pow(1.0 - abs(2.0 * noise(vec2(d * 150.0, atan(p.y, p.x) * 3.0 - t * 5.0)) - 1.0), 5.0);
		soma(s, vec3(0.75, 0.88, 0.83) * raia * smoothstep(0.235, 0.2, d) * smoothstep(0.08, 0.2, d) * R * 0.22);
		over(s, AR, smoothstep(0.0045, 0.001, abs(d - 0.232)) * R * 0.45);
	}
	fita(s, p, vec2(0.0), 0.265 * R, 0.07 * R, 0.55, gira_ * 0.9, 5.6, 0.03, liga, lado);
	fita(s, p, vec2(0.0), 0.26 * R, 0.062 * R, -0.5, -gira_ * 0.8 + 2.0, 5.6, 0.028, liga, lado);
	fita(s, p, pe + vec2(0.0, 0.03), 0.2 * R, 0.07 * R, 0.0, gira_, 4.6, 0.022, liga, lado);
	fita(s, p, pe + vec2(0.0, 0.27), 0.13 * R, 0.042 * R, 0.05, gira_ * 1.3 + 1.0, 4.4, 0.014, liga, lado);
	for (int i = 0; i < 10; i++) {
		float fi = float(i), an = fi * 0.628 + gira_ * 0.55, h = 0.02 + 0.028 * fi;
		if ((sin(an) <= 0.0) == frente)
			folha(s, p, pe + vec2(cos(an) * 0.2 * R, sin(an) * 0.07 * R + h), an * 2.0, 0.019, liga, fi * 3.0);
	}
	COLOR = s * borda_quadro(UV) * calma;
}
