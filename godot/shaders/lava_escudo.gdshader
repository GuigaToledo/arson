shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// Escudo de Lava. frente = false: asas de fogo atrás do personagem; true: casca de calor e fitas. origem = peito
uniform bool frente = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float abre = ease3(t / 0.5);
	vec4 s = vec4(0.0);
	if (!frente) {
		vec2 q = vec2(abs(p.x), p.y);
		float y = (q.y + 0.12) / (0.5 * abre + 0.001);
		if (y > -0.2 && y < 1.35 && q.x < 0.6) {
			float curva = 0.1 + 0.2 * sin(clamp(y, 0.0, 1.0) * 2.5) * abre;
			float dx = q.x - curva;
			float n = fluxo(vec2(q.x * 13.0 - q.y * 9.0, q.y * 11.0 + q.x * 6.0 - t * 4.0), vec2(t * 0.3, -t));
			float pluma = pow(0.5 + 0.5 * sin((q.y * 1.25 - q.x * 0.9) * 58.0 + n * 6.0 - t * 6.0), 3.0);
			float larg = 0.028 + 0.13 * smoothstep(0.1, 0.9, y) * (dx > 0.0 ? 1.0 : 0.35);
			float h = 1.0 - abs(dx) / larg + (n - 0.5) * 2.0 + (pluma - 0.55) * 0.9 * step(0.0, dx)
				- smoothstep(0.85, 1.25, y) * 1.4 - (1.0 - smoothstep(-0.2, 0.0, y)) - (1.0 - abre);
			over(s, vec3(0.26, 0.0, 0.025), smoothstep(-0.5, 0.0, h) * 0.65 * abre);
			fogo(s, h * 0.8);
		}
	} else {
		vec2 q = p / vec2(0.22, 0.25);
		float d = length(q);
		soma(s, vec3(1.0, 0.36, 0.0) * abre * (smoothstep(0.55, 1.0, d) * (1.0 - smoothstep(1.0, 1.14, d))) * (0.2 + 0.55 * smoothstep(0.5, 0.8, fluxo(q * 3.0 + vec2(0.0, -t * 1.4), vec2(t * 0.4)))));
		vec2 pe = p + vec2(0.0, 0.14);   // medidas da prévia a partir dos pés
		fita(s, pe, vec2(-0.2, 0.0), vec2(0.19, 0.2), 0.019, 0.07, 0.0, abre, t);
		fita(s, pe, vec2(0.2, 0.02), vec2(-0.17, 0.29), 0.015, 0.07, 2.4, abre * 0.95, t);
	}
	COLOR = s * borda_quadro(UV);
}
