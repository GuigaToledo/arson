shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// touceira de cristais (render 3D) que brota do chão com um clarão. origem = pé
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float alt = 0.15;
uniform float lado = 1.0;    // -1 espelha
uniform float dur = 2.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float cresce = ease3(t / 0.17), vive = 1.0 - smoothstep(dur - 0.5, dur, t), L = alt / 0.62;
	vec4 s = vec4(0.0);
	over(s, vec3(0.0, 0.03, 0.09), 0.45 * vive * cresce * smoothstep(1.2, 0.5, length(q / vec2(0.3, 0.13) / L)));
	vec2 g = q * vec2(lado, 1.0) / vec2(mix(0.6, 1.0, cresce), max(cresce, 0.02)) / L - vec2(0.0, 0.19);
	if (abs(g.x) < 0.49 && abs(g.y) < 0.49) {
		vec4 c = textureLod(atlas, vec2(g.x + 0.5, 0.5 - g.y), 0.0);
		over(s, c.rgb * 1.1, c.a * vive);
	}
	soma(s, vec3(0.7, 0.92, 1.0) * exp(-length(q - vec2(0.0, 0.03)) * 16.0) * (1.0 - clamp(t / 0.25, 0.0, 1.0)) * 1.3);
	COLOR = s * borda_quadro(UV);
}
