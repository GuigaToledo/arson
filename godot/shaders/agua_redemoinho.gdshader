shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// redemoinho em espiral. origem = centro; achata = 2 deitado no chão, 1 de frente
uniform float raio = 0.3;
uniform float giro = 5.0;
uniform float buraco = 0.3;
uniform float achata = 1.0;
uniform float dur = 2.0;
uniform float espera = 0.0;
uniform float alfa = 1.0;     // menor que 1: o que está atrás aparece através da água
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float tm = t - espera;
	float R = raio * (0.35 + 0.65 * ease3(tm / 0.35));
	float forca = smoothstep(0.0, 0.15, tm) * (1.0 - smoothstep((dur - espera) * 0.65, dur - espera, tm));
	vec4 s = vec4(0.0);
	vec2 q = p / max(R, 0.001);
	q.y *= achata;
	float d = length(q);
	if (d < 1.8 && forca > 0.0) {
		float a = atan(q.y, q.x) + d * 2.6 - t * giro;
		vec2 uu = vec2(cos(a), sin(a)) * 2.0 + vec2(d * 1.8 - t * 1.6, d * 0.8);
		float n = fluxo(uu, vec2(t * 0.35, -t * 0.5));
		float fio = 1.0 - abs(2.0 * noise(uu * 3.2 + n * 2.5) - 1.0);
		float h = (1.0 - d) * 0.9 + (n - 0.5) * 2.6 + (fio - 0.6) * 0.7 - smoothstep(buraco, buraco * 0.3, d) * 1.3 - (1.0 - forca) * 1.2 - smoothstep(1.2, 1.75, d);
		over(s, vec3(0.0, 0.06, 0.24), smoothstep(-0.4, 0.0, h) * 0.55 * forca);
		liquido(s, h * 0.8, 0.18 + fio * 0.22, forca * 0.92);
	}
	COLOR = s * alfa * borda_quadro(UV);
}
