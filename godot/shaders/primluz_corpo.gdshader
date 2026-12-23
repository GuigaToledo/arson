shader_type canvas_item;
// o corpo sem cor (u_g), com um banho de luz (u_luz) ou se desfazendo em pó (u_po)
uniform vec2 u_pes;
uniform float u_e = 1.0;
uniform float u_g = 0.0;
uniform float u_po = 0.0;
uniform float u_luz = 0.0;
uniform vec3 cor_ = vec3(0.92, 0.86, 1.12);
varying vec2 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec4 a = COLOR;
	a.rgb = mix(a.rgb, vec3(dot(a.rgb, vec3(0.33, 0.48, 0.19))) * cor_, u_g);
	a.rgb += vec3(1.0, 0.86, 0.5) * u_luz;
	if (u_po > 0.0) {
		vec2 q = (mundo - u_pes) / (330.0 * u_e) * vec2(1.0, -1.0) + 7.0;
		float n = noise(q * 42.0) * 0.55 + noise(q * 95.0) * 0.3 + (q.y - 7.0) * 0.55, lim = u_po * 1.35 - 0.12;
		a.rgb += (vec3(0.47, 0.22, 0.9) + 0.4) * smoothstep(0.12, 0.0, n - lim);
		a.a *= smoothstep(lim - 0.02, lim + 0.02, n);
	}
	COLOR = a;
}
