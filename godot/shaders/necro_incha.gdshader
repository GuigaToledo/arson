// Explosão de Cadáver: a barriga cresce, a pele estica e as veias acendem.
shader_type canvas_item;
render_mode blend_premul_alpha;     // com a luz do mundo: o corpo não clareia de repente à noite
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;
uniform float pressao = 0.0;
uniform vec2 meio = vec2(0.0);                     // centro do corpo a partir do pé
uniform float corpo = 1.0;                         // tamanho dele em relação ao orc
uniform float sem = 1.0;
const vec2 FOLGA = vec2(40.0, 46.0);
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
	vec2 d = (vl - meio) / (vec2(62.0, 46.0) * corpo); float r = length(d);
	vec2 f = vf - (vl - meio) * 0.44 * pressao * exp(-r * r * 0.75) * (1.0 + 0.10 * sin(TIME * 31.0));
	vec4 c = am(TEXTURE, f, reg, quadro); vec3 k = c.rgb; float a = c.a, l = lu(k), n = fbm(f * 0.055 + sem);
	float v = pow(max(0.0, 1.0 - abs(fbm(f * 0.045 + n * 1.5 + sem) - 0.5) * 8.0), 2.5);
	float bb = clamp(a - am(TEXTURE, f + vec2(0.0, 3.0), reg, quadro).a, 0.0, 1.0), bd = clamp(a - am(TEXTURE, f + vec2(-2.0, -2.0), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, f + vec2(2.0, -2.0), reg, quadro).a, 0.0, 1.0);
	k = mix(k, vec3(0.30, 0.05, 0.06) * (0.35 + l * 2.6), pressao * 0.70);
	k += vec3(1.0, 0.07, 0.04) * v * pressao * pressao * (1.1 + 0.5 * sin(TIME * 24.0));
	k += vec3(1.0, 0.12, 0.05) * exp(-r * r * 2.2) * pow(pressao, 4.0) * 0.85 + vec3(0.9, 0.06, 0.04) * (bb * 0.5 + bd * 0.2) * pressao;
	COLOR = vec4(k * a, a) * md.a;
}
