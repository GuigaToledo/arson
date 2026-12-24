// Medo: o rosto que grita. Pele de sombra, buracos sem fundo e cabelos de fumaça.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;
uniform float boca = 0.0;                          // quanto a boca abriu
uniform float sem = 2.0;
const vec2 FOLGA = vec2(90.0, 96.0);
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
	vec2 f = vf, g = f + vec2((ns(vec2(f.y * 0.030 - TIME * 1.6, 3.0)) - 0.5) * 7.0, 0.0);
	vec4 c = am(TEXTURE, g, reg, quadro);
	float a = c.a, l = dot(c.rgb, vec3(0.4, 0.4, 0.2)), rl = l - dot(am(TEXTURE, g + vec2(0.0, -4.0), reg, quadro).rgb, vec3(0.4, 0.4, 0.2));
	float bd = clamp(a - am(TEXTURE, g + vec2(-4.0, -2.0), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, g + vec2(4.0, -2.0), reg, quadro).a, 0.0, 1.0);
	float n = fbm(g * 0.024 + vec2(0.0, TIME * 0.55)), n2 = fbm(g * 0.060 + n * 2.0);
	vec2 gu = g / quadro, u = f / quadro;
	vec3 k = mix(vec3(0.004, 0.002, 0.010), vec3(0.17, 0.07, 0.32), smoothstep(0.05, 0.40, l));
	k = mix(k, vec3(0.62, 0.44, 0.95), smoothstep(0.34, 0.72, l) * 0.80);
	k *= (0.50 + 0.9 * n2) * mix(0.10, 1.0, smoothstep(0.13, 0.30, gu.y + (n - 0.5) * 0.10));
	float ex = abs(gu.x - 0.5), ol = smoothstep(1.25, 0.55, length((vec2(ex, gu.y) - vec2(0.093, 0.350 + (0.093 - ex) * 0.55)) / vec2(0.062, 0.034)));
	k *= 1.0 - 0.95 * ol;
	k += vec3(0.30, 0.11, 0.60) * clamp(rl * 5.0, 0.0, 1.0) + vec3(0.52, 0.18, 1.0) * bd * 0.50 * smoothstep(0.16, 0.34, gu.y);
	float bai = smoothstep(0.70, 1.02, u.y), pele = a * (1.0 - smoothstep(0.40, 0.72, n + bai * 0.42 - 0.10 + 0.55 * smoothstep(0.22, 0.05, u.y)));
	float fu = 0.0;
	for (int i = 1; i <= 10; i++) { float m = float(i); fu += am(TEXTURE, g + vec2((ns(vec2(f.y * 0.018 + TIME * 1.3, m * 0.3)) - 0.5) * m * 13.0 - (u.x - 0.5) * m * 7.0, m * 9.0), reg, quadro).a * (1.0 - m / 11.0); }
	fu /= 4.8;
	float nf = fbm(f * vec2(0.030, 0.017) + vec2(sem, TIME * 1.7)), fi = min(fu * 1.5, 1.0) * smoothstep(0.36, 0.62, nf + fu * 0.14);
	vec3 cf = mix(vec3(0.014, 0.005, 0.030), vec3(0.42, 0.15, 0.82), smoothstep(0.50, 0.80, nf));
	vec2 b = (u - vec2(0.5, 0.515 + 0.141 * boca)) / vec2(0.050 + 0.040 * boca, 0.024 + 0.147 * boca);
	float bo = smoothstep(1.02, 0.70, length(b)) * 0.93;
	vec3 fun = mix(vec3(0.003, 0.001, 0.008), vec3(0.40, 0.07, 0.85), exp(-dot(b, b) * 3.2) * 0.55 * boca * (0.5 + 0.8 * fbm(vec2(b.x * 2.0, b.y * 2.0 - TIME * 3.0))));
	vec3 r = mix(cf * fi, fun, bo); float al = mix(fi * 0.90, 1.0, bo);
	r = r * (1.0 - pele) + k * pele; al = al * (1.0 - pele) + pele;
	COLOR = vec4(r, al) * smoothstep(0.0, 0.45, md.a * 1.5 - n * 0.6) * min(1.0, md.a * 1.4);
}
