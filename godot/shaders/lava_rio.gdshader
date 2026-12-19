shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// Rio de Lava: corre, freia e endurece em basalto rachado (nunca volta). origem = pés de quem conjura
uniform vec2 fim = vec2(0.8, 0.3);   // ponta do rio (unidades, y para cima)
uniform float dur = 6.4;
// lajes: x = distância até a rachadura, y = lado da laje, z = tom
vec3 lajes(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = 8.0, b = 8.0, id = 0.0, cima = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)), r = g + vec2(hash(i + g), hash(i + g + 17.0)) * 0.85 - f;
		float d = length(r);
		if (d < a) { b = a; a = d; id = hash(i + g + 5.0); cima = r.y; } else if (d < b) b = d;
	}
	return vec3(b - a, cima, id);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float corre = clamp(t / 1.0, 0.0, 1.0), seca = smoothstep(2.4, 4.6, t);
	float freia = clamp(t - 2.4, 0.0, 2.0), tp = min(t, 2.4) + freia - freia * freia / 4.0;
	vec2 pm = vec2(p.x, p.y * 2.0), eixo = vec2(fim.x, fim.y * 2.0);
	float comp = length(eixo);
	vec2 d = eixo / max(comp, 0.001);
	float x = dot(pm, d), y = dot(pm, vec2(-d.y, d.x)) + sin(x * 8.0 - tp * 1.4) * 0.045 + (fbm(vec2(x * 5.0, 3.0)) - 0.5) * 0.08;
	float frente = comp * ease3(corre);
	float larg = (0.06 + 0.16 * smoothstep(0.0, comp, x)) * (1.0 + (fbm(vec2(x * 8.0 - tp * 2.8, y * 4.0)) - 0.5) * 0.7);
	float dentro = smoothstep(0.04, 0.12, x) * (1.0 - smoothstep(frente - 0.03, frente + 0.07, x + (fbm(vec2(y * 17.0, tp * 3.0)) - 0.5) * 0.13));
	float a = abs(y) / larg;
	float some = 1.0 - seca;
	vec4 s = vec4(0.0);
	if (x > 0.0 && a < 2.4 && dentro > 0.0) {
		over(s, vec3(0.03, 0.006, 0.006), 0.65 * (1.0 - smoothstep(1.0, 2.0, a)) * dentro);
		float rach = 1.0 - smoothstep(0.0, 0.04, abs(fbm(pm * 7.0 + 3.0) - 0.5));
		soma(s, vec3(1.0, 0.34, 0.0) * rach * (1.0 - smoothstep(1.0, 2.3, a)) * dentro * some * 0.9);
		soma(s, vec3(1.0, 0.28, 0.0) * exp(-max(a - 1.0, 0.0) * 1.9) * 0.4 * dentro * some);
		vec3 rio = magma(vec2(x * 9.0 - tp * 4.2, y * 13.0), 0.5 * some + 0.05, tp);
		rio += vec3(1.0, 0.66, 0.08) * (1.0 - smoothstep(0.0, 0.6, a)) * smoothstep(0.42, 0.72, fbm(vec2(x * 7.0 - tp * 5.0, y * 16.0))) * 0.65 * some;
		// endurece das margens para o meio
		vec2 gp = vec2(x * 9.0 - tp * 4.2, y * 13.0);
		float duro = smoothstep(0.0, 0.35, seca * 1.75 - (1.0 - a) * 0.55 - (fbm(gp * 0.6) - 0.5) * 0.7);
		vec2 gw = pm * 13.0 + (vec2(noise(pm * 24.0), noise(pm * 24.0 + 7.0)) - 0.5) * 0.7;
		vec3 pl = lajes(gw * 0.8);
		float fresta = 1.0 - smoothstep(0.025, 0.1, pl.x);
		vec3 basalto = vec3(0.115, 0.092, 0.1) * (0.7 + 0.55 * pl.z) * (0.75 + 0.5 * fbm(gw * 3.0));
		basalto += vec3(0.2, 0.14, 0.12) * (1.0 - smoothstep(0.09, 0.22, pl.x)) * (1.0 - fresta) * step(pl.y, 0.0);
		basalto = mix(basalto, vec3(0.012, 0.005, 0.008), fresta);
		basalto += vec3(1.0, 0.27, 0.01) * fresta * (1.0 - smoothstep(0.55, 1.0, seca) * 0.9);
		rio = mix(rio, basalto, duro);
		over(s, rio, smoothstep(1.03, 0.94, a) * dentro);
		soma(s, vec3(1.0, 0.76, 0.2) * smoothstep(0.13, 0.0, abs(a - 0.97)) * dentro * some);
	}
	COLOR = s * (1.0 - smoothstep(dur - 0.8, dur, t)) * borda_quadro(UV);
}
