shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// coroa de água abrindo (explosão do escudo). origem = chão; frente = 0 fundo, 1 frente
uniform float raio = 0.9;
uniform float alt = 0.4;
uniform float frente = 0.0;
uniform float dur = 1.1;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float k = clamp(t / dur, 0.0, 1.0);
	float R = 0.2 + (raio - 0.2) * ease3(t / (dur * 0.75));
	float H = alt * sin(3.1416 * k) * (frente > 0.5 ? 0.55 : 1.0);
	float sm = frente * 5.0 + 3.0;
	float x = q.x / R;
	vec4 s = vec4(0.0);
	if (abs(x) <= 1.25 && H > 0.01) {
		float arco = sqrt(max(0.0, 1.0 - min(x * x, 1.0))) * R * 0.45;
		float base = frente > 0.5 ? -arco : arco;
		float an = x * 7.0 + sm;
		float dedo = pow(noise(vec2(an * 1.3, t * 1.5 + sm)), 2.2) * 1.7 + 0.22 + 0.18 * noise(vec2(an * 3.7, t * 3.0));
		float alto = H * dedo * (1.0 - 0.35 * abs(x));
		float y = q.y - base - (abs(x) * x) * 0.02;
		if (y >= -0.02 && y <= alto * 1.15) {
			float n = fluxo(vec2(x * 9.0, y / R * 3.0 - t * 5.0), vec2(0.0, -t));
			float h = 1.0 - y / max(alto, 0.001) + (n - 0.5) * 0.9 - smoothstep(0.95, 1.2, abs(x)) * 3.0;
			h *= smoothstep(-0.02, 0.005, y);
			liquido(s, h * 0.55 - 0.02, 0.22 + 0.5 * (y / max(alto, 0.001)) + (n - 0.5) * 0.3, (frente > 0.5 ? 0.8 : 0.92) * (1.0 - smoothstep(0.97, 1.06, abs(x))));
		}
	}
	COLOR = s * borda_quadro(UV);
}
