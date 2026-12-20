shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/gelo_comum.gdshaderinc"
// chão congelado: placa, neve acumulando, samambaias de geada e um floco grande. origem = centro
uniform float raio = 0.4;
uniform float dur = 3.0;
uniform float neve = 0.8;      // quanto de neve acumulada
uniform float floco_r = 0.0;   // raio do floco deitado (0 = sem)
uniform float cresce = 0.45;   // tempo para espalhar
uniform float semente = 3.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float liga = ease3(t / cresce);
	float forca = 1.0 - smoothstep(dur - 0.9, dur, t);
	vec4 s = vec4(0.0);
	geada(s, p, vec2(0.0), raio * liga, forca * 0.85);
	samambaia(s, p, vec2(0.0), raio * 1.05 * liga, forca * 0.75, semente);
	monte(s, p, vec2(0.0), raio * 0.82 * ease3(t / (cresce * 2.0)), forca * neve);
	floco(s, p, vec2(0.0), floco_r, t * 0.08, vec2(1.0, 0.5), liga, forca * 0.55, 31.0);
	COLOR = s * borda_quadro(UV);
}
