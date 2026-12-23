shader_type canvas_item;
// o corpo do personagem: gelo subindo pelas veias, congelado inteiro, banho de vida ou escondido na água
uniform vec2 u_pes;
uniform float u_e = 1.0;         // tamanho
uniform float u_veia = 0.0;      // 0..1
uniform float u_pulso = 0.0;
uniform float u_gelo = 0.0;      // 0..1: congelado
uniform float u_vida = 0.0;      // 0..1: faixa de luz vermelha subindo
uniform float u_fase = 0.0;
uniform float u_alfa = 1.0;
const vec3 NEVE = vec3(0.94, 0.99, 1.0);
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return (0.5 * noise(p) + 0.25 * noise(p * 2.03 + 7.1) + 0.125 * noise(p * 4.1 + 3.7)) * 1.14; }
void fragment() {
	vec4 a = COLOR;
	vec2 g = (mundo - u_pes) / (330.0 * u_e) * vec2(1.0, -1.0);
	float lum = dot(a.rgb, vec3(0.33));
	if (u_veia > 0.0) {
		float d = length((g - vec2(0.0, 0.20)) * vec2(1.0, 0.8)) + (fbm(g * 16.0) - 0.5) * 0.09;
		float n = abs(noise(g * 26.0 + fbm(g * 30.0) * 1.8) - 0.5), n2 = abs(noise(g * 58.0 + 7.0) - 0.5), al = smoothstep(u_veia * 0.34 + 0.02, u_veia * 0.34 - 0.05, d);
		float tr = smoothstep(0.07, 0.0, n) + 0.55 * smoothstep(0.05, 0.0, n2) * smoothstep(0.3, 0.7, u_veia);
		a.rgb = mix(a.rgb, mix(vec3(0.02, 0.09, 0.24), vec3(0.42, 0.70, 0.92), smoothstep(0.05, 0.7, lum)), al * (0.35 + 0.35 * u_veia));
		a.rgb = mix(a.rgb, mix(vec3(0.45, 0.85, 1.0), NEVE, smoothstep(0.6, 1.2, tr)), clamp(tr, 0.0, 1.0) * al * 0.9);
		a.rgb += vec3(0.3, 0.7, 1.0) * al * u_pulso * 0.30;
	}
	if (u_gelo > 0.0) {
		vec3 c = mix(vec3(0.04, 0.2, 0.45), vec3(0.78, 0.93, 1.0), smoothstep(0.05, 0.75, lum));
		c = mix(c, NEVE, smoothstep(0.55, 0.75, fbm(g * 38.0)) * 0.6);
		c = mix(c, vec3(0.93, 0.97, 1.0), smoothstep(0.60, 0.68, fbm(g * 55.0)) * 0.6);
		a.rgb = mix(a.rgb, c, u_gelo);
	}
	if (u_vida > 0.0) {
		float fa = smoothstep(0.16, 0.0, abs(g.y / 0.27 - fract(u_fase) * 1.3));
		a.rgb += mix(vec3(1.0, 0.10, 0.16), vec3(1.0, 0.85, 0.75), fa) * (0.18 + 0.6 * fa) * u_vida;
	}
	a.a *= u_alfa;
	COLOR = a;
}
