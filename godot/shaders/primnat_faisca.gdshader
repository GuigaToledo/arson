shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// batida na parede ou no casco: clarão curto e descargas em volta
uniform vec3 cor_ = vec3(0.22, 1.0, 0.52);
uniform float sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float f = exp(-t * 6.0) * smoothstep(0.6, 0.45, t);
	clarao(s, p, mix(cor_, vec3(1.0), 0.6), 14.0, f * 1.1 * smoothstep(0.27, 0.10, length(p)));
	for (int i = 0; i < 6; i++) {
		float fi = float(i), an = fi * 1.05 + 0.3 + sem;
		raioC(s, p, vec2(0.0), vec2(cos(an), sin(an)) * (0.05 + 0.13 * (1.0 - f)), 0.0026, 0.06, f, fi * 7.0 + sem + floor(T * 16.0), cor_);
	}
	COLOR = s * borda_quadro(UV);
}
