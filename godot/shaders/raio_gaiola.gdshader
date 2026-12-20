shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// Paralisia: gaiola de eletricidade em volta do alvo. origem = pés; frente = a metade que cobre o alvo
uniform float alt = 0.37;
uniform float dur = 2.6;
uniform bool frente = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float preso = clamp(t / 0.15, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.4, dur, t));
	vec2 meio = vec2(0.0, alt * 0.48);
	float R = alt * 0.62 * (1.0 + 0.036 * sin(t * 9.0));
	gaiola(s, p, meio, R, preso, frente ? 1.0 : -1.0);
	if (frente) {
		for (int i = 0; i < 8; i++) {
			float fi = float(i), an = fi * 0.785 + 0.6;
			vec2 pe = vec2(cos(an) * alt * 0.65, sin(an) * alt * 0.3);
			descarga(s, p, pe, meio + vec2(cos(an) * 0.08, sin(an) * 0.1), 0.0035, 0.07, preso * step(0.45, hash(vec2(fi, floor(t * 11.0)))), fi * 13.0 + floor(t * 16.0));
		}
		raio(s, p, vec2(0.04, 0.75), vec2(0.0, alt * 0.55), 0.009, 0.13, 1.0 - smoothstep(0.15, 0.45, t), 11.0);
		faiscas(s, p, meio, t, 1.2, 5.0);
	}
	COLOR = s * borda_quadro(UV);
}
