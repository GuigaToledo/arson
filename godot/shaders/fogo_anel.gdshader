shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// onda de fogo abrindo em círculo sobre o chão (isométrico 2:1)
uniform float raio = 0.6;
uniform float dur = 0.6;
uniform float grossura = 0.09;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 g = vec2(p.x, p.y * 2.0);
	float d = length(g), a = atan(g.y, g.x);
	vec4 s = vec4(0.0);
	float k = clamp(t / dur, 0.0, 1.0);
	float R = raio * ease3(k);
	if (abs(d - R) < grossura * 3.0) {
		float n = fluxo(vec2(a * 5.0, d * 7.0 - t * 5.0), vec2(t, -t * 2.0));
		soma(s, vec3(1.0, 0.4, 0.02) * exp(-abs(d - R) * 14.0) * 0.6 * (1.0 - k));
		fogo(s, (1.0 - abs(d - R) / (grossura * (1.0 - k) + 0.001) + (n - 0.5) * 2.6) * 0.75 - smoothstep(0.75, 1.0, k));
	}
	COLOR = s * (1.0 - smoothstep(0.85, 1.0, k));
	COLOR *= borda_fina(UV);
}
