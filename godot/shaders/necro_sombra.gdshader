// Corpo de sombra: qualquer folha de monstro vira morto-vivo (rachaduras violeta e fumaça saindo da silhueta).
// modo 0 = corpo normal sendo puxado para a cova; modo 1 = sombra. Usado por world/cova_fx.gd e game/morto_vivo.gd.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;                          // meia resolução no celular
uniform float modo = 1.0;
uniform float clarao = 0.0;
uniform float luz = 0.0;
uniform float funda = 0.0;                         // escurece ao afundar
uniform float sem = 1.0;
uniform vec4 cova = vec4(0.0);                     // centro no mundo, raio em pixels (0 = sem recorte), semente
uniform vec2 rosto = vec2(-99.0);                  // meio do rosto: as rachaduras não passam por cima
const vec2 FOLGA = vec2(26.0, 44.0);
varying vec2 vf;
varying vec2 vm;
varying vec4 md;      // tinta do personagem (ferido, sumindo)
void vertex() {
	md = COLOR;
	vec2 c = (UV - reg.xy) / reg.zw, s = sign(c - 0.5);
	VERTEX += s * FOLGA * kres;
	vf = c * quadro + s * FOLGA;
	vm = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
vec4 am(sampler2D tex, vec2 f, vec4 rg, vec2 qd) {
	if (f.x < 0.5 || f.y < 0.5 || f.x > qd.x - 0.5 || f.y > qd.y - 0.5) return vec4(0.0);
	return textureLod(tex, rg.xy + f / qd * rg.zw, 0.0);
}
// distância até a borda entre pedaços: rachadura de pedra
float rachas(vec2 g) { vec2 i = floor(g), f = fract(g); float a = 9.0, b = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 c = vec2(float(x), float(y)); vec2 o = vec2(hash_n(i + c), hash_n(i + c + 41.7)); float d = length(c + o * 0.9 - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
	return b - a; }
float lumi(vec3 c) { return sqrt(max(0.0, dot(c, vec3(0.35, 0.45, 0.2)))); }
void fragment() {
	vec2 f = vf;
	vec4 c = am(TEXTURE, f, reg, quadro);
	float a = c.a, fora = 1.0;
	if (cova.z > 0.0) {
		vec2 q = (vm - cova.xy) * vec2(1.0, -2.0) / cova.z;
		if (vm.y > cova.y || abs(q.x) > 1.02) fora = smoothstep(1.01, 0.985, borda(q, cova.w));
	}
	float bb = clamp(a - am(TEXTURE, f + vec2(0.0, 3.0), reg, quadro).a, 0.0, 1.0);
	vec4 o;
	if (modo < 0.5) {
		vec3 k = c.rgb * (1.0 - 0.80 * funda) + vec3(0.45, 0.16, 1.0) * luz * (bb * 0.55 + 0.10 * smoothstep(0.0, quadro.y, f.y));
		o = vec4(k, a);
	} else {
		float bd = clamp(a - am(TEXTURE, f + vec2(-2.0, -2.0), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, f + vec2(2.0, -2.0), reg, quadro).a, 0.0, 1.0);
		float l = lumi(c.rgb), l2 = lumi(am(TEXTURE, f + vec2(-1.5, -2.0), reg, quadro).rgb);
		vec3 k = mix(vec3(0.012, 0.007, 0.024), vec3(0.115, 0.078, 0.200), smoothstep(0.10, 0.46, l));
		k = mix(k, vec3(0.35, 0.26, 0.54), smoothstep(0.42, 0.95, l)) * clamp(1.0 + (l - l2) * 2.6, 0.45, 1.9);
		k = min(k, vec3(0.40, 0.30, 0.60));      // olhos e dentes claros da folha não viram pontos de luz
		if (a > 0.02) {
			vec2 g = f * 0.066 + sem * 3.0; g += vec2(ns(f * 0.16 + 3.0), ns(f * 0.16 + 9.0)) * 0.75;
			float fr = rachas(g), onde = smoothstep(0.46, 0.72, ns(f * 0.040 + sem * 2.3) + clarao * 0.5) * smoothstep(9.0, 24.0, length((f - rosto) * vec2(1.0, 1.15)));
			float pul = 0.55 + 0.45 * sin(TIME * 3.2 - f.y * 0.05 + sem), ha = smoothstep(0.42, 0.0, fr) * onde;
			k *= 1.0 - 0.7 * smoothstep(0.16, 0.04, fr) * onde;
			k += vec3(0.62, 0.20, 1.0) * smoothstep(0.070, 0.012, fr) * onde * (0.65 + 0.85 * pul) * (1.0 + clarao) + vec3(0.20, 0.035, 0.46) * ha * ha * pul * 0.75;
			k += vec3(0.42, 0.26, 0.85) * bd * 0.22 + vec3(0.55, 0.16, 1.0) * bb * (0.12 + luz) + vec3(0.62, 0.30, 1.0) * clarao * (0.15 + l);
		}
		float fu = 0.0;
		for (int i = 1; i <= 9; i++) { float n = float(i); fu += am(TEXTURE, f + vec2((ns(vec2(f.y * 0.045 + TIME * 1.5, n * 0.35 + sem)) - 0.5) * n * 4.6 + n * 0.7, n * 4.3), reg, quadro).a * (1.0 - n / 10.0); }
		fu /= 4.5;
		vec3 cf = vec3(0.0);
		if (fu > 0.002) { float nf = fbm(f * 0.060 + vec2(sem, TIME * 2.0)); fu = min(fu * smoothstep(0.34, 0.62, nf + fu * 0.10) * 1.7, 0.97); cf = mix(vec3(0.030, 0.014, 0.062), vec3(0.42, 0.20, 0.80), smoothstep(0.42, 0.78, nf)); }
		float pe = smoothstep(quadro.y, quadro.y - 26.0, f.y), ca = a;
		if (pe < 1.0 && a > 0.0) ca = a * (1.0 - 0.55 * (1.0 - pe) * smoothstep(0.35, 0.65, fbm(f * 0.09 + vec2(0.0, TIME * 1.4))));
		float af = fu * (1.0 - ca), al = ca + af;
		o = vec4((k * ca + cf * af) / max(al, 0.001), al);
	}
	o.a *= fora;
	COLOR = o * md;
}
