// Base das primordiais de Natureza (prompts/previa-primordial-natureza-isometrico.html).
#include "res://shaders/primvento_comum.gdshaderinc"
const vec3 JADE = vec3(0.22, 1.0, 0.52);
const vec3 VIO = vec3(0.58, 0.22, 1.0);
vec2 sorte(vec2 i) { return vec2(hash_n(i), hash_n(i + 31.0)); }
// distância até a borda da placa mais próxima (células de Voronoi): rachaduras e placas de casco
float placas(vec2 g, float esp, float des) {
	vec2 i = floor(g), f = fract(g), mr = vec2(0.0);
	float md = 9.0;
	for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) {
		vec2 o = vec2(float(a), float(b)), r = o + sorte(i + o) * esp + des - f;
		float e = dot(r, r);
		if (e < md) { md = e; mr = r; }
	}
	md = 9.0;
	for (int a = -1; a < 2; a++) for (int b = -1; b < 2; b++) {
		vec2 o = vec2(float(a), float(b)), r = o + sorte(i + o) * esp + des - f, e = r - mr;
		if (dot(e, e) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(e)));
	}
	return md;
}
void centelha(inout vec4 s, vec2 p, vec2 c, float r, vec3 k, float f) {
	if (f <= 0.0) return;
	float d = length(p - c);
	if (d > r * 9.0) return;
	soma(s, k * exp(-d / r * 1.1) * f * 0.8);
	over(s, vec3(1.0), smoothstep(r * 0.6, r * 0.2, d) * f);
}
