shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/vento_comum.gdshaderinc"
// Rajada: esfera de ar em volta do alvo. origem = meio do corpo; frente = a metade que cobre o alvo
uniform float raio = 0.23;
uniform bool frente = false;
uniform float estoura = 1.15;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float junta = ease3((t - 0.1) / 0.7);
	float solta = ease3((t - estoura) / 0.3);
	float bola = junta * (1.0 - smoothstep(estoura + 0.55, estoura + 0.95, t));
	vec4 s = vec4(0.0);
	novelo(s, p, vec2(0.0), raio * (1.25 - 0.25 * junta + 0.45 * solta), bola, frente ? 1.0 : -1.0);
	COLOR = s * borda_quadro(UV);
}
