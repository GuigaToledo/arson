shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// árvore retorcida (render 3D, folha 5x4): 0-9 crescendo, 10 pedra, 11-18 se partindo. origem = pé
uniform sampler2D atlas_arv : filter_linear, repeat_disable;
uniform float u_tam = 0.8;
uniform float u_lado = 1.0;
uniform float u_cresce = 0.5;     // tempo para crescer
uniform float u_pedra0 = 0.9;     // a pedra começa a subir
uniform float u_racha0 = 1.2;     // rachaduras acesas
uniform float u_bum = 1.5;        // se parte
uniform float u_some = 3.0;       // o entulho começa a sumir
uniform float u_sem = 0.0;
const vec3 VERDE = vec3(0.32, 1.0, 0.26);
vec4 quadro_n(vec2 g, float n) {
	n = clamp(n, 0.0, 18.0);
	vec4 c = textureLod(atlas_arv, (vec2(mod(n, 5.0), floor(n / 5.0)) + vec2(g.x, 1.0 - g.y)) / vec2(5.0, 4.0), 0.0);
	return vec4(c.rgb * c.a, c.a);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float k = clamp(t / u_cresce, 0.0, 1.0), cai = t - u_bum, vive = 1.0 - smoothstep(u_some, u_some + 0.7, t);
	k = k * k * (3.0 - 2.0 * k);
	over(s, vec3(0.0), 0.55 * vive * min(1.0, k * 2.0) * smoothstep(1.0, 0.2, length((p - vec2(u_tam * 0.05, 0.0)) / vec2(u_tam * 0.42, u_tam * 0.17))));
	vec2 g = p * vec2(u_lado, 1.0) / (u_tam * vec2(1.0, 1.2)) + vec2(0.5, 0.17);
	if (g.x > 0.004 && g.x < 0.996 && g.y > 0.004 && g.y < 0.996) {
		vec4 f;
		if (cai >= 0.0) {
			float n = cai < 0.07 ? cai / 0.07 : cai < 0.16 ? 1.0 + (cai - 0.07) / 0.09 : cai < 0.28 ? 2.0 + (cai - 0.16) / 0.12 : cai < 0.42 ? 3.0 + (cai - 0.28) / 0.14
				: cai < 0.58 ? 4.0 + (cai - 0.42) / 0.16 : cai < 0.80 ? 5.0 + (cai - 0.58) / 0.22 : 6.0 + min((cai - 0.80) / 0.35, 0.999);
			f = mix(quadro_n(g, 11.0 + floor(n)), quadro_n(g, 12.0 + floor(n)), smoothstep(0.3, 0.7, fract(n)));
			f *= smoothstep(0.004, 0.07, g.x) * smoothstep(0.996, 0.93, g.x);
		} else {
			float n = k * 9.0, ped = clamp((t - u_pedra0) / 0.35, 0.0, 1.0);
			f = mix(quadro_n(g, floor(n)), quadro_n(g, min(floor(n) + 1.0, 9.0)), smoothstep(0.2, 0.8, fract(n)));
			f.rgb *= vec3(0.98, 0.84, 0.72);
			if (ped > 0.0) {
				float hh = (g.y - 0.12) / 0.75 + (fbm(g * vec2(9.0, 12.0) + u_sem) - 0.5) * 0.28, lim = ped * 1.35 - 0.12;
				f = mix(f, quadro_n(g, 10.0), smoothstep(lim + 0.02, lim - 0.02, hh));
				f.rgb += VERDE * f.a * smoothstep(0.07, 0.0, abs(hh - lim)) * 0.75 * step(ped, 0.999);
			}
			float ra = step(u_racha0, t) * (0.55 + 0.45 * step(0.4, hash(vec2(floor(t * 17.0), u_sem))));
			if (ra > 0.0) {
				vec4 q = quadro_n(g, 11.0);
				f = mix(f, q, ra);
				f.rgb += vec3(0.1, 0.5, 0.08) * q.a * smoothstep(0.45, 0.9, q.g - q.r * 0.6) * ra;
			}
		}
		f *= vive;
		s = s * (1.0 - f.a) + f;
	}
	COLOR = s;
	COLOR *= borda_fina(UV);
}
