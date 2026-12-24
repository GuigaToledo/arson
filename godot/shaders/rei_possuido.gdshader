// Chefe possuído pelo Rei do Abismo: carne escurecida, veias de sangue acesas e sombra que escapa do corpo.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;                          // meia resolução
uniform float tomado = 1.0;                        // 0 = corpo normal, 1 = possuído
uniform float luz = 0.0;
uniform float sem = 2.3;
uniform vec2 rosto = vec2(0.0);
const vec2 FOLGA = vec2(30.0, 48.0);
varying vec2 vf;
varying vec2 vm;
varying vec4 md;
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
void fragment() {
	vec2 f = vf;
	vec4 c = am(TEXTURE, f, reg, quadro);
	float a = c.a, bb = clamp(a - am(TEXTURE, f + vec2(0.0, 3.0), reg, quadro).a, 0.0, 1.0);
	float bd = clamp(a - am(TEXTURE, f + vec2(-2.0), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, f + vec2(2.0, -2.0), reg, quadro).a, 0.0, 1.0);
	vec3 k = c.rgb;
	float sobe = 1.0 - f.y / quadro.y, l = dot(k, vec3(0.35, 0.45, 0.2)), n = fbm(f * 0.055 + sem), v = pow(max(0.0, 1.0 - abs(fbm(f * 0.040 + n * 1.5 + sem) - 0.5) * 8.0), 3.0);
	vec3 ne = mix(vec3(0.020, 0.008, 0.022), vec3(0.62, 0.40, 0.44), l * 1.15) + vec3(1.0, 0.035, 0.030) * v * (0.55 + 0.45 * sin(TIME * 3.4 + f.y * 0.05)) * 0.85;
	float x = (sobe - tomado * 1.3 + 0.12 + (n - 0.5) * 0.5) * 16.0;
	k = mix(ne, k, smoothstep(tomado * 1.3 - 0.25, tomado * 1.3, sobe + (n - 0.5) * 0.5));
	k += vec3(0.85, 0.03, 0.05) * (bd * 0.16 + bb * 0.42) * tomado + vec3(1.0, 0.16, 0.04) * luz * (bb * 0.55 + a * 0.09);
	if (tomado > 0.01 && tomado < 0.99) k += vec3(0.60, 0.10, 0.85) * exp(-x * x) * 0.6;
	vec4 o = vec4(k * a, a);
	if (tomado > 0.01) {
		float fu = 0.0;
		for (int i = 1; i <= 7; i++) { float w = float(i); fu += am(TEXTURE, f + vec2((ns(vec2(f.y * 0.05 + TIME * 2.0, w * 0.3 + sem)) - 0.5) * w * 5.0, w * 4.6), reg, quadro).a * (1.0 - w / 8.0); }
		fu /= 3.2;
		if (fu > 0.002) {
			float nf = fbm(f * vec2(0.060, 0.036) + vec2(sem, TIME * 1.9)), ch = min(fu, 1.0) * smoothstep(0.40, 0.66, nf + fu * 0.12) * (1.0 - a);
			o += vec4(mix(vec3(0.020, 0.004, 0.020), vec3(0.72, 0.020, 0.060), smoothstep(0.50, 0.74, nf)) * ch, ch * 0.85) * tomado;
		}
	}
	float al = max(o.a, max(o.r, max(o.g, o.b)));      // o fogo só soma luz: vira cor com transparência, para o corpo poder sumir aos poucos
	COLOR = vec4(o.rgb / max(al, 0.001), min(al, 1.0)) * md;
}
