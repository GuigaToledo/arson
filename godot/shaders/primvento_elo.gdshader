shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// raio colorido de um ponto a outro. muda: cada um dos fios troca de cor (cajado alimentando a esfera)
uniform vec2 u_a = vec2(0.0);
uniform vec2 u_b = vec2(0.3, 0.0);
uniform float u_k = 0.0;       // cor (0..4)
uniform float u_w = 0.0085;
uniform float u_dur = 0.3;
uniform bool muda = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	if (muda) for (int i = 0; i < 4; i++) {
		float j = float(i);
		raioC(s, p, u_a, u_b + vec2(cos(j * 1.6), sin(j * 1.6)) * 0.06, 0.0036, 0.12 + 0.04 * j, step(0.3, hash(vec2(floor(T * 14.0), j))) * (1.0 - smoothstep(u_dur * 0.7, u_dur, t)), j * 13.0, matiz(j));
	}
	else raioC(s, p, u_a, u_b, u_w, 0.14, 1.0 - smoothstep(u_dur * 0.4, u_dur, t), 21.0 + u_k, matiz(u_k));
	COLOR = s;
	COLOR *= borda_fina(UV);
}
