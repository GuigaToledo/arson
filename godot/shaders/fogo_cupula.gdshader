shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// escudo de chamas: cúpula girando em volta do personagem
uniform float raio = 0.2;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float liga = ease3(t / 0.4);
	vec2 q = p / (raio * liga + 0.0001);
	float d = length(q);
	vec4 s = vec4(0.0);
	if (d < 1.6) {
		vec2 rq = gira(d * 1.7 - t * 3.0) * q;
		float n = fluxo(rq * 2.3, vec2(t * 0.8, -t * 1.4)), n2 = fluxo(rq * 5.0 + 3.0, vec2(-t * 1.7, t));
		float z = sqrt(max(0.0, 1.0 - min(d * d, 1.0)));
		vec2 sp = vec2(atan(q.x, z + 0.2) + t * 3.0, asin(clamp(q.y, -1.0, 1.0)));
		float faixa = sin(sp.x * 4.0 + sp.y * 5.0 + fbm(sp * 2.4 - t) * 6.0);
		float casca = smoothstep(0.5, 0.98, d) * (1.0 - smoothstep(1.0, 1.08, d));
		float fitas = smoothstep(0.3, 0.75, faixa) * (1.0 - smoothstep(0.95, 1.02, d));
		// o meio fica quase limpo para o personagem continuar visível
		over(s, cor(0.3 + 0.4 * fitas + (n2 - 0.5) * 0.4), clamp(casca * 0.7 + fitas * 0.5 * smoothstep(0.2, 0.9, d), 0.0, 0.85));
		fogo(s, (1.0 - abs(d - 1.02) / 0.13 + (n - 0.5) * 2.2 + (n2 - 0.5) + max(q.y, 0.0) * 0.35) * 0.6);
		soma(s, vec3(1.0, 0.55, 0.08) * exp(-abs(d - 1.0) * 9.0) * 0.35);
	}
	COLOR = s * borda_quadro(UV);
}
