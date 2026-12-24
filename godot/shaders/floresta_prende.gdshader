shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
#include "res://shaders/floresta_raiz.gdshaderinc"
// três galhos com espinhos enrolando o alvo; depois viram pedra e racham em verde. origem = pés
uniform sampler2D atlas_raiz : filter_linear, repeat_disable;
uniform float u_tam = 1.0;
uniform float u_pedra0 = 0.4;
uniform float u_racha0 = 0.7;
uniform float u_sem = 0.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_tam);
	vec4 s = vec4(0.0);
	float k = ease3(t / 0.3);
	for (int i = 0; i < 3; i++) {
		float fi = float(i), kk = clamp(k * 2.0 - fi * 0.45, 0.0, 1.0), sg = i == 1 ? -1.0 : 1.0, y = 0.055 + fi * 0.068, w = 0.074 + 0.007 * fi;
		if (kk <= 0.0) continue;
		raiz_arco(s, atlas_raiz, p, vec2(-w * sg, y + 0.018), vec2(0.0, y - 0.052), vec2(w * sg, y + 0.040), 0.24, 0.050 - 0.004 * fi, 0.0, kk, fi * 2.0 + u_sem, 1.0, 0.8);
	}
	float sobe = clamp((t - u_pedra0) / 0.3, 0.0, 1.0) * 1.3 - 0.1, hh = p.y / 0.3;
	s.rgb = mix(s.rgb * 0.85, vec3(dot(s.rgb, vec3(0.4, 0.4, 0.2))) * 1.25 * vec3(1.0, 0.99, 0.95), smoothstep(hh - 0.05, hh + 0.05, sobe));
	s.rgb += VERDE * s.a * 0.2 * step(u_racha0, t) * (0.5 + 0.5 * step(0.4, hash(vec2(floor(t * 17.0), u_sem))));
	COLOR = s;
	COLOR *= borda_fina(UV);
}
