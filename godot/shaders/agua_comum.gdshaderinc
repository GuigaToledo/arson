// Base das magias de Água (prompts/previa-agua-isometrico.html). Usa o ruído da base do Fogo; a paleta é a da água.
#include "res://shaders/fogo_comum.gdshaderinc"
const vec3 ESPUMA = vec3(0.93, 0.99, 1.0);

vec3 cor_agua(float h) {
	vec3 c = vec3(0.01, 0.07, 0.28);
	c = mix(c, vec3(0.01, 0.22, 0.62), smoothstep(0.04, 0.16, h));
	c = mix(c, vec3(0.02, 0.45, 0.86), smoothstep(0.24, 0.34, h));
	c = mix(c, vec3(0.10, 0.70, 0.97), smoothstep(0.46, 0.56, h));
	c = mix(c, vec3(0.55, 0.92, 1.0), smoothstep(0.66, 0.74, h));
	c = mix(c, vec3(0.95, 1.0, 1.0), smoothstep(0.86, 0.98, h));
	return c;
}
float crista(vec2 p) {
	float a = 0.0, w = 0.6;
	for (int i = 0; i < 4; i++) { float n = 1.0 - abs(2.0 * noise(p) - 1.0); a += w * n * n; p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p; w *= 0.5; }
	return a;
}
// superfície: fundo azul, redes de luz e espuma correndo
vec3 agua(vec2 g, float espuma, float tl) {
	vec2 w = vec2(fbm(g * 0.45 + vec2(0.0, tl * 0.3)), fbm(g * 0.45 + vec2(5.2, -tl * 0.25)));
	vec2 q = g + (w - 0.5) * 3.6;
	float veia = crista(q * 0.8 + vec2(tl * 0.2, 0.0));
	vec3 c = mix(vec3(0.01, 0.09, 0.32), vec3(0.02, 0.36, 0.72), smoothstep(0.3, 0.7, fbm(q * 0.5 - tl * 0.15)));
	c = mix(c, vec3(0.25, 0.82, 0.98), smoothstep(0.55, 0.95, veia) * 0.85);
	float f = smoothstep(0.55, 0.68, fbm(q * 1.4 - vec2(tl * 0.5, 0.0)) + (espuma - 0.35) * 0.35);
	f *= 0.55 + 0.45 * smoothstep(0.3, 0.6, crista(q * 2.2));
	return mix(c, ESPUMA, f);
}
// volume de água: h > 0 é dentro; a borda leva um fio branco (traço de anime)
void liquido(inout vec4 s, float h, float tom, float alfa) {
	float a = smoothstep(-0.015, 0.035, h) * alfa;
	soma(s, vec3(0.0, 0.3, 0.75) * 0.32 * smoothstep(-0.35, 0.0, h) * (1.0 - smoothstep(0.0, 0.12, h)) * alfa);
	over(s, cor_agua(clamp(h * 0.55 + tom, 0.0, 1.0)), a * 0.9);
	over(s, ESPUMA, smoothstep(0.075, 0.0, abs(h - 0.045)) * 0.8 * alfa);
}
// corrente de água torcida entre dois pontos
void fita(inout vec4 s, vec2 p, vec2 a, vec2 b, float larg, float amp, float fase, float forca, float tm) {
	if (forca <= 0.0) return;
	vec2 ab = b - a;
	float L = length(ab);
	if (L < 0.01) return;
	vec2 d = ab / L, w = p - a;
	float x = dot(w, d) / L, y = dot(w, vec2(-d.y, d.x));
	if (x < -0.02 || x > 1.02 || abs(y) > amp + larg * 5.0) return;
	float e = smoothstep(-0.02, 0.25, x) * (1.0 - smoothstep(0.9, 1.02, x));
	float onda = sin(x * 10.0 - tm * 10.0 + fase) * amp * sin(3.1416 * clamp(x, 0.0, 1.0));
	float n = fluxo(vec2(x * L * 15.0 - tm * 9.0, (y - onda) / larg * 1.4 + fase), vec2(tm, 0.0));
	float h = 1.0 - abs(y - onda) / (larg * (0.45 + 0.7 * e)) + (n - 0.5) * 1.5 - 0.05;
	soma(s, vec3(0.0, 0.35, 0.9) * exp(-abs(y - onda) / larg * 0.8) * 0.28 * forca * e);
	liquido(s, h * 0.8 - (1.0 - forca) - (1.0 - e) * 0.6, 0.2 + 0.5 * smoothstep(0.55, 0.8, n), 0.95);
}
