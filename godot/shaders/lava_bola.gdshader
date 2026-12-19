shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// bloco de magma voando, com cauda e duas fitas torcidas. origem = centro; dir = rumo (y para cima)
uniform float raio = 0.07;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float cauda = 0.3;     // comprimento atrás
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float R = raio, L = cauda + 0.001;
	float al = dot(p, dir), la = dot(p, vec2(-dir.y, dir.x)), k = clamp(-al / L, 0.0, 1.0);
	float d = length(p);
	vec4 s = vec4(0.0);
	float liga = smoothstep(0.0, 0.3, cauda / max(R * 4.0, 0.001));
	fita(s, p, -dir * L, vec2(0.0), R * 0.3, R * 0.85, 0.0, liga, t);
	fita(s, p, -dir * L, vec2(0.0), R * 0.22, R * 0.85, 3.14, liga, t);
	if (al < 0.0 && al > -L) {
		float n = fluxo(vec2(al / R * 1.1 - t * 9.0, la / R * 1.7), vec2(t * 2.0, 0.0));
		float h = 1.0 - abs(la + sin(al * 24.0 + t * 15.0) * R * 0.28 * k) / (R * (1.15 - k * 0.6)) + (n - 0.5) * 2.4 * k - 0.05;
		fogo(s, h * 0.86);
	}
	soma(s, vec3(1.0, 0.45, 0.0) * exp(-d / R * 1.2) * 0.75);
	vec2 g = gira(t * 7.0) * p;
	float borda = R * (1.0 + (fbm(vec2(atan(g.y, g.x) * 2.5, t * 3.0)) - 0.5) * 0.7);
	if (d < borda + 0.02) {
		over(s, magma(g / R * 3.2, 0.5, t), smoothstep(borda, borda - 0.006, d));
		over(s, vec3(1.0, 0.85, 0.3), smoothstep(0.012, 0.0, abs(d - borda + 0.006)));
	}
	COLOR = s * borda_quadro(UV);
}
