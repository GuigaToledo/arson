shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// Dilúvio: a torrente que despenca do céu. origem = ponto onde ela bate (ordena com os personagens pela altura no chão)
uniform float dur = 3.0;
uniform float raio = 0.12;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float queda = clamp(t / 0.4, 0.0, 1.0);
	float base = mix(1.3, 0.0, queda * queda);
	float fim = smoothstep(dur - 0.7, dur, t);
	float larg = raio * (1.0 + 0.35 * (1.0 - smoothstep(0.4, 1.0, t)) * step(0.4, t)) * (1.0 - 0.8 * fim);
	float forca = 1.0 - fim;
	vec4 s = vec4(0.0);
	float x = (p.x - sin(p.y * 6.0 + t * 7.0) * 0.014) / (larg * (1.0 + 1.3 * exp(-max(p.y - base, 0.0) * 7.0)));
	if (abs(x) < 2.0 && p.y > base - 0.06) {
		float n = fluxo(vec2(x * 2.6, p.y * 6.0 + t * 9.0), vec2(0.0, t * 2.0));
		float fio = 1.0 - abs(2.0 * noise(vec2(x * 7.0 + n * 2.0, p.y * 3.0 + t * 13.0)) - 1.0);
		float h = 1.0 - abs(x) + (n - 0.5) * 1.3 + (fio - 0.6) * 0.45 - (1.0 - smoothstep(-0.05, 0.02, p.y - base)) * 2.0;
		soma(s, vec3(0.0, 0.35, 0.85) * exp(-abs(p.x) / larg * 1.1) * 0.4 * forca * smoothstep(2.0, 1.2, abs(x)) * smoothstep(base - 0.06, base + 0.1, p.y));
		liquido(s, h * 0.7, 0.2 + 0.55 * smoothstep(0.6, 1.0, fio) + 0.3 * (1.0 - abs(x)), forca * 0.95);
	}
	COLOR = s * 0.88 * borda_quadro(UV);
}
