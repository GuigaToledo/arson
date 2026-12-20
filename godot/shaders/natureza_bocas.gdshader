shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/natureza_comum.gdshaderinc"
// as duas plantas carnívoras que se erguem atrás do alvo e mordem. origem = os pés do alvo
uniform float dur = 2.6;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float surge = ease(t / 0.6), some = 1.0 - smoothstep(dur - 0.6, dur, t);
	float bote = seg(0.9, 1.05) * (1.0 - seg(1.3, 1.6)) + seg(1.75, 1.9) * (1.0 - seg(2.1, 2.3));
	vec2 b1 = mix(vec2(-0.2, 0.3), vec2(-0.08, 0.22), bote), b2 = mix(vec2(0.22, 0.24), vec2(0.09, 0.17), bote);
	vec2 h1 = mix(vec2(-0.13, 0.0), b1, surge), h2 = mix(vec2(0.15, -0.01), b2, surge);
	cipo(s, p, vec2(-0.13, -0.01), h1, 0.028, 0.04, surge, some, 0.5, 77.0);
	cipo(s, p, vec2(0.15, -0.02), h2, 0.025, 0.04, surge, some, 0.5, 83.0);
	vec2 miolo = vec2(0.0, 0.18);
	boca(s, p, h1, 0.085 * surge, atan(miolo.y - h1.y, miolo.x - h1.x) + 3.14159, 1.0 - bote * 0.85, some);
	boca(s, p, h2, 0.072 * surge, atan(miolo.y - h2.y, miolo.x - h2.x) + 3.14159, 1.0 - bote * 0.85, some);
	COLOR = s * borda_quadro(UV);
}
