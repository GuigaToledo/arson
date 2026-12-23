shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Caos: a esfera que paira sobre a zona, as fitas em volta e os raios que brigam na superfície e são cuspidos
uniform sampler2D folha_ : filter_linear;
uniform float u_s = 0.52;
uniform float u_surto = 0.0;
uniform float u_y = 0.27;       // altura da esfera acima do nó
uniform float u_f = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u - vec2(0.0, u_y);
	vec4 s = vec4(0.0);
	vec3 ck = matiz(floor(T * 5.0));
	float S = u_s;
	if (S > 0.02) {
		vec2 g0 = p / S;
		for (int i = 0; i < 4; i++) { float fi = float(i); meiaFita(s, p, vec2(0.0), S * (0.45 + 0.03 * fi), S * (0.16 + 0.06 * fi), fi * 0.8 + T * 0.6, -T * (6.0 + fi) + fi * 2.0, 2.2, 0.0055, 0.6, -1.0); }
		clarao(s, p, ck, 7.0, 0.20 + 0.5 * u_surto);
		float r = length(g0);
		over(s, vec3(0.012, 0.004, 0.026), exp(-max(r - 0.34, 0.0) * 9.0) * 0.55 * smoothstep(1.1, 0.7, r));
		if (r < 0.62) {
			vec2 g = g0;
			float a = atan(g.y, g.x);
			g *= 1.0 + (0.035 + 0.035 * u_surto) * sin(a * 3.0 + T * 5.0) + 0.025 * sin(a * 5.0 - T * 7.3) * (0.6 + u_surto);
			g += (vec2(noise(g * 7.0 + T * 1.7), noise(g * 7.0 + 9.0 - T * 1.9)) - 0.5) * 0.05;
			vec2 q = vec2(g.x + 0.5, 0.5 - g.y), G = vec2(6.0, 4.0);
			float n = mod(T * 9.0, 12.0), i = floor(n), k = smoothstep(0.15, 0.85, n - i), i2 = mod(i + 1.0, 12.0);
			vec4 l = mix(celula(folha_, q, G, i), celula(folha_, q, G, i2), k), b = mix(celula(folha_, q, G, i + 12.0), celula(folha_, q, G, i2 + 12.0), k);
			float al = l.a;
			if (al > 0.01) {
				float lu = l.r / al, fr = b.r / al;
				vec3 c = mix(vec3(0.006, 0.003, 0.016), vec3(0.21, 0.12, 0.33), pow(smoothstep(0.12, 1.0, lu), 2.0)) + vec3(0.03, 0.0, 0.07) * smoothstep(0.5, 0.2, lu);
				float z = floor(a * 1.6 + 5.0 + T * 1.3 + fbm(g * 6.0) * 2.0), qq = floor(T * 11.0);
				vec3 m = matiz(z), m2 = matiz(z + 2.0);
				float ac = 0.16 + 0.80 * step(0.55, hash(vec2(z, qq))) + 0.7 * u_surto;
				c += m * pow(fr, 3.4) * ac * 0.95 + mix(m2, vec3(1.0), 0.55) * pow(fr, 10.0) * ac * 0.85 + m * exp(-r * r * 16.0) * u_surto * 0.35;
				over(s, c, al);
			}
		}
		for (int i = 0; i < 4; i++) { float fi = float(i); meiaFita(s, p, vec2(0.0), S * (0.45 + 0.03 * fi), S * (0.16 + 0.06 * fi), fi * 0.8 + T * 0.6, -T * (6.0 + fi) + fi * 2.0, 2.2, 0.0055, 0.6, 1.0); }
		for (int i = 0; i < 5; i++) {
			float j = float(i), q = floor(T * 7.0 + j * 0.31), an = 6.283 * hash(vec2(q, j)), bn = an + 1.4 + 2.2 * hash(vec2(q, j + 3.0));
			raioC(s, p, vec2(cos(an), sin(an)) * S * 0.33, vec2(cos(bn), sin(bn)) * S * 0.31, 0.0023, 0.11, u_f * step(0.35, hash(vec2(q, j + 7.0))) * (1.0 - smoothstep(0.4, 0.95, fract(T * 7.0 + j * 0.31))), j * 13.0, matiz(j + q));
		}
		for (int i = 0; i < 6; i++) {
			float j = float(i), q = floor(T * 4.0 + j * 0.23), an = 6.283 * hash(vec2(q, j + 11.0));
			vec2 e = vec2(cos(an), sin(an));
			raioC(s, p, e * S * 0.34, e * vec2(1.0, 0.8) * (0.30 + 0.24 * hash(vec2(q, j + 5.0))), 0.0044, 0.17, u_f * step(0.38, hash(vec2(q, j + 3.0))) * (1.0 - smoothstep(0.25, 0.8, fract(T * 4.0 + j * 0.23))), j * 23.0 + q, matiz(q + j * 2.0));
		}
	}
	COLOR = s * u_f * borda_quadro(UV);
}
