shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// do entulho nascem musgo e flores; u_pontas > 0: espinhos brotam do buraco no lugar delas. origem = centro
uniform float u_raio = 0.8;
uniform float u_fim = 2.6;
uniform float u_pontas = 0.0;
uniform float u_sem = 11.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, q = p * vec2(1.0, 2.0);
	vec4 s = vec4(0.0);
	float vive = 1.0 - smoothstep(u_fim - 0.8, u_fim, t);
	if (u_pontas > 0.0) {
		for (int i = 0; i < 9; i++) {
			float fi = float(i), an = fi * 0.7 + 0.3, k = ease3((t - fi * 0.03) / 0.25) * vive;
			espinho(s, p, vec2(cos(an) * 0.085, sin(an) * 0.042), normalize(vec2(cos(an) * 0.8, 0.9 + 0.3 * sin(an))), (0.09 + 0.06 * hash(vec2(fi, 3.0))) * k * u_pontas, 0.013, vive, fi * 3.0);
		}
	} else {
		float v = clamp(t / 0.9, 0.0, 1.0), n = fbm(q * 8.0 + 3.0);
		float m = smoothstep(0.40, 0.56, n + v * 0.35 - 0.16) * smoothstep(u_raio * 1.08, u_raio * 0.6, length(q) + (n - 0.5) * 0.4) * v * vive;
		over(s, mix(vec3(0.018, 0.045, 0.014), vec3(0.11, 0.20, 0.055), clamp(noise(q * 90.0) * 0.6 + 0.6 * (fbm(q * 30.0) - 0.2), 0.0, 1.0)), m * 0.92);
		canteiro(s, p, vec2(0.0), u_raio, ease3((t - 0.1) / 1.0), vive, u_sem);
	}
	COLOR = s * borda_quadro(UV);
}
