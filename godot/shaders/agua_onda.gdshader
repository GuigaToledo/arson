shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// Onda: parede de água em pé que avança no chão (rastro = false) ou o alagado que ela deixa (rastro = true).
// origem = pés de quem conjura; rumo = direção no chão (y para cima, já em unidades de chão)
uniform vec2 rumo = vec2(1.0, 0.0);
uniform float comp = 0.9;      // alcance
uniform float abre = 0.5;      // meia largura no fim
uniform float anda = 0.55;     // tempo para chegar ao fim
uniform bool rastro = false;
uniform float dur = 3.0;
float frente_onda(float tm) {
	float a = clamp(tm / anda, 0.0, 1.0);
	return 0.14 + comp * (a * a * 0.35 + a * 0.65);
}
void parede(inout vec4 s, vec2 p, float F, float H, float W, float forca, float atras) {
	if (forca <= 0.0 || H < 0.01) return;
	vec2 d = rumo, n = vec2(-d.y, d.x);
	float a0 = dot(vec2(p.x, p.y * 2.0), d);
	float dy = max(abs(d.y), 0.28) * (d.y < 0.0 ? -1.0 : 1.0);   // de lado a parede ficaria sem altura
	float lean = 0.16 * sign(dy);
	float R = a0 - F - atras, k = lean / (H * H);
	float disc = 4.0 * dy * dy + 4.0 * k * R;
	float z = R * sign(dy) < 0.0 ? R / (2.0 * dy) : (sqrt(max(disc, 0.0)) * sign(dy) - 2.0 * dy) / (2.0 * k);
	if (z < -0.012 || z > H * 1.7) return;
	vec2 g = vec2(p.x, (p.y - z) * 2.0);
	float uu = dot(g, n);
	float x = uu / W;
	if (abs(x) > 1.15) return;
	float alto = H * (1.0 - pow(min(abs(x), 1.0), 2.4) * 0.8) * (0.8 + 0.4 * noise(vec2(uu * 7.0 - t * 0.9, t * 2.2)) + 0.2 * noise(vec2(uu * 17.0 + t, t * 3.0)));
	float v = z / max(alto, 0.001);
	float dentes = pow(1.0 - abs(2.0 * noise(vec2(uu * 24.0 + v * 3.0, t * 3.5)) - 1.0), 3.0);
	float h = 1.0 + dentes * 0.42 - v - smoothstep(0.72, 1.12, abs(x)) * 1.7;
	if (h < -0.04) return;
	float fl = fluxo(vec2(uu * 8.0, v * 2.0 - t * 4.0), vec2(t * 0.2, -t * 0.4));
	vec3 c = mix(vec3(0.0, 0.035, 0.19), vec3(0.01, 0.3, 0.7), smoothstep(0.05, 0.7, v + (fl - 0.5) * 0.5));
	c = mix(c, vec3(0.12, 0.78, 0.93), smoothstep(0.62, 0.9, v + (fl - 0.5) * 0.5));
	float risco = sin(uu * 62.0 + fl * 9.0 + v * v * 9.0 - t * 3.0);
	c = mix(c, vec3(0.4, 0.85, 1.0), smoothstep(0.78, 0.98, risco) * smoothstep(0.08, 0.4, v) * 0.75);
	c = mix(c, vec3(0.0, 0.03, 0.16), smoothstep(0.8, 1.0, -risco) * 0.55 * (1.0 - smoothstep(0.7, 0.95, v)));
	float linha = 1.0 - abs(2.0 * noise(vec2(uu * 14.0 + fl * 3.0, v * 5.0 - t * 9.0)) - 1.0);
	c = mix(c, ESPUMA, smoothstep(0.9, 0.99, linha) * smoothstep(0.2, 0.6, v) * 0.8);
	float labio = smoothstep(0.84, 0.9, v + (fbm(vec2(uu * 26.0, v * 7.0 - t * 7.0)) - 0.5) * 0.35);
	c = mix(c, ESPUMA, labio);
	c = mix(c, vec3(0.45, 0.82, 1.0), labio * smoothstep(0.5, 0.75, noise(vec2(uu * 40.0, v * 16.0 - t * 12.0))) * 0.7);
	c = mix(c, ESPUMA, (1.0 - smoothstep(0.02, 0.2, v)) * smoothstep(0.4, 0.7, fbm(vec2(uu * 20.0, t * 5.0))));
	float aa = smoothstep(0.0, 0.04, h) * smoothstep(-0.012, 0.012, z) * forca * (1.0 - smoothstep(0.8, 1.15, abs(x)));
	soma(s, vec3(0.0, 0.3, 0.7) * 0.32 * smoothstep(-0.3, 0.0, h) * (1.0 - smoothstep(0.8, 1.15, abs(x))) * forca);
	over(s, c, aa * (0.97 - 0.12 * smoothstep(0.55, 0.8, v) * (1.0 - labio)));
	over(s, ESPUMA, smoothstep(0.06, 0.0, abs(h - 0.03)) * 0.8 * forca * smoothstep(0.3, 0.6, v) * (1.0 - smoothstep(0.75, 1.0, abs(x))));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float F = frente_onda(t);
	if (rastro) {
		vec2 pm = vec2(p.x, p.y * 2.0);
		float x = dot(pm, rumo), y = dot(pm, vec2(-rumo.y, rumo.x));
		float larg = 0.1 + abre * smoothstep(0.0, comp, x) + (fbm(vec2(x * 7.0, 3.0)) - 0.5) * 0.14;
		float dentro = smoothstep(0.08, 0.18, x) * (1.0 - smoothstep(F - 0.05, F + 0.04, x)) * (1.0 - smoothstep(larg - 0.03, larg, abs(y)));
		float some = 1.0 - smoothstep(dur - 1.2, dur, t);
		if (dentro > 0.0) {
			over(s, agua(vec2(x * 9.0 - min(t, 1.5) * 4.0, y * 9.0), 0.62 - 0.3 * smoothstep(0.8, 2.0, t), t), dentro * some * 0.85);
			over(s, ESPUMA, smoothstep(0.035, 0.0, abs(abs(y) - larg + 0.02)) * dentro * some * 0.7);
		}
	} else {
		float H = 0.34 * ease3(t / 0.3) * (1.0 - smoothstep(anda, anda + 0.35, t));
		float W = 0.2 + (abre - 0.08) * clamp(t / anda, 0.0, 1.0);
		float forca = 1.0 - smoothstep(anda + 0.1, anda + 0.35, t);
		parede(s, p, F, H, W, forca, 0.0);
		parede(s, p, F, H * 0.36, W * 0.8, forca * 0.75, -0.13);
	}
	COLOR = s * borda_quadro(UV);
}
