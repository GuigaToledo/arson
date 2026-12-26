shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// Escudo d'Água: anéis de correnteza e cortina de água. origem = peito; frente = false atrás do personagem
uniform bool frente = false;
// anel inclinado: só a metade de trás ou a da frente
void aro(inout vec4 s, vec2 p, vec2 c, float R, float inc, float larg, float giro, float forca) {
	vec2 q = gira(inc) * (p - c);
	q.y /= 0.36;
	float d = length(q), a = atan(q.y, q.x);
	if ((q.y > 0.0) == frente) return;
	if (abs(d - R) > larg * 6.0) return;
	float n = fluxo(vec2(cos(a - t * giro), sin(a - t * giro)) * 3.0 + d * 9.0, vec2(t * 0.5, 0.0));
	float cabeca = 0.55 + 0.45 * sin(a * 2.0 - t * giro * 2.0);
	float h = 1.0 - abs(d - R) / (larg * (0.6 + 1.5 * cabeca)) + (n - 0.5) * 1.7 - (1.0 - forca);
	liquido(s, h * 0.75, 0.2 + 0.45 * cabeca, 0.95);
}
uniform float calma = 1.0;      // escudo ligado: fica leve (Fogo.acalma)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float liga = ease3(t / 0.6);
	float R = 0.21;
	vec4 s = vec4(0.0);
	if (frente) {
		vec2 q = p / vec2(0.21, 0.25);
		float n = fluxo(vec2(q.x * 3.0 + sin(q.y * 4.0 - t * 4.0) * 0.35, q.y * 1.6 - t * 2.5), vec2(0.0, -t * 0.5));
		float lado = smoothstep(0.45, 0.95, abs(q.x)) * (1.0 - smoothstep(0.9, 1.15, abs(q.x))) * (1.0 - smoothstep(0.3, 1.3, q.y)) * smoothstep(-1.1, -0.8, q.y);
		liquido(s, (n - 0.5) * 1.8 + lado - 1.0, 0.3, liga * 0.75);
		soma(s, vec3(0.0, 0.3, 0.7) * lado * 0.25 * liga);
	}
	aro(s, p, vec2(0.0, -0.09), R * 1.12, 0.0, 0.022, 5.0, liga);
	aro(s, p, vec2(0.0), R, 0.55, 0.018, -6.5, liga);
	aro(s, p, vec2(0.0, 0.04), R * 0.95, -0.6, 0.018, 7.0, liga);
	COLOR = s * borda_quadro(UV) * calma;
}
