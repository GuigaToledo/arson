shader_type canvas_item;
// o desenho do monstro vira pedra dos pés à cabeça (material posto no visual por alguns instantes)
uniform vec2 u_pes;               // pés do alvo, em coordenadas do mundo
uniform float u_alt = 110.0;
uniform float u_ped = 0.0;        // 0..1: quanto a pedra já subiu
uniform float u_ra = 0.0;         // rachaduras verdes
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec4 a = COLOR;               // já traz a textura e a cor do vértice
	vec2 q = (mundo - u_pes) / 330.0;
	float hh = -q.y * 330.0 / u_alt + (noise(q * 40.0) - 0.5) * 0.25, lim = u_ped * 1.4 - 0.15;
	float tr = abs(noise(q * 26.0 + noise(q * 50.0) * 1.2) - 0.5);
	vec3 pe = mix(vec3(0.05), vec3(0.66, 0.65, 0.61), clamp(dot(a.rgb, vec3(0.4, 0.4, 0.2)) * 1.35 + 0.05 + (noise(q * 150.0) - 0.5) * 0.22, 0.0, 1.0));
	pe *= 1.0 - 0.75 * smoothstep(0.045, 0.01, tr);
	vec3 verde = vec3(0.32, 1.0, 0.26);
	a.rgb = mix(a.rgb, pe, smoothstep(lim + 0.03, lim - 0.03, hh));
	a.rgb += verde * smoothstep(0.08, 0.0, abs(hh - lim)) * 0.8 * step(u_ped, 0.999) * step(0.001, u_ped);
	a.rgb += (verde * smoothstep(0.06, 0.0, tr) * 0.9 + vec3(0.7, 1.0, 0.6) * smoothstep(0.02, 0.0, tr)) * u_ra;
	COLOR = a;
}
