shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
// fileira de chamas baixas no chão. origem = meio da base
uniform float u_meia = 0.4;     // metade da largura
uniform float u_dur = 5.0;
uniform float u_sem = 0.0;
uniform float u_alto = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float y = p.y / (0.20 * u_alto), x = p.x + u_sem * 1.37;
	float m = smoothstep(1.0, 0.72, abs(p.x) / u_meia) * trecho(t, 0.0, 0.2);
	float vida = (1.0 - trecho(t, u_dur - 1.2, u_dur) * 1.25) * (1.0 + 0.55 * exp(-t * 1.6)), tufo = noise(vec2(x * 5.5, u_sem * 5.1 + t * 0.35));
	float n = fluxo(vec2(x * 8.5 + sin(y * 4.0 - t * 5.0 + u_sem) * 0.18, y * 1.25 - t * 2.5 + u_sem * 4.0), vec2(0.0, -t * 0.8)), l = fluxo(vec2(x * 21.0, y * 2.2 - t * 4.6), vec2(t * 0.3, 0.0));
	float h = m * vida * (-0.28 + 1.62 * tufo) * smoothstep(1.2, 0.75, y) - smoothstep(0.60, 1.15, y) * 2.2 - abs(y + 0.02) * (y < 0.0 ? 4.0 : 1.02) + (n - 0.5) * 1.45 + (l - 0.5) * (0.6 + 1.3 * max(y, 0.0)) - 0.10 - (1.0 - m) * 1.2;
	vec4 s = vec4(0.0);
	fogo(s, h * 0.95);
	COLOR = s * borda_quadro(UV);
}
