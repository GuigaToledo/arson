shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// respingo de lava parado no ar. origem = chão; u_alt = altura
uniform float u_alt = 0.2;
uniform float u_raio = 0.02;
uniform float u_sem = 0.0;
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, w = p - vec2(0.0, u_alt);
	vec4 s = vec4(0.0);
	float r = u_raio;
	escurece(s, 0.45 * smoothstep(r * 2.2, 0.0, length(noplano(p))));
	if (length(w) < r * 5.0) {
		float d = length(vec2(w.x * (1.0 + 0.45 * max(0.0, w.y / r)), w.y > 0.0 ? w.y * 0.55 : w.y)) - r + (noise(w / r * 1.1 + u_sem) - 0.5) * r * 0.5;
		soma(s, AMBAR * exp(-max(d, 0.0) * 60.0) * 0.38 * (1.0 - smoothstep(r * 3.5, r * 5.0, length(w))));
		vec3 l = mix(cor(0.55 + 0.5 * (noise(w * 60.0 + u_sem) - 0.3)), vec3(0.75, 0.10, 0.01), smoothstep(-r * 0.5, 0.0, d) * 0.7);
		l += vec3(1.0, 0.9, 0.6) * smoothstep(r * 0.38, 0.0, length(w - vec2(-r * 0.28, r * 0.32))) * 0.9;
		over(s, l, smoothstep(0.003, -0.003, d));
	}
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
