shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// esteira de ondas correndo no chão da origem até u_b
uniform vec2 u_b = vec2(0.6, 0.0);
uniform float u_k = 0.0;         // frente
uniform float u_r = 0.0;         // de onde ainda existe
uniform float u_larg = 0.085;
uniform float u_f = 1.0;
void fragment() {
	vec2 q = noplano(vec2(vp.x, -vp.y) / u), ab = noplano(u_b);
	float L = max(length(ab), 0.01);
	vec2 d = ab / L;
	float x = dot(q, d), y = dot(q, vec2(-d.y, d.x)), F = u_k * L, atras = F - x;
	vec4 s = vec4(0.0);
	if (u_f > 0.0 && u_k > 0.0 && x < F + 0.05 && x > -0.06 && abs(y) < u_larg * 2.6) {
		float W = u_larg * (0.22 + 0.78 * smoothstep(0.0, 0.45, atras)) * (0.85 + 0.4 * noise(vec2(x * 13.0, t * 2.0)));
		float vivo = smoothstep(u_r * L - 0.02, u_r * L + 0.16, x) * smoothstep(-0.05, 0.03, x) * smoothstep(F + 0.03, F - 0.015, x) * u_f;
		float k = abs(y) / W, den = smoothstep(1.06, 0.86, k + (noise(vec2(x * 26.0, y * 20.0)) - 0.5) * 0.35), fi = fluxo(vec2(x * 7.0 - t * 3.5, y * 20.0), vec2(-t * 0.6, 0.0));
		vec3 c = mix(vec3(0.006, 0.05, 0.18), vec3(0.03, 0.38, 0.62), smoothstep(0.35, 0.75, fi));
		float ris = pow(1.0 - abs(2.0 * noise(vec2(x * 10.0 - t * 5.0, y * 46.0 + fi * 3.0)) - 1.0), 6.0);
		c = mix(c, vec3(0.70, 0.93, 1.0), min(1.0, ris * (0.35 + 0.55 * k)));
		c = mix(c, vec3(0.85, 0.97, 1.0), smoothstep(0.55, 0.85, crista(vec2(x * 15.0 - t, y * 24.0) + fbm(vec2(x * 12.0, y * 14.0)))) * smoothstep(0.55, 1.0, k) * 0.85);
		soma(s, vec3(0.0, 0.28, 0.60) * exp(-max(abs(y) - W, 0.0) * 18.0) * 0.16 * vivo * smoothstep(2.6, 1.6, abs(y) / u_larg));
		over(s, c, den * vivo * 0.90);
	}
	COLOR = s * borda_quadro(UV);
}
