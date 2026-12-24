shader_type canvas_item;
render_mode blend_premul_alpha;
// Fumaça baixa que corre entre as camadas da abertura.
#include "fogo_comum.gdshaderinc"
uniform vec3 tom : source_color = vec3(0.45, 0.07, 0.025);
uniform float forca = 0.7;
uniform float corre = 0.05;
uniform float semente = 0.0;
void fragment() {
	vec2 p = UV * vec2(4.5, 1.9) + semente;
	float n = fluxo(p + vec2(t * corre, 0.0), vec2(t * corre * 0.6, t * 0.03));
	float a = smoothstep(0.36, 0.95, n) * smoothstep(0.0, 0.45, UV.y) * smoothstep(1.0, 0.55, UV.y) * forca;
	vec3 c = mix(tom * 0.35, tom, smoothstep(0.4, 0.9, n));
	COLOR = vec4(c * a, a) * COLOR.a;
}
