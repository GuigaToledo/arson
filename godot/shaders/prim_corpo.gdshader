shader_type canvas_item;
// o corpo do monstro racha em lava a partir do peito (Marca da Ruína) ou esquenta pelos pés (Ruptura Temporal)
uniform vec2 u_pes;
uniform float u_e = 1.0;         // tamanho do monstro
uniform float u_racha = 0.0;     // 0..1
uniform float u_calor = 0.0;
uniform float u_pe = 0.0;        // 0..1: brasa subindo pelos pés
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 cor(float h) {
	vec3 c = mix(vec3(0.42, 0.02, 0.03), vec3(0.93, 0.13, 0.01), smoothstep(0.04, 0.16, h));
	c = mix(c, vec3(1.0, 0.42, 0.0), smoothstep(0.24, 0.34, h));
	c = mix(c, vec3(1.0, 0.70, 0.04), smoothstep(0.46, 0.56, h));
	return mix(c, vec3(1.0, 0.90, 0.28), smoothstep(0.66, 0.80, h));
}
void fragment() {
	vec4 a = COLOR;
	vec2 g = (mundo - u_pes) / (330.0 * u_e) * vec2(1.0, -1.0);
	if (u_racha > 0.0) {
		float d = length((g - vec2(0.0, 0.17)) * vec2(1.0, 0.8)) + (noise(g * 26.0) - 0.5) * 0.08;
		float n = abs(noise(g * 30.0 + noise(g * 50.0) * 1.5) - 0.5), n2 = abs(noise(g * 62.0 + 7.0) - 0.5), al = smoothstep(u_racha * 0.32 + 0.02, u_racha * 0.32 - 0.05, d);
		float tr = clamp(smoothstep(0.075 * (0.5 + 0.7 * u_racha), 0.0, n) + 0.6 * smoothstep(0.06, 0.0, n2) * step(0.5, u_racha), 0.0, 1.0);
		a.rgb = mix(a.rgb, a.rgb * vec3(0.30, 0.16, 0.14), al * 0.75);
		a.rgb = mix(a.rgb, cor(clamp(0.32 + tr * 0.5 + u_calor * 0.4, 0.0, 1.0)), tr * al);
		a.rgb += vec3(1.0, 0.42, 0.04) * al * (0.10 + 0.55 * u_calor);
	}
	if (u_pe > 0.0) {
		float h = g.y / 0.32;
		a.rgb = mix(a.rgb, cor(clamp(0.55 - h * 1.6 + (noise(g * 24.0 + vec2(0.0, -TIME * 0.6)) - 0.5) * 0.7, 0.0, 0.9)), smoothstep(0.34, 0.0, h + (noise(g * 40.0) - 0.5) * 0.1) * u_pe * 0.8);
	}
	COLOR = a;
}
