shader_type canvas_item;
render_mode unshaded;
// O que cai do céu, numa passada só: chuva em camadas (perto e longe), cortinas de vento, neve e arco-íris.
// Preso ao mundo (não anda com a câmera) e não cai dentro da casa em que o jogador está.
#include "nevoa_comum.gdshaderinc"
uniform vec2 origem = vec2(0.0);     // canto da tela no mundo
uniform vec2 vista = vec2(1745.0, 982.0);
uniform vec2 andou = vec2(0.0);      // quanto a câmera andou (x já sem a inclinação da chuva)
uniform vec2 andou_neve = vec2(0.0); // idem, com o vento somado
uniform float chuva = 0.0;
uniform float neve = 0.0;
uniform float incl = 0.1;            // inclinação da chuva pelo vento
uniform float vento = 0.2;
uniform float claro = 1.0;           // 1 = dia, 0 = noite
uniform int camadas = 3;
uniform vec4 casa = vec4(0.0);       // retângulo da casa no chão (x, y, x2, y2)
uniform float dentro = 0.0;          // 0 a 1: jogador dentro de casa
uniform float arco = 0.0;

// O raio que cai neste ponto da tela bate no chão da casa ou na parede do fundo dela?
float coberto(vec2 w) {
	vec2 g = vec2(w.x / 64.0 + w.y / 32.0, w.y / 32.0 - w.x / 64.0) * 0.5;
	vec2 de = casa.xy - g, ate = casa.zw - g;
	float a = max(max(de.x, de.y), 0.0);
	float b = min(min(ate.x, ate.y), 2.6);
	return smoothstep(-0.06, 0.06, b - a);
}

float gotas(vec2 q, float k, float esc, float vel, float dens) {
	q /= esc;
	float cx = floor(q.x / 11.0);
	vec2 c = sorteio2(vec2(cx, k));
	float y = q.y / 170.0 - TIME * vel * (0.85 + 0.3 * c.x) + c.y * 37.0;
	vec2 r = sorteio2(vec2(cx + k * 57.0, floor(y)));
	if (r.x > dens) return 0.0;
	float comp = 0.16 + 0.2 * r.y;
	float ao = (fract(y) - 0.08) / comp;           // 0 = rabo, 1 = ponta de baixo
	float corpo = pow(clamp(ao, 0.0, 1.0), 1.6) * (1.0 - smoothstep(0.97, 1.03, ao));
	float dx = abs(fract(q.x / 11.0) - (0.2 + 0.6 * r.x / max(dens, 0.01))) * 11.0;
	return corpo * (1.0 - smoothstep(0.25, 0.95 + 0.3 * ao, dx));
}

float flocos(vec2 p, float k, float esc, float vel, float dens) {
	p /= esc;
	p.y -= TIME * vel;
	float faixa = floor(p.y / 58.0);
	p.x += sin(TIME * (0.5 + 0.13 * k) + faixa * 1.7) * 9.0;
	vec2 c = vec2(floor(p.x / 58.0), faixa);
	vec2 r = sorteio2(c + k * 91.0);
	vec2 s = sorteio2(c.yx + k * 37.0 + 11.0);
	if (s.x > dens) return 0.0;
	vec2 d = fract(p / 58.0) - (0.18 + 0.64 * r);
	float raio = mix(0.018, 0.05, s.y * s.y);
	float ang = atan(d.y, d.x);
	float l = length(d) * (1.0 + 0.05 * sin(ang * 6.0 + s.y * 20.0));
	return (1.0 - smoothstep(raio * 0.35, raio * 1.25, l)) * (0.6 + 0.4 * r.y);
}

void fragment() {
	vec2 u = UV * vista;
	float seco = dentro > 0.001 ? 1.0 - coberto(origem + u) * dentro : 1.0;
	vec3 cor = vec3(0.0);
	float a = 0.0;
	if (chuva > 0.01 && seco > 0.0) {
		vec2 q = andou + vec2(u.x - incl * u.y, u.y);
		// cortinas: a chuva engrossa e afina em ondas levadas pelo vento
		float onda = nv_simplex((andou + u) * vec2(0.0016, 0.0009) - vec2(TIME * (0.1 + 0.5 * vento), TIME * 0.25));
		float d = clamp(chuva * (0.62 + 0.34 * onda), 0.03, 0.95);
		float g = gotas(q, 1.0, 1.0, 5.2, d * 0.8) * 0.5;
		if (camadas > 1) g += gotas(q + 300.0, 2.0, 0.62, 5.6, d) * 0.32;
		if (camadas > 2) g += gotas(q + 900.0, 3.0, 1.75, 5.0, d * 0.42) * 0.42;
		if (camadas > 3) g += gotas(q + 1700.0, 4.0, 0.42, 6.0, d) * 0.2;
		vec3 agua = mix(vec3(0.42, 0.50, 0.66), vec3(0.80, 0.87, 0.97), claro);
		float bruma = chuva * chuva * (0.055 + 0.05 * onda) * (0.4 + 0.6 * claro);
		a = clamp(g * (0.65 + 0.35 * chuva), 0.0, 0.8);
		cor = agua;
		vec3 nev = mix(vec3(0.16, 0.20, 0.28), vec3(0.56, 0.63, 0.70), claro);
		float t = a + max(bruma, 0.0) * (1.0 - a);
		cor = mix(nev, cor, a / max(t, 0.0001));
		a = t;
	}
	if (neve > 0.01 && seco > 0.0) {
		vec2 p = andou_neve + u;
		float d = clamp(neve, 0.0, 1.0);
		float f = flocos(p, 1.0, 1.0, 62.0, d);
		if (camadas > 1) f = max(f, flocos(p * 1.02 + 210.0, 2.0, 0.6, 70.0, d) * 0.75);
		if (camadas > 2) f = max(f, flocos(p * 1.1 + 830.0, 3.0, 1.9, 58.0, d * 0.6) * 0.62);
		if (camadas > 3) f = max(f, flocos(p + 1430.0, 4.0, 0.38, 80.0, d) * 0.55);
		float veu = neve * 0.10 * (0.6 + 0.4 * nv_simplex(p * 0.0014 - vec2(TIME * 0.12, 0.0)));
		vec3 branco = mix(vec3(0.62, 0.70, 0.86), vec3(0.97, 0.98, 1.0), claro);
		float t = max(a, f + veu * (1.0 - f));
		cor = mix(mix(vec3(0.3, 0.36, 0.48), vec3(0.80, 0.85, 0.92), claro), branco, clamp(f / max(t, 0.0001), 0.0, 1.0));
		a = t;
	}
	a *= seco;
	if (arco > 0.005) {
		vec2 c = (UV - vec2(0.68, 1.05)) * vec2(vista.x / vista.y, 1.0);
		float h = (length(c) - 0.86) / 0.13;       // 0 = violeta, 1 = vermelho
		if (h > -0.3 && h < 1.3) {
			vec3 esp = clamp(1.0 - abs(h - vec3(0.86, 0.55, 0.2)) * vec3(2.6, 2.7, 3.2), 0.0, 1.0);
			esp.r += clamp(1.0 - abs(h - 0.04) * 7.0, 0.0, 1.0) * 0.45;
			float fa = arco * (1.0 - 0.8 * dentro) * 0.11 * smoothstep(-0.25, 0.25, h) * (1.0 - smoothstep(0.8, 1.2, h)) * smoothstep(1.0, 0.45, UV.y);
			cor = mix(esp, cor, a / max(a + fa, 0.0001));
			a = max(a, fa * (1.0 - a) + a);
		}
	}
	COLOR = vec4(cor, a);
}
