shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// cópia de água do personagem, com luz por dentro. origem = pés; 'copia' é a imagem viva do personagem
uniform sampler2D copia : filter_linear, repeat_disable;
uniform float u_lado = 0.6;      // largura da imagem, em unidades
uniform float u_pe = 0.8;        // altura dos pés na imagem (0..1)
uniform float u_h = 0.0;         // negativa: ainda debaixo d'água
uniform float u_nasce = 1.0;
uniform float u_some = 0.0;
uniform float u_luz = 0.0;
vec4 corpo(vec2 g) {
	vec2 q = vec2(0.5 + g.x / u_lado, u_pe - (g.y - u_h) / u_lado);
	if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) return vec4(0.0);
	vec4 c = textureLod(copia, q, 0.0);
	return vec4(c.rgb / max(c.a, 0.01), c.a);
}
void fragment() {
	vec2 g = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (u_nasce > 0.0 && u_some < 1.0) {
		float y = g.y / 0.26, mole = 0.0035 + 0.022 * (1.0 - u_nasce) + 0.05 * u_some;
		vec2 q = g + vec2(noise(vec2(g.y * 34.0 - t * 5.0, 1.0)) - 0.5 + 0.6 * (noise(vec2(g.y * 80.0 + t * 7.0, 4.0)) - 0.5), noise(vec2(g.x * 30.0, g.y * 20.0 - t * 4.0)) - 0.5) * mole;
		q.y += u_some * u_some * 0.10 * max(0.0, y);
		vec4 a = corpo(q);
		float cima = corpo(q + vec2(0.007, 0.008)).a, baixo = corpo(q - vec2(0.007, 0.006)).a, larg = 0.0;
		for (int i = 0; i < 6; i++) { float an = float(i) * 1.047; larg += corpo(q + vec2(cos(an), sin(an)) * 0.017).a / 6.0; }
		float corte = smoothstep(-0.010, 0.004, g.y + 0.03 * sqrt(max(0.0, 1.0 - pow(g.x / 0.09, 2.0))));
		float ds = u_some > 0.001 ? 1.0 - smoothstep(1.35 - u_some * 1.75, 1.60 - u_some * 1.75, y + (fbm(g * 24.0 + t) - 0.5) * 0.5) : 1.0;
		float lum = dot(a.rgb, vec3(0.35, 0.45, 0.2)), n = fluxo(vec2(g.x * 24.0 + sin(g.y * 26.0 - t * 3.0) * 0.4, g.y * 12.0 + t * 1.9), vec2(t * 0.15, t * 0.5)), veio = pow(crista(vec2(g.x * 22.0, g.y * 13.0 + t * 1.6) + n), 4.0);
		soma(s, vec3(0.05, 0.42, 0.75) * smoothstep(0.0, 0.7, larg) * (1.0 - a.a) * 0.55 * corte * ds);
		if (a.a > 0.02) {
			float l1 = dot(corpo(q + vec2(0.0028, 0.0034)).rgb, vec3(0.35, 0.45, 0.2)), rel = clamp((lum - l1) * 5.0, -1.0, 1.0), k = lum * 1.35 + (n - 0.5) * 0.34 + 0.13 + 0.07 * u_luz;
			vec3 c = cor_agua(clamp(k, 0.03, 0.90)) * 0.92;
			c *= 1.0 + 0.55 * rel;
			c = mix(c, vec3(0.004, 0.05, 0.19), smoothstep(0.16, 0.04, lum) * 0.55);
			c += vec3(0.35, 0.85, 1.0) * veio * 0.34;
			c += vec3(0.20, 0.62, 0.85) * exp(-length((g - vec2(0.0, 0.135 + u_h)) * vec2(1.3, 0.85)) * 19.0) * (0.42 + 0.12 * sin(t * 3.0) + u_luz * 0.30);
			c = mix(c, vec3(0.93, 1.0, 1.0), clamp(a.a - cima, 0.0, 1.0) * 0.95);
			c = mix(c, vec3(0.0, 0.10, 0.34), clamp(a.a - baixo, 0.0, 1.0) * 0.45);
			c += vec3(0.35, 0.75, 0.9) * smoothstep(0.95, 0.55, larg) * 0.30;
			over(s, c, a.a * corte * ds * (0.80 + 0.18 * smoothstep(0.3, 0.7, k)));
		}
	}
	COLOR = s * borda_quadro(UV);
}
