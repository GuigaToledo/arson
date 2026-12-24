shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/agua_comum.gdshaderinc"
// Jato d'Água: duas correntes torcidas num miolo grosso. origem = boca do cajado; ponta e cauda em unidades (y para cima)
uniform vec2 ponta = vec2(0.1, 0.0);
uniform vec2 cauda = vec2(0.0, 0.0);
uniform float forca = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	fita(s, p, cauda, ponta, 0.055, 0.012, 0.0, forca, t);
	fita(s, p, cauda, ponta, 0.022, 0.065, 0.0, forca, t);
	fita(s, p, cauda, ponta, 0.018, 0.065, 3.14, forca, t);
	COLOR = s;
	COLOR *= borda_fina(UV);
}
