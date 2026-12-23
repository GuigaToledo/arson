shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// nuvem dourada voadora: 16 direções (4x4), amassa quando alguém senta, sombra de quem está nela
uniform sampler2D folha_ : filter_linear;
uniform float u_dir = 0.0;
uniform float u_amassa = 0.0;
uniform float u_senta = 0.0;
uniform float u_f = 1.0;
uniform float u_l = 0.468;      // largura do quadro em unidades
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 q = p;
	q.y += 0.03 * u_amassa;
	q *= vec2(1.0 - 0.10 * u_amassa, 1.0 + 0.16 * u_amassa) * (1.0 + 0.012 * sin(T * 5.0 + q.x * 30.0));
	float a = floor(u_dir), k = smoothstep(0.45, 0.55, u_dir - a);
	vec2 uv_ = vec2(0.5) + vec2(q.x, -q.y / 0.75) / u_l, G = vec2(4.0);
	vec4 f = mix(celula(folha_, uv_, G, mod(a, 16.0)), celula(folha_, uv_, G, mod(a + 1.0, 16.0)), k);
	if (u_f < 1.0) f *= smoothstep(1.0 - u_f, 1.12 - u_f, fbm(q * 18.0) + 0.06);
	vec2 e = (q - vec2(0.0, 0.058)) / vec2(0.125, 0.055);
	f.rgb *= mix(vec3(1.0), vec3(0.72, 0.56, 0.42), smoothstep(1.15, 0.55, length(e)) * u_senta);
	COLOR = f;
}
