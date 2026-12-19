// Base das magias de Lava (prompts/previa-lava-isometrico.html), por cima da base do Fogo.
#include "res://shaders/fogo_comum.gdshaderinc"

float crista(vec2 p) {
	float a = 0.0, w = 0.6;
	for (int i = 0; i < 4; i++) { float n = 1.0 - abs(2.0 * noise(p) - 1.0); a += w * n * n; p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p; w *= 0.5; }
	return a;
}
// lava líquida: veias de ouro correndo entre ilhas de crosta. tl = relógio da correnteza
vec3 magma(vec2 g, float quente, float tl) {
	vec2 w = vec2(fbm(g * 0.45 + vec2(0.0, tl * 0.25)), fbm(g * 0.45 + vec2(5.2, -tl * 0.2)));
	vec2 q = g + (w - 0.5) * 4.4;
	float veia = crista(q * 0.8 + vec2(tl * 0.14, 0.0));
	float zona = fbm(q * 0.4 + vec2(-tl * 0.12, tl * 0.08));
	float calor = smoothstep(0.42, 1.02, veia) * 0.78 + smoothstep(0.40, 0.72, zona) * 0.48 + quente * 0.3 - 0.1;
	float cr = smoothstep(0.50, 0.58, fbm(q * 0.85 + 11.0) + (0.55 - veia) * 0.16 - quente * 0.1);
	vec3 c = cor(clamp(calor, 0.0, 1.04));
	vec3 pedra = mix(vec3(0.055, 0.008, 0.012), vec3(0.24, 0.05, 0.025), noise(q * 4.5)) * (0.8 + 0.5 * noise(q * 11.0));
	c = mix(c, pedra, cr * 0.96);
	c += vec3(1.0, 0.46, 0.03) * pow(cr * (1.0 - cr) * 4.0, 2.0) * 0.85;
	return c;
}
// fita de fogo torcida entre dois pontos
void fita(inout vec4 s, vec2 p, vec2 a, vec2 b, float larg, float amp, float fase, float forca, float tm) {
	if (forca <= 0.0) return;
	vec2 ab = b - a;
	float L = length(ab);
	if (L < 0.01) return;
	vec2 d = ab / L, w = p - a;
	float x = dot(w, d) / L, y = dot(w, vec2(-d.y, d.x));
	if (x < 0.0 || x > 1.0 || abs(y) > amp + larg * 5.0) return;
	float e = sin(3.1416 * x);
	float onda = sin(x * 11.0 - tm * 9.0 + fase) * amp * e;
	float n = fluxo(vec2(x * L * 13.0 - tm * 6.0, y * 24.0 + fase), vec2(tm, 0.0));
	float h = 1.0 - abs(y - onda) / (larg * (0.35 + e)) + (n - 0.5) * 1.9;
	soma(s, vec3(1.0, 0.3, 0.0) * exp(-abs(y - onda) / larg * 0.8) * 0.3 * forca * e);
	fogo(s, h * 0.9 * forca - (1.0 - forca));
}
