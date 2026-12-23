shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Aceleração: vento subindo em volta do corpo e penas de raio que se soltam. chao = riscos varridos no piso
uniform bool chao = false;
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (chao) {
		varrido(s, p, vec2(0.0), 0.26, 0.75, 5.0);
		over(s, vec3(0.0, 0.01, 0.03), 0.28 * smoothstep(0.34, 0.10, length(p * vec2(1.0, 2.0)) + (noise(p * 20.0) - 0.5) * 0.05));
	} else {
		for (int i = 0; i < 4; i++) { float fi = float(i), q = fract(T * 0.9 + fi * 0.25); fita(s, p, vec2(0.0, 0.01 + 0.26 * q), 0.085 + 0.03 * sin(q * 3.0), 0.038, 0.0, -T * 11.0 + fi * 2.0, 3.0, 0.008, sin(3.1416 * q) * 0.9, 1.0); }
		for (int i = 0; i < 4; i++) {
			float fi = float(i), q = fract(T * 0.55 + hash(vec2(fi, 2.0))), l = mod(fi, 2.0) * 2.0 - 1.0, an = fi + T * 2.0;
			vec2 o = vec2(l * (0.08 + 0.14 * hash(vec2(fi, 5.0))) + 0.03 * sin(q * 7.0 + fi), 0.37 - 0.26 * q), e = vec2(cos(an), sin(an)) * 0.018;
			descarga(s, p, o - e, o + e, 0.0016, 0.05, sin(3.1416 * q) * 0.55, fi * 9.0 + floor(T * 12.0));
		}
		clarao(s, p - vec2(0.0, 0.21), vec3(0.30, 0.32, 1.0), 9.0, 0.14);
	}
	COLOR = s * u_f * borda_quadro(UV);
}
