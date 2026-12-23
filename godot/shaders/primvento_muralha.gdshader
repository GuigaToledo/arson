shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso: muralha de vento rasgado que corre para fora em 360 graus. lado 1 = metade de trás, -1 = da frente
uniform float lado = 1.0;
uniform float u_r = 1.0;
uniform float u_r2 = 0.8;
uniform float u_f = 1.0;
uniform float u_f2 = 1.0;
uniform float u_h = 0.17;
uniform float sem = 0.0;
void muralha(inout vec4 s, vec2 q, float R, float h, float f, float sm_) {
	if (f <= 0.0 || R < 0.03 || abs(q.x) > R || q.y > R * 0.5 + h * 1.4 || q.y < -R * 0.5 - 0.03) return;
	float dx = q.x / R, e = sqrt(max(0.0, 1.0 - dx * dx)), v = (q.y - lado * e * R * 0.5) / h;
	if (v < -0.12 || v > 1.35) return;
	float a = atan(lado * e, dx), ar = a * R;
	vec2 w = vec2(ar * 8.0 + v * 1.5 + sm_, v * 2.0 - T * 3.2);
	float n = fbm(w + fbm(w * 0.7 + T) * 1.1), topo = 0.40 + 0.85 * noise(vec2(ar * 9.0 + v * 1.1 + sm_, T * 2.6));
	float fi = pow(1.0 - abs(2.0 * noise(vec2(ar * 7.0 + v * 3.2 + sm_ * 2.0 + n * 1.4, v * 2.2 - T * 4.0)) - 1.0), 5.0);
	float den = smoothstep(topo, topo * 0.45, v + (n - 0.5) * 0.45) * smoothstep(-0.10, 0.05, v + (n - 0.5) * 0.10) * smoothstep(1.0, 0.90, abs(dx));
	vec3 k = mix(vec3(0.05, 0.17, 0.19), MENTA, smoothstep(0.36, 0.62, n + (0.5 - v) * 0.16));
	k = mix(k, vec3(0.95, 1.0, 0.98), clamp(fi * 1.1 + smoothstep(0.62, 0.78, n) * 0.6, 0.0, 1.0));
	k = mix(k, vec3(1.0), smoothstep(0.10, 0.0, abs(v - 0.03)) * 0.55);
	over(s, k, den * f * (lado > 0.0 ? 0.72 : 0.86));
	soma(s, MENTA * exp(-abs(v) * 3.0) * 0.18 * f * smoothstep(1.0, 0.8, abs(dx)));
	float cel = floor(ar * 5.0 + sm_), z = quebra(ar * 1.1, floor(T * 14.0) * 3.0 + sm_) * 0.5 + 0.35;
	fioC(s, abs(v - z) * h * 0.8, 0.0022, f * step(0.45, hash(vec2(cel, floor(T * 9.0) + sm_))) * smoothstep(1.0, 0.85, abs(dx)), vec3(0.50, 0.55, 1.0));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	muralha(s, p, u_r, u_h, u_f, sem);
	muralha(s, p, u_r2, u_h * 0.7, u_f2 * 0.9, sem + 13.0);
	COLOR = s;
}
