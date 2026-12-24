shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// explosão de energia do caos: núcleo claro, rolo colorido e fumaça roxa, com rasgos
uniform float u_r = 0.16;
uniform float u_k = 0.0;
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec3 k = matiz(u_k);
	vec2 q = p / u_r;
	q.y *= 1.12;
	float d = length(q);
	if (t < 1.1 && d < 2.3) {
		float cr = 0.30 + 0.80 * ease3(t / 0.26), n = fbm(q * 2.6 + sem - T * 0.6 + fbm(q * 3.0 + sem) * 1.3), l = fbm(q * 2.6 + sem - T * 0.6 + vec2(0.16, -0.22) + fbm(q * 3.0 + sem) * 1.3), h = 1.0 - d / cr + (n - 0.5) * 1.9;
		float vivo = 1.0 - smoothstep(0.35, 1.1, t + (n - 0.5) * 0.5), q_ = 1.0 - clamp(t / 0.55, 0.0, 1.0);
		vec3 f = mix(vec3(0.028, 0.012, 0.05), vec3(0.30, 0.18, 0.42), clamp(0.5 + (n - l) * 3.6, 0.0, 1.0));
		f = mix(f, k * 0.95, smoothstep(0.10, 0.75, h) * q_);
		f = mix(f, mix(k, vec3(1.0), 0.75), clamp(smoothstep(0.45, 1.05, h) * q_ * q_ * 1.3, 0.0, 1.0));
		soma(s, k * exp(-d * 1.7) * q_ * q_ * 0.85 * smoothstep(2.3, 1.5, d));
		over(s, f, smoothstep(0.0, 0.20, h) * vivo * 0.94 * smoothstep(2.2, 1.7, d));
		float a = atan(q.y, q.x), sec = floor(a * 1.75), me = (sec + 0.5 + (hash(vec2(sec, sem)) - 0.5) * 0.5) / 1.75, rr = length(p), RR = u_r * (0.9 + 0.8 * hash(vec2(sec, sem + 2.0))) * ease3(t / 0.14);
		if (t < 0.42 && rr < RR) fioC(s, abs((a - me) * rr - quebra(rr, sec * 5.0 + sem + floor(T * 18.0)) * 0.06 * smoothstep(0.0, 0.05, rr)) + smoothstep(RR * 0.6, RR, rr) * 0.004, 0.0042 * (1.0 - rr / RR), 1.0 - t / 0.42, mix(k, vec3(0.8, 0.7, 1.0), 0.2));
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
