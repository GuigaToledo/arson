shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// escurecimento avermelhado em volta da magia (o "céu em brasa" da prévia) e centelhas riscando
uniform float raio = 1.0;
uniform float dur = 2.0;
uniform bool centelhas = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float forca = smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(dur - 0.8, dur, t));
	vec2 q = vec2(p.x, p.y * (centelhas ? 1.0 : 1.6));
	float d = length(q) / raio;
	vec4 s = vec4(0.0);
	if (d < 1.0 && !centelhas) {
		over(s, vec3(0.09, 0.004, 0.008), 0.55 * (1.0 - smoothstep(0.25, 1.0, d)) * forca);
	} else if (d < 1.0) {
		float a = atan(q.y, q.x) / 6.2832, dd = length(q);
		for (int i = 0; i < 2; i++) {
			float fi = float(i), N = 46.0 + fi * 23.0;
			vec2 g = vec2(fract(a + dd * (0.28 + fi * 0.07) - t * (0.07 + 0.02 * fi)) * N, dd * (9.0 + fi * 4.0) - t * (3.5 + fi * 1.3));
			vec2 id = floor(g), f = fract(g) - 0.5;
			float h = hash(id + fi * 13.0);
			if (h > 0.9) {
				f.x += (hash(id + 2.0) - 0.5) * 0.6;
				soma(s, vec3(1.0, 0.55 + 0.42 * hash(id), 0.12) * smoothstep(0.3, 0.02, length(f * vec2(2.6, 0.8)))
					* forca * (1.0 - smoothstep(0.55, 1.0, d)) * smoothstep(0.03, 0.14, dd));
			}
		}
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
