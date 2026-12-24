shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// raio solar de u_a até u_b, com espirais de luz
uniform vec2 u_a = vec2(0.0);
uniform vec2 u_b = vec2(1.0, 0.0);
uniform float u_larg = 0.056;
uniform float u_f = 1.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u - u_a, ab = u_b - u_a;
	float L = max(length(ab), 0.01), w = u_larg;
	vec2 d = ab / L;
	float x = dot(q, d), y = dot(q, vec2(-d.y, d.x));
	vec4 s = vec4(0.0);
	if (x > -w * 3.0 && x < L + w * 3.0 && abs(y) < w * 7.0) {
		float bo = smoothstep(-w * 1.2, w * 0.8, x) * smoothstep(L + w * 1.4, L - w * 0.6, x), ww = w * (0.75 + 0.35 * smoothstep(0.0, 0.35, x)) * (1.0 + 0.06 * sin(t * 60.0)), yy = abs(y) / ww;
		float n = fluxo(vec2(x * 7.0 - t * 9.0, y / w * 0.9), vec2(-t * 2.0, 0.0)), fi = 1.0 - abs(2.0 * noise(vec2(x * 9.0 - t * 22.0, y / w * 2.2)) - 1.0);
		soma(s, vec3(1.0, 0.45, 0.08) * exp(-yy * 0.75) * 0.55 * bo * u_f * smoothstep(w * 7.0, w * 5.0, abs(y)));
		fogo(s, ((1.75 - yy) * 0.85 + (n - 0.5) * 1.5 + (fi - 0.5) * 0.4) * bo * u_f - (1.0 - bo * u_f) * 0.6);
		over(s, vec3(1.0, 0.93, 0.66), smoothstep(1.0, 0.45, yy + (n - 0.5) * 0.35) * bo * u_f);
		over(s, vec3(1.0, 1.0, 0.97), smoothstep(0.55, 0.2, yy) * bo * u_f);
		for (int i = 0; i < 2; i++) {
			float fs = x * 17.0 - t * 20.0 + float(i) * 3.1416;
			soma(s, vec3(1.0, 0.8, 0.35) * smoothstep(0.20, 0.0, abs(y / ww - sin(fs) * 1.5)) * bo * u_f * (cos(fs) > 0.0 ? 0.95 : 0.30));
		}
	}
	// o começo se funde no sol: sem ponta de tubo, com um clarão na boca
	vec2 pn = vec2(vp.x, -vp.y) / u, dn = normalize(u_b - u_a);
	s *= smoothstep(0.0, 0.13, dot(pn - u_a, dn));
	float bo = length(pn - u_a - dn * 0.05);
	soma(s, (vec3(1.0, 0.93, 0.70) * exp(-bo * bo * 420.0) * 1.1 + vec3(1.0, 0.55, 0.12) * exp(-bo * bo * 110.0) * 0.6) * u_f);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
