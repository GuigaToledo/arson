// O Rei do Abismo: brasa na lâmina, luz que sobe do portal e o corpo incandescente da chegada.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform float kres = 1.0;                          // meia resolução
uniform vec2 pe = vec2(50.0, 90.0);                // pé dentro do quadro
uniform float brasa = 0.0;                         // 1 = todo em brasa (chegada)
uniform float luz = 0.0;
uniform float sem = 3.0;
uniform vec4 cova = vec4(0.0);                     // portal: centro no mundo, raio em pixels (0 = sem recorte), quanto o recorte já soltou
const vec2 FOLGA = vec2(20.0, 38.0);
const float K = 0.62;                              // pixels da folha por pixel da prévia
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
vec3 fogo(float x) { return mix(mix(vec3(0.38, 0.004, 0.010), vec3(1.0, 0.13, 0.015), smoothstep(0.0, 0.55, x)), vec3(1.0, 0.80, 0.42), smoothstep(0.55, 1.05, x)); }
float beira(vec2 q, float s) { float r = length(q); vec2 d = q / max(r, 0.0001); return r + (ns(d * 2.6 + s) - 0.5) * 0.34 + (ns(d * 8.0 + s * 3.0) - 0.5) * 0.17; }
void fragment() {
	vec2 f = vf, p = (f - pe) / K;                 // p: pixels da prévia a partir do pé
	vec4 c = am(TEXTURE, f, reg, quadro);
	float a = c.a, bb = clamp(a - am(TEXTURE, f + vec2(0.0, 1.9), reg, quadro).a, 0.0, 1.0);
	float bd = clamp(a - am(TEXTURE, f + vec2(-1.25), reg, quadro).a, 0.0, 1.0) + clamp(a - am(TEXTURE, f + vec2(1.25, -1.25), reg, quadro).a, 0.0, 1.0);
	vec3 k = c.rgb;
	float q = smoothstep(0.30, 0.75, k.r) * smoothstep(1.35, 2.3, k.r / max(k.b, 0.02));
	k = pow(k, vec3(1.08)) * 1.12;
	k += k * vec3(1.25, 0.55, 0.22) * q * (0.65 + 0.35 * sin(TIME * 5.0 + p.y * 0.05));
	float l = dot(k, vec3(0.4, 0.4, 0.2));
	if (brasa > 0.01) {
		float n = fbm(p * 0.045 + vec2(sem, -TIME * 1.3));
		k = mix(k, mix(vec3(0.030, 0.003, 0.005), fogo(n * 0.9 + l * 0.8), smoothstep(0.38, 0.70, n + l * 0.5)), brasa * 0.88) + vec3(1.0, 0.20, 0.04) * (bd * 0.75 + bb * 0.5) * brasa;
	}
	k += vec3(1.0, 0.15, 0.035) * luz * (bb * 0.65 + bd * 0.20 + smoothstep(-290.0, 80.0, p.y) * (0.03 + l * 0.75));
	vec4 o = vec4(k * a, a);
	if (brasa > 0.01) {
		float fu = 0.0;
		for (int i = 1; i <= 7; i++) { float n = float(i); fu += am(TEXTURE, f + K * vec2((ns(vec2(p.y * 0.04 + TIME * 2.0, n * 0.3)) - 0.5) * n * 5.0, n * 5.5), reg, quadro).a * (1.0 - n / 8.0); }
		fu /= 3.2;
		float nf = fbm(p * vec2(0.055, 0.035) + vec2(sem, TIME * 2.4)), ch = min(fu, 1.0) * smoothstep(0.42, 0.72, nf + fu * 0.12) * (1.0 - a);
		o += vec4(fogo(nf * 1.5 - 0.45) * ch, ch * 0.35) * brasa;
	}
	if (cova.z > 0.0) {
		vec2 z = (vm - cova.xy) * vec2(1.0, -2.0) / cova.z;
		if (vm.y > cova.y || abs(z.x) > 1.02) o *= max(smoothstep(1.01, 0.985, beira(z, 4.0)), cova.w);
	}
	float al = max(o.a, max(o.r, max(o.g, o.b)));      // o fogo só soma luz: vira cor com transparência, para o corpo poder sumir aos poucos
	COLOR = vec4(o.rgb / max(al, 0.001), min(al, 1.0)) * md;
}
