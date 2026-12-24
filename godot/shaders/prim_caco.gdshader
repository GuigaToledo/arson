shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
#include "res://shaders/prim_palpebra.gdshaderinc"
// lasca da pálpebra voando depois que o olho estoura. origem = centro da lasca
uniform vec2 u_h = vec2(1.0, 0.0);     // de que pedaço do olho ela saiu
uniform float u_tam = 0.36;
uniform float u_giro = 3.0;
uniform float u_dur = 1.9;
uniform float u_sem = 0.0;
void fragment() {
	vec2 w = rota(u_giro * t) * (vec2(vp.x, -vp.y) / u / u_tam);
	float d = length(w) + (noise(w * 7.0 + u_sem * 5.0) - 0.5) * 0.22 - 0.24;
	vec4 q = palp(u_h + w, 1.0);
	float m = smoothstep(0.012, -0.012, d) * (1.0 - smoothstep(u_dur - 0.7, u_dur, t));
	q.rgb *= 1.15;
	q.rgb += cor(0.75) * q.a * smoothstep(-0.07, 0.0, d) * exp(-t * 1.1) * 1.1;
	vec4 s = vec4(0.0);
	por(s, q, m);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
