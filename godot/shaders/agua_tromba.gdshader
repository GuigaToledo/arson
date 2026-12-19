shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// tromba d'água enrolada no alvo. origem = pés; frente = false a metade de trás, true a da frente
uniform bool frente = false;
uniform float alt = 0.5;
uniform float raio = 0.14;
uniform float dur = 3.4;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float cai = smoothstep(dur - 0.45, dur, t);
	float H = alt * ease3(t / 0.7) * (1.0 - cai * 0.75);
	float forca = ease3(t / 0.5) * (1.0 - cai);
	vec4 s = vec4(0.0);
	float y = q.y / max(H, 0.001);
	if (H > 0.02 && y > -0.12 && y < 1.25) {
		float r = raio * (0.75 + 0.55 * pow(clamp(y, 0.0, 1.0), 2.0) + 0.45 * exp(-max(y, 0.0) * 7.0));
		float x = (q.x + sin(y * 5.0 - t * 5.0) * 0.014) / r;
		if (abs(x) <= 1.4) {
			float z = sqrt(max(0.0, 1.0 - min(x * x, 1.0)));
			float an = frente ? asin(clamp(x, -1.0, 1.0)) : 3.1416 - asin(clamp(x, -1.0, 1.0));
			float n = fluxo(vec2(an * 2.2 - t * 6.0 + y * 3.0, y * 6.0 - t * 2.5), vec2(t * 0.3, 0.0));
			float volta = 0.5 + 0.5 * sin(an * 2.0 + y * 15.0 - t * 13.0 + n * 4.0);
			float h = smoothstep(0.45, 0.92, volta) * 1.1 + (n - 0.5) * 1.3 - 0.55 + pow(abs(x), 4.0) * 0.5
				- smoothstep(0.85, 1.2, y + (n - 0.5) * 0.3) * 1.5 - smoothstep(1.0, 1.3, abs(x)) * 2.0 - (1.0 - forca) - (1.0 - smoothstep(-0.1, 0.0, y)) * 2.0;
			float veu = (1.0 - smoothstep(0.95, 1.08, abs(x))) * smoothstep(-0.08, 0.05, y) * (1.0 - smoothstep(0.8, 1.1, y));
			over(s, vec3(0.02, 0.3, 0.66), veu * forca * (frente ? 0.16 : 0.45));
			liquido(s, h * 0.7, 0.2 + 0.35 * volta, forca * (frente ? 0.85 : 0.95) * (frente ? 0.6 + 0.4 * (1.0 - z * 0.5) : 1.0));
		}
	}
	COLOR = s * borda_quadro(UV);
}
