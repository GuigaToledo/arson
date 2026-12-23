shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// Singularidade: núcleo negro com o aro de luz e as placas de terra que se fecham em planeta. lado_ -1 = metade de trás, 1 = da frente
uniform sampler2D folha_ : filter_linear;
uniform float lado_ = 1.0;
uniform float u_y = 0.33;
uniform float u_r = 0.08;
uniform float u_n = 0.0;
uniform float u_esm = 0.0;
uniform float u_disco = 1.0;
uniform float u_fim = 0.0;
uniform float u_sil = 0.0;
uniform float u_forca = 0.0;
void disco(inout vec4 s, vec2 p, float R, float f) {
	if (f <= 0.0 || R < 0.004) return;
	vec2 q = rot(0.20) * p / R;
	float r = length(q);
	if (r > 4.2) return;
	if (lado_ < 0.0) {
		float n = fbm(q / max(r, 0.01) * 2.4 + vec2(T * 1.2, r * 7.0)), w = smoothstep(0.95, 1.08, r) * smoothstep(1.75, 1.12, r + (n - 0.5) * 0.5);
		over(s, mix(VIO * 0.9, vec3(1.0, 0.93, 1.0), smoothstep(1.5, 1.08, r)), w * f);
		soma(s, VIO * exp(-max(r - 1.0, 0.0) * 1.5) * 0.55 * f * smoothstep(4.2, 2.6, r));
	}
	vec2 e = q * vec2(1.0, 4.4);
	float d = length(e);
	if ((lado_ > 0.0) == (q.y > 0.0) || d < 0.5) return;
	float a = atan(abs(e.y), e.x), n = noise(vec2(d * 13.0, a * 1.2 - T * 3.4)) * 0.6 + 0.4 * noise(vec2(d * 29.0, a * 2.0 - T * 5.0)), w = smoothstep(1.15, 1.45, d) * smoothstep(3.5, 1.7, d + (n - 0.5) * 1.2);
	vec3 k = mix(vec3(0.36, 0.10, 0.95), vec3(1.0, 0.55, 0.95), smoothstep(2.9, 1.9, d));
	k = mix(k, vec3(1.0, 0.98, 0.94), smoothstep(2.1, 1.35, d + (0.5 - n) * 0.8));
	over(s, k * (0.65 + 0.7 * n), clamp(w * f * (0.55 + 0.45 * n), 0.0, 1.0));
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u - vec2(0.0, u_y);
	vec4 s = vec4(0.0);
	disco(s, p, u_r * 1.18, u_disco * (1.0 - u_sil));
	float S = 0.74 * (1.0 - 0.94 * u_esm * u_esm);
	vec4 c = celula(folha_, vec2(0.5) + vec2(p.x, -p.y) / S, vec2(8.0), floor(u_n));
	c.rgb *= 0.42 + dot(c.rgb, vec3(0.4)) + 0.9 * u_esm;
	if (lado_ > 0.0) c.rgb += c.a * VIO * (u_esm * 1.3 + 0.10 * u_fim * (1.0 + sin(T * 20.0)));
	por(s, c, 1.0 - u_sil);
	if (lado_ < 0.0) {
		float r = length(p);
		over(s, vec3(0.004, 0.0, 0.012), smoothstep(u_r + 0.0025, u_r - 0.0025, r) * (1.0 - u_sil));
		soma(s, vec3(0.9, 0.7, 1.0) * exp(-abs(r - u_r) * 190.0) * 0.9 * (1.0 - u_sil) * step(0.004, u_r));
	} else {
		for (int i = 0; i < 3; i++) {
			float fi = float(i), pa = floor(T * 9.0 + fi * 0.3), an = 6.283 * hash_n(vec2(pa, fi));
			raioC(s, p, vec2(cos(an), sin(an)) * 0.15, vec2(cos(an + 1.2), sin(an + 1.2)) * 0.17, 0.0024, 0.10, u_forca * step(0.55 - 0.4 * u_fim, hash_n(vec2(pa, fi + 3.0))) * (1.0 - fract(T * 9.0 + fi * 0.3)), fi * 9.0 + pa, VIO);
		}
		soma(s, VIO * 0.18 * u_forca * exp(-length(p) * 5.0));
	}
	COLOR = s * borda_quadro(UV);
}
