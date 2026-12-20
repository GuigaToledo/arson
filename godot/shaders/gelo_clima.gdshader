shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// ar em volta: modo 0 = frio escurecendo; 1 = flocos caindo na área; 2 = rajadas de neve e redemoinho. origem = centro
uniform float raio = 0.6;
uniform float dur = 2.0;
uniform int modo = 0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float forca = clamp(t / 0.3, 0.0, 1.0) * (1.0 - smoothstep(dur - 0.6, dur, t));
	vec4 s = vec4(0.0);
	if (modo == 0) {
		float d = length(p * vec2(1.0, 1.4)) / raio;
		over(s, vec3(0.015, 0.045, 0.11), smoothstep(1.0, 0.3, d) * forca * 0.45);
	} else if (modo == 1) {
		for (int i = 0; i < 26; i++) {
			float fi = float(i), k = fract(t * (0.3 + 0.2 * hash(vec2(fi, 41.0))) + hash(vec2(fi, 42.0)));
			vec2 o = vec2((hash(vec2(fi, 43.0)) - 0.5) * raio * 1.8 - k * 0.14 + 0.03 * sin(t * 2.0 + fi),
				raio * 0.75 - k * raio * 0.95 + (hash(vec2(fi, 45.0)) - 0.5) * raio * 0.4);
			floco(s, p, o, 0.014 + 0.026 * hash(vec2(fi, 44.0)), t * (0.5 + fi * 0.11), vec2(1.0, 0.65 + 0.35 * abs(sin(t + fi))), 1.0,
				forca * smoothstep(1.0, 0.8, k) * smoothstep(0.0, 0.1, k), fi * 5.0);
		}
	} else {
		float R = raio;
		rastro_neve(s, p, vec2(-R, R * 0.45), vec2(R * 0.75, R * 0.04), 0.05, 0.11, forca * 0.45);
		rastro_neve(s, p, vec2(-R * 0.9, -R * 0.02), vec2(R * 0.85, -R * 0.38), 0.04, 0.09, forca * 0.55);
		vec2 q = plano(p, vec2(0.0, 0.08));
		float d = length(q) / R, a = atan(q.y, q.x) + d * 1.4 - t * 3.2;
		float n = fluxo(vec2(cos(a), sin(a)) * 2.2 + vec2(d * 1.2 - t * 1.2, d), vec2(t * 0.3, -t * 0.4));
		float h = (n - 0.5) * 2.6 + 0.35 - abs(d - 0.85) * 3.0;
		over(s, mix(vec3(0.45, 0.68, 0.95), NEVE, smoothstep(0.2, 0.7, h)), smoothstep(0.0, 0.45, h) * forca * 0.35);
	}
	COLOR = s * borda_quadro(UV);
}
