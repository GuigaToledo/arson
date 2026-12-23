shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Escudo Primordial: as placas da armadura voando (encaixando ou estourando). Origem nos pés; quadro de 3,4 m
uniform sampler2D folha_ : filter_linear;
uniform vec2 u_grade = vec2(14.0, 8.0);
uniform float u_n = 0.0;
uniform float u_f = 1.0;
uniform float u_linha = -1.0;    // altura em que as placas estão nascendo
uniform float u_lf = 0.0;
uniform float u_brilho = 0.0;    // quebra: brilho das duas cores
uniform vec3 cor_a = vec3(0.25, 1.0, 0.40);
uniform vec3 cor_b = vec3(1.0, 0.42, 0.08);
const float LADO = 0.58922;      // 3,4 m
vec4 placa(vec2 p) { return celula(folha_, vec2(0.5, 0.76) + vec2(p.x, -p.y) / LADO, u_grade, u_n); }
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0), a = placa(p);
	vec3 kl = mix(cor_a, cor_b, smoothstep(-0.03, 0.03, p.x + 0.05 * sin(p.y * 30.0)));
	a.rgb *= 1.28;
	if (u_grade.x > 8.0) a.rgb += a.a * JADE * 0.05;
	a.rgb += kl * a.a * u_brilho;
	por(s, a, u_f);
	if (u_brilho > 0.0) {
		float h = 0.0;
		for (int i = 0; i < 6; i++) { float an = float(i) * 1.0472; h += placa(p + vec2(cos(an), sin(an)) * 0.012).a; }
		soma(s, kl * h / 6.0 * (1.0 - a.a) * 0.85 * min(1.0, u_brilho * 1.4) * u_f);
	}
	soma(s, JADE * exp(-abs(p.y - u_linha) * 130.0) * smoothstep(0.12, 0.03, abs(p.x)) * u_lf * 1.1);
	COLOR = s;
}
