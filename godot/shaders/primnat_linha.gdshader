shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primnat_comum.gdshaderinc"
// linha de força no chão por onde as colunas sobem
uniform vec2 u_d = vec2(1.0, 0.0);   // direção no plano do chão
uniform float u_l = 0.6;             // meia largura no plano
uniform float u_li = 0.0;            // quanto já correu
uniform float u_f = 0.0;
uniform float u_luz = 0.0;
void fragment() {
	vec2 r = plano(vec2(vp.x, -vp.y) / u, vec2(0.0));
	vec4 s = vec4(0.0);
	float x = dot(r, u_d), y = dot(r, vec2(-u_d.y, u_d.x)), li = smoothstep(u_l * u_li, u_l * u_li - 0.22, abs(x));
	soma(s, vec3(0.05, 0.22, 0.12) * u_luz * exp(-(max(abs(x) - u_l * 0.9, 0.0) + abs(y)) * 4.5));
	soma(s, JADE * li * u_f * (exp(-abs(y + (noise(vec2(x * 18.0, 1.0)) - 0.5) * 0.05) * 60.0) * 1.1 + exp(-abs(y) * 12.0) * 0.22));
	COLOR = s * borda_quadro(UV);
}
