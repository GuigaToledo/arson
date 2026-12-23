shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// rastro do projétil: branco no meio, as cores abrindo dos lados. UV.x 0 ponta .. 1 cauda, UV.y -1..1
void fragment() {
	float mu = UV.x, y = UV.y * 2.2, on = 0.75 + 0.25 * sin(mu * 38.0 + TIME * 30.0), f = 1.0 - mu;
	vec4 s = vec4(0.0);
	vec3 fx = arcoiris(clamp(y, -1.0, 1.0));
	soma(s, mix(COLOR.rgb, fx, 0.5) * exp(-abs(y) * 1.4) * 0.28 * f * smoothstep(2.2, 1.2, abs(y)));
	over(s, fx * (0.75 + 0.45 * (0.70 + 0.30 * sin(y * 9.0 + noise(vec2(mu * 7.0 - TIME * 6.0, COLOR.r * 9.0)) * 5.0))), smoothstep(1.05, 0.75, abs(y)) * f * 0.88 * on);
	over(s, vec3(1.0), smoothstep(0.42, 0.05, abs(y)) * f * smoothstep(0.75, 0.0, mu));
	COLOR = s * COLOR.a;
}
