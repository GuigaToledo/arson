shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// sopro de chamas: cone saindo do centro do círculo na direção dir
uniform vec2 dir = vec2(1.0, 0.0);
uniform float comp = 0.9;
uniform float abertura = 0.2;
uniform float dur = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 q = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x)));
	vec4 s = vec4(0.0);
	float alcance = comp * ease3(t / (dur * 0.3));
	float corta = smoothstep(0.65, 1.0, t / dur);
	float ini = corta * corta * comp * 1.15;
	float x = q.x / comp, meia = 0.012 + abertura * pow(max(x, 0.0), 0.85);
	float y = (q.y + sin(q.x * 7.0 - t * 13.0) * 0.025 * x) / meia;
	if (abs(y) < 3.0 && q.x > -0.02 && q.x < comp * 1.35) {
		float n = fluxo(vec2(q.x * 5.0 - t * 7.0, y * 1.6), vec2(-t * 2.0, 0.0));
		float n2 = fluxo(vec2(q.x * 13.0 - t * 15.0, y * 3.4 + sin(q.x * 9.0 - t * 8.0)), vec2(-t * 4.0, t));
		float h = 1.0 - abs(y) + (n - 0.5) * 1.5 * (0.3 + x) + (n2 - 0.5) * 0.9 * (0.2 + x);
		h -= smoothstep(alcance - 0.22, alcance + 0.05, q.x + (n - 0.5) * 0.22) * 2.0 + smoothstep(ini + 0.1, ini - 0.15, q.x + (n2 - 0.5) * 0.18) * 2.0 * step(0.001, corta);
		h -= step(q.x, 0.0) * 3.0;
		float tom = h * (1.05 - 0.45 * x) + 0.14 * smoothstep(0.2, 0.8, sin(y * 5.0 + n * 7.0 - q.x * 11.0 + t * 14.0));
		soma(s, vec3(1.0, 0.36, 0.0) * exp(-abs(y) * 1.6) * smoothstep(-0.02, 0.05, q.x) * smoothstep(alcance + 0.12, alcance - 0.3, q.x) * smoothstep(ini - 0.05, ini + 0.15, q.x + step(corta, 0.0)) * 0.28);
		over(s, cor(tom), smoothstep(-0.02, 0.07, h));
	}
	soma(s, vec3(1.0, 0.9, 0.6) * exp(-length(p) * 20.0) * (1.0 - corta));
	COLOR = s * borda_quadro(UV);
}
