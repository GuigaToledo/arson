shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// tromba d'água congelada (render 3D): congela do pé à boca, trinca, explode e deixa o toco. origem = nó; o pé fica em 'pe'
const vec3 NEVE = vec3(0.94, 0.99, 1.0);
uniform sampler2D atlas : filter_linear, repeat_disable;   // esquerda = cor, direita = sulcos com água
uniform float lado = 0.84;
uniform float pe = 0.0;
uniform float gela = 0.5;    // quando começa a congelar
uniform float bum = 1.3;     // quando explode
uniform float dur = 3.6;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u - vec2(0.0, -pe);
	float gelo = ease3((t - gela) / 0.38);
	float foi = step(bum, t);
	float carga = smoothstep(gela + 0.3, bum, t);
	carga *= carga * (1.0 - foi);
	float vive = 1.0 - smoothstep(dur - 0.7, dur, t);
	float sobe = mix(gelo, 0.36, foi);
	vec4 s = vec4(0.0);
	if (gelo > 0.0 && vive > 0.0) {
		over(s, vec3(0.0, 0.02, 0.06), 0.5 * gelo * vive * smoothstep(1.25, 0.7, length(q / vec2(0.40, 0.20) / lado)));
		vec2 g = (q - vec2(0.0, 0.2057 * lado)) / lado;
		if (abs(g.x) < 0.497 && abs(g.y) < 0.497) {
			vec2 uv = vec2(g.x + 0.5, 0.5 - g.y);
			vec4 c = textureLod(atlas, vec2(uv.x * 0.5, uv.y), 0.0);
			float frente = mix(-0.25, 0.62, sobe) * lado + (noise(vec2(q.x * 34.0, 2.0)) - 0.5) * 0.07 + (noise(vec2(q.x * 90.0, 5.0)) - 0.5) * 0.03;
			float a = c.a * smoothstep(frente + 0.005, frente - 0.005, q.y) * vive;
			if (a > 0.01) {
				float m = smoothstep(0.2, 0.8, textureLod(atlas, vec2(uv.x * 0.5 + 0.5, uv.y), 0.0).r);
				float acesa = gelo * (0.5 + 0.5 * carga) * (1.0 - 0.7 * foi);
				vec3 cr = c.rgb;
				float corre = crista(vec2(q.x * 16.0 - q.y * 9.0 - t * 1.3, q.y * 26.0 - q.x * 7.0 - t * 2.2));
				vec3 agu = mix(vec3(0.01, 0.22, 0.62), vec3(0.25, 0.85, 1.0), smoothstep(0.35, 0.8, corre));
				agu = mix(agu, NEVE, smoothstep(0.72, 1.0, corre) * 0.8);
				cr = mix(cr, agu, m * acesa * 0.6);
				if (carga > 0.0) {
					float r1 = abs(fbm(q * 9.0 + 3.0) - 0.5), r2 = abs(fbm(q * 21.0 + 8.0) - 0.5);
					cr += vec3(0.55, 0.9, 1.0) * (smoothstep(0.034 * carga, 0.0, r1) * 1.5 + smoothstep(0.026 * carga, 0.0, r2) * 0.8 * carga) + vec3(0.1, 0.35, 0.7) * carga * carga * 0.7;
				}
				cr += vec3(0.55, 0.85, 1.0) * smoothstep(0.05, 0.0, frente - q.y) * (1.0 - step(0.999, sobe));
				over(s, cr, a);
				soma(s, vec3(0.05, 0.35, 0.8) * m * acesa * 0.12 * a);
			}
		}
		vec2 mm = (q - vec2(0.0, 0.17)) * vec2(1.3, 1.0);
		soma(s, vec3(0.4, 0.8, 1.0) * exp(-length(mm) * 8.0) * carga * 0.45);
	}
	COLOR = s * borda_quadro(UV);
}
