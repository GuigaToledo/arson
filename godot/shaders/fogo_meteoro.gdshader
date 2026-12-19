shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// meteoro: rocha incandescente com cauda; origem = centro da rocha
uniform vec2 dir = vec2(0.287, -0.958);
uniform float raio = 0.025;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float R = raio, L = R * 11.0;
	float al = dot(p, dir), la = dot(p, vec2(-dir.y, dir.x));
	vec4 s = vec4(0.0);
	if (al < R * 2.5 && al > -L && abs(la) < R * 5.0) {
		float k = clamp(-al / L, 0.0, 1.0);
		float n = fluxo(vec2(al / R * 0.55 + t * 13.0, la / R * 1.1), vec2(t * 4.0, 0.0));
		float fum = 1.0 - abs(la + sin(al * 14.0 + t * 9.0) * R * 0.7 * k) / (R * (1.1 + k * 2.2)) + (n - 0.5) * 2.2;
		over(s, vec3(0.13, 0.05, 0.06), smoothstep(0.0, 0.25, fum) * step(al, 0.0) * (1.0 - k) * 0.7);
		float cauda = al < 0.0 ? (1.0 - abs(la + sin(al / R * 1.7 + t * 22.0) * R * 0.28 * k) / (R * (1.25 - k)) + (n - 0.5) * 2.1 * k) * (1.0 - k * 0.55) : -1.0;
		float cab = 1.0 - length(vec2(al * (al > 0.0 ? 1.0 : 0.6), la)) / (R * 1.65) + (n - 0.5) * 0.9;
		soma(s, vec3(1.0, 0.34, 0.0) * exp(-length(vec2(al * 0.45, la)) / R * 1.1) * 0.5);
		fogo(s, max(cauda * 0.8, cab * 0.95));
		vec2 g = gira(t * 7.0) * p;
		float pedra = length(g) - R * (0.62 + 0.14 * noise(vec2(atan(g.y, g.x) * 3.0, 1.0)));
		vec3 rocha = mix(vec3(0.17, 0.04, 0.03), vec3(1.0, 0.72, 0.12), smoothstep(0.09, 0.0, abs(fbm(g / R * 2.6) - 0.5)));
		rocha = mix(rocha, vec3(1.0, 0.9, 0.45), smoothstep(0.0, R * 0.6, al - R * 0.1));
		over(s, rocha, smoothstep(0.003, -0.003, pedra));
	}
	COLOR = s * borda_quadro(UV);
}
