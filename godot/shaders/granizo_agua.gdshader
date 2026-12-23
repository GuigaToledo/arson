shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// tromba d'água com a silhueta da tromba congelada; só existe acima da frente de gelo. origem = nó; o pé fica em 'pe'
uniform float lado = 0.84;
uniform float pe = 0.0;
uniform float gela = 0.5;
uniform float dur = 1.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u - vec2(0.0, -pe);
	float sobe = ease3(t / 0.45);
	float forca = sobe * (1.0 - smoothstep(gela + 0.3, dur, t));
	float corte = mix(-0.25, 0.62, ease3((t - gela) / 0.38)) * lado;
	float H = 0.46 * lado * sobe, y = q.y / max(H, 0.001);
	vec4 s = vec4(0.0);
	if (H > 0.02 && y > -0.12 && y < 1.25) {
		float yc = clamp(y, 0.0, 1.0);
		float r = lado * 0.27 * (0.30 + 0.92 * pow(1.0 - yc, 3.2) + 0.52 * pow(smoothstep(0.45, 1.0, yc), 1.35));
		float x = (q.x + sin(y * 5.0 - t * 5.0) * 0.022) / r;
		if (abs(x) < 1.4) {
			float acima = smoothstep(-0.03, 0.03, q.y - corte + (noise(vec2(x * 7.0, t * 3.0)) - 0.5) * 0.04);
			float veu = (1.0 - smoothstep(0.95, 1.08, abs(x))) * smoothstep(-0.08, 0.05, y) * (1.0 - smoothstep(0.85, 1.15, y));
			for (int i = 0; i < 2; i++) {   // 0 = metade de trás, 1 = da frente
				float an = i == 1 ? asin(clamp(x, -1.0, 1.0)) : 3.1416 - asin(clamp(x, -1.0, 1.0));
				float n = fluxo(vec2(an * 2.2 - t * 9.0 + y * 3.0, y * 7.0 - t * 3.5), vec2(t * 0.3, 0.0));
				float volta = 0.5 + 0.5 * sin(an * 2.0 + y * 17.0 - t * 19.0 + n * 4.0);
				float h = smoothstep(0.45, 0.92, volta) * 1.1 + (n - 0.5) * 1.3 - 0.5 + pow(abs(x), 4.0) * 0.5
					- smoothstep(0.95, 1.2, y + (n - 0.5) * 0.3) * 1.5 - smoothstep(1.0, 1.3, abs(x)) * 2.0 - (1.0 - forca);
				over(s, vec3(0.02, 0.3, 0.66), veu * forca * acima * (i == 1 ? 0.16 : 0.5));
				liquido(s, h * 0.7, 0.2 + 0.35 * volta, forca * acima * (i == 1 ? 0.7 : 0.95));
			}
		}
	}
	COLOR = s * borda_quadro(UV);
}
