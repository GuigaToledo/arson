shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// espinho cuspido voando. origem = a ponta; dir com y para cima
uniform vec2 dir = vec2(1.0, 0.0);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	over(s, vec3(0.7, 0.6, 0.45), smoothstep(0.005, 0.0, abs(dot(p, vec2(-dir.y, dir.x)))) * smoothstep(0.16, 0.0, dot(-p, dir)) * step(0.0, dot(-p, dir)) * 0.6);
	espinho(s, p, -dir * 0.09, dir, 0.11, 0.022, 1.0, 3.0);
	COLOR = s * borda_quadro(UV);
}
