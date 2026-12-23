shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// asas do trovão: folha já recortada pelo corpo, pulsos correndo pelas penas, halo e descargas
uniform sampler2D folha_ : filter_linear;
uniform vec2 u_grade = vec2(8.0);
uniform float u_n = 0.0;
uniform float u_n2 = 0.0;
uniform float u_k = 0.0;
uniform vec4 u_area;            // canto e tamanho do quadro em unidades (y para cima)
uniform vec2 u_costas = vec2(0.0, 0.21);
uniform float u_f = 1.0;
uniform float u_pulso = 0.0;
vec4 asa(vec2 p, float n) { return celula(folha_, vec2(p.x - u_area.x, u_area.y - p.y) / u_area.zw, u_grade, n); }
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec4 f = mix(asa(p, u_n), asa(p, u_n2), u_k);
	float r = length((p - u_costas) * vec2(1.0, 1.2)), h = 0.0;
	for (int i = 0; i < 6; i++) { float an = float(i) * 1.0472 + 0.4; h += asa(p + vec2(cos(an), sin(an)) * 0.020, u_n).a; }
	soma(s, vec3(0.20, 0.24, 0.95) * (h / 6.0) * (1.0 - f.a) * (0.34 + 0.5 * u_pulso));
	f.rgb *= 0.86 + 0.42 * pow(0.5 + 0.5 * sin(r * 46.0 - T * 13.0), 9.0) + 0.55 * u_pulso;
	por(s, min(f, vec4(1.5)), 1.0);
	vec4 z = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		float fi = float(i), l = mod(fi, 2.0) * 2.0 - 1.0, q = floor(T * 9.0 + fi * 0.37), e = hash(vec2(q, fi));
		descarga(z, p, u_costas + vec2(l * 0.03, 0.02), u_costas + vec2(l * (0.16 + 0.18 * e), 0.12 - 0.16 * e), 0.0026, 0.10, step(0.42 - 0.4 * u_pulso, hash(vec2(q, fi + 4.0))) * (1.0 - smoothstep(0.4, 1.0, fract(T * 9.0 + fi * 0.37))), q * 5.0 + fi * 13.0);
	}
	por(s, z, clamp(f.a * 1.1 + h * 0.03, 0.0, 1.0));
	COLOR = s * u_f;
}
