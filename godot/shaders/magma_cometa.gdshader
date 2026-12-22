shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// cometa de magma: rocha em brasa (render 3D) com cauda de fogo. origem = centro da rocha
uniform vec2 dir = vec2(0.73, -0.68);
uniform float raio = 0.14;
uniform sampler2D atlas : filter_linear, repeat_disable;   // metade esquerda = cor, direita = lava
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float R = raio, L = R * 9.0;
	float al = dot(p, dir), la = dot(p, vec2(-dir.y, dir.x));
	vec4 s = vec4(0.0);
	if (al < R * 2.6 && al > -L && abs(la) < R * 4.5) {
		float kk = clamp(-al / L, 0.0, 1.0);
		float n = fluxo(vec2(al / R * 0.7 + t * 9.0, la / R * 1.5), vec2(t * 3.0, 0.0));
		float fum = 1.0 - abs(la + sin(al * 9.0 + t * 7.0) * R * 0.6 * kk) / (R * (1.4 + kk * 1.6)) + (n - 0.5) * 2.4;
		over(s, vec3(0.11, 0.025, 0.035), smoothstep(0.0, 0.25, fum) * step(al, 0.0) * (1.0 - kk * 0.6) * 0.8);
		float cauda = al < 0.0 ? (1.0 - abs(la + sin(al / R * 1.6 + t * 18.0) * R * 0.35 * kk) / (R * (1.5 - kk)) + (n - 0.5) * 2.4 * kk) * (1.0 - kk * 0.4) : -1.0;
		soma(s, vec3(1.0, 0.36, 0.0) * exp(-length(vec2(al * 0.45, la)) / R * 0.75) * 0.6);
		fogo(s, max(cauda * 0.85, (1.0 - length(vec2(al * (al > 0.0 ? 1.0 : 0.6), la)) / (R * 1.7) + (n - 0.5) * 0.9) * 0.98));
		vec2 g = gira(t * 3.0) * p / (R * 2.75);
		if (abs(g.x) < 0.497 && abs(g.y) < 0.497) {
			vec2 uv = vec2(g.x + 0.5, 0.5 - g.y);
			vec4 c = texture(atlas, vec2(uv.x * 0.5, uv.y));
			float veia = texture(atlas, vec2(uv.x * 0.5 + 0.5, uv.y)).r;
			float quente = smoothstep(-0.3, 0.9, dot(p, dir) / max(length(p), 0.001));
			vec3 cr = c.rgb * (0.8 + 0.5 * quente);
			cr = mix(cr, cor(clamp(0.34 + 0.45 * fbm(g * 9.0 + vec2(t * 1.6, -t)) + 0.3 * quente, 0.0, 1.0)), veia);
			cr += vec3(1.0, 0.42, 0.03) * quente * quente * smoothstep(0.03, 0.6, length(p) / R - 0.55) * 0.85;
			over(s, cr, c.a);
		}
	}
	COLOR = s * borda_quadro(UV);
}
