shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
#include "res://shaders/floresta_raiz.gdshaderinc"
// a raiz gigante num salto: sai do chão em u_a, passa por cima (puxada para u_c) e mergulha em u_b
uniform sampler2D atlas_raiz : filter_linear, repeat_disable;
uniform vec2 u_a;
uniform vec2 u_c;
uniform vec2 u_b;
uniform float u_cab = 0.0;
uniform float u_esc = 0.135;
uniform float u_de = 0.0;
uniform float u_ate = 1.0;
uniform float u_furo = 0.0;      // buraco escuro onde ela atravessa o alvo (meio da curva)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 meio = (u_a + u_b) * 0.25 + u_c * 0.5;
	over(s, vec3(0.012, 0.004, 0.003), smoothstep(0.058, 0.040, length((p - meio) * vec2(1.0, 1.15)) + (noise(p * 60.0) - 0.5) * 0.02) * u_furo);
	raiz_arco(s, atlas_raiz, p, u_a, u_c, u_b, u_cab, u_esc, u_de, u_ate, t * 30.0, 1.0, 1.0);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
