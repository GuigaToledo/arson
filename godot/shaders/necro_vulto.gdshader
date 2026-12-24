// Garras da Sombra: a sombra viva do jogador, corpo preto com beirada violeta que se rasga em fiapos.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;
uniform float desfaz = 0.1;
uniform float rastro = 0.0;                       // fiapos para trás ao correr
uniform float sem = 1.0;
const vec2 FOLGA = vec2(46.0, 54.0);
varying vec2 vf;
varying vec2 vl;
varying vec4 md;
void vertex() {
	md = COLOR;
	vec2 c = (UV - reg.xy) / reg.zw, s = sign(c - 0.5);
	VERTEX += s * FOLGA * kres;
	vf = c * quadro + s * FOLGA;
	vl = VERTEX / kres;
}
vec4 am(sampler2D tex, vec2 f, vec4 rg, vec2 qd) {
	if (f.x < 0.5 || f.y < 0.5 || f.x > qd.x - 0.5 || f.y > qd.y - 0.5) return vec4(0.0);
	return textureLod(tex, rg.xy + f / qd * rg.zw, 0.0);
}
float lu(vec3 c) { return dot(c, vec3(0.35, 0.45, 0.2)); }
void fragment() {
	vec2 f = vf; f.x += (ns(vec2(f.y * 0.09 - TIME * 5.0, sem)) - 0.5) * 7.0 * desfaz;
	vec4 c = am(TEXTURE, f, reg, quadro); float a = c.a;
	float bd = clamp(a - am(TEXTURE, f + vec2(-2.0, -2.0), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, f + vec2(2.0, -2.0), reg, quadro).a, 0.0, 1.0);
	vec3 k = vec3(0.010, 0.004, 0.020) + vec3(0.20, 0.09, 0.36) * lu(c.rgb) * 1.6 + vec3(0.50, 0.16, 0.95) * bd * 0.55;
	float fu = 0.0;
	for (int i = 1; i <= 9; i++) { float n = float(i); fu += am(TEXTURE, f + vec2((ns(vec2(f.y * 0.05 + TIME * 2.0, n * 0.3 + sem)) - 0.5) * n * 6.0 + rastro * n * 7.0, n * 4.2), reg, quadro).a * (1.0 - n / 10.0); }
	fu /= 4.2;
	float nf = fbm(f * vec2(0.055, 0.040) + vec2(sem, TIME * 2.2)), n3 = fbm(f * 0.075 - vec2(0.0, TIME));
	float fi = min(fu * 1.5, 1.0) * smoothstep(0.38, 0.62, nf + fu * 0.12);
	vec3 cf = mix(vec3(0.018, 0.006, 0.034), vec3(0.40, 0.13, 0.78), smoothstep(0.48, 0.78, nf));
	float ca = a * smoothstep(desfaz * 1.1 - 0.1, desfaz * 1.1, n3 + 0.12), af = fi * (1.0 - ca);
	COLOR = vec4(k * ca + cf * af, ca * 0.96 + af * 0.92) * md.a;
}
