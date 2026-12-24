shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Lei da Matéria: uma coluna de templo (ou lança de pedra) que sobe, acende as runas e desaba. Origem no pé
uniform sampler2D folha_ : filter_linear;
uniform float u_tp = 0.0;        // 0 inteira, 1 quebrada, 2 baixa, 3 lança
uniform float u_k = 0.27;        // unidades por metro
uniform float u_quebra = 8.0;    // quando desaba
uniform float u_hit = 0.0;
uniform float u_i = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, G = vec2(8.0, 4.0);
	vec4 s = vec4(0.0);
	float lan = step(2.5, u_tp), g = clamp(t / (lan > 0.5 ? 0.20 : 0.42), 0.0, 1.0), sobe = 1.0 - (1.0 - pow(1.0 - g, 3.0)) * (1.0 + 0.10 * sin(g * 3.1416)), alt = 1.85 * u_k, L = 1.7 * u_k, q = t - u_quebra;
	vec2 c = vec2(0.5 + p.x / L, 0.85 - (p.y + sobe * alt) / (1.6 * L));
	float ex = p.x / (0.36 * u_k * (lan > 0.5 ? 1.25 : 1.0));
	if (!(g < 1.0 && p.y < -0.223 * u_k * sqrt(max(0.0, 1.0 - ex * ex)))) {
		if (q < 0.0) {
			vec4 a = celula(folha_, c, G, u_tp * 8.0), b = celula(folha_, c, G, u_tp * 8.0 + 1.0);
			float h = p.y / (1.66 * u_k), ac = clamp((t - 0.8) / 0.5, 0.0, 1.0), on = clamp(smoothstep(h - 0.05, h + 0.10, ac * 1.2) * (0.80 + 0.20 * sin(T * 4.0 + u_i)) * step(0.01, ac), 0.0, 1.0);
			float bs = clamp(a.a - celula(folha_, c + vec2(0.02, 0.012), G, u_tp * 8.0).a, 0.0, 1.0);
			vec4 r = mix(a, b, on);
			r.rgb += max(b.rgb - a.rgb, vec3(0.0)) * (u_hit * 1.6 + 0.35 * pow(0.5 + 0.5 * sin(h * 9.0 - T * 5.0), 4.0) * ac);
			r.rgb *= 0.92;
			por(s, r, 1.0);
			soma(s, JADE * bs * (0.18 * ac + 0.5 * u_hit));
		} else {
			float n = q / 0.95 * 6.0;
			vec4 a = celula(folha_, c, G, u_tp * 8.0 + 2.0 + min(5.0, floor(n)));
			a.rgb *= 1.0 + JADE * 1.3 * exp(-q * 6.0);
			por(s, a, 1.0 - smoothstep(5.8, 7.0, n));
		}
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
