// O Ceifador (prompts/previa-ceifador-isometrico.html): a barra do manto se desfaz em fumaça e a lanterna o ilumina.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;                          // meia resolução no celular
uniform float pe = 90.0;                           // linha do pé dentro do quadro
uniform float luz = 0.35;
uniform vec2 lanterna = vec2(-99.0);               // dentro do quadro
const vec2 FOLGA = vec2(24.0, 32.0);
varying vec2 vf;
varying vec4 md;
void vertex() {
	md = COLOR;
	vec2 c = (UV - reg.xy) / reg.zw, s = sign(c - 0.5);
	VERTEX += s * FOLGA * kres;
	vf = c * quadro + s * FOLGA;
}
vec4 am(sampler2D tex, vec2 f, vec4 rg, vec2 qd) {
	if (f.x < 0.5 || f.y < 0.5 || f.x > qd.x - 0.5 || f.y > qd.y - 0.5) return vec4(0.0);
	return textureLod(tex, rg.xy + f / qd * rg.zw, 0.0);
}
void fragment() {
	vec2 f = vf, p = f / 0.75;                       // p: pixels da prévia
	float lp = pe / 0.75 + 18.0;
	vec4 c = am(TEXTURE, f, reg, quadro);
	float y = smoothstep(lp - 95.0, lp + 4.0, p.y), bb = clamp(c.a - am(TEXTURE, f + vec2(0.0, 2.25), reg, quadro).a, 0.0, 1.0);
	vec3 k = pow(c.rgb, vec3(1.25)) * (1.12 - 0.30 * y);
	k += vec3(0.46, 0.16, 1.0) * luz * (exp(-length(p - lanterna / 0.75) * 0.026) * (0.02 + dot(c.rgb, vec3(0.62))) + bb * 0.10);
	float fu = 0.0;
	if (p.y > lp - 190.0) {
		for (int i = 1; i <= 9; i++) { float n = float(i); fu += am(TEXTURE, f + 0.75 * vec2((ns(vec2(p.y * 0.030 + TIME * 1.2, n * 0.35 + 3.0)) - 0.5) * n * 6.0 + n, -n * 3.2 + n * 5.0 * (1.0 - y)), reg, quadro).a * (1.0 - n / 10.0); }
		fu /= 4.5;
	}
	vec3 cf = vec3(0.0);
	if (fu > 0.002) { float nf = fbm(p * 0.040 + vec2(3.0, TIME * 1.5)); fu = min(fu * smoothstep(0.34, 0.62, nf + fu * 0.10) * 1.7, 0.97) * smoothstep(lp - 190.0, lp - 20.0, p.y); cf = mix(vec3(0.022, 0.011, 0.045), vec3(0.30, 0.15, 0.56), smoothstep(0.44, 0.82, nf)); }
	float ca = c.a;
	if (y > 0.0 && ca > 0.0) ca *= 1.0 - 0.92 * y * (1.0 - smoothstep(0.13, 0.26, max(c.r, max(c.g, c.b)))) * smoothstep(0.30, 0.62, fbm(p * 0.06 + vec2(0.0, TIME * 1.1)) + 0.25 * y);
	float af = fu * (1.0 - ca), al = ca + af;
	COLOR = vec4((k * ca + cf * af) / max(al, 0.001), al) * md;
}
