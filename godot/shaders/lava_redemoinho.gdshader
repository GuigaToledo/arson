shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// redemoinho de fogo. origem = centro; buraco deixa o miolo livre
uniform float raio = 0.3;
uniform float giro = 3.0;
uniform float buraco = 0.3;
uniform float dur = 2.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float R = raio * ease3(t / (dur * 0.25));
	float forca = smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(dur * 0.55, dur, t));
	vec4 s = vec4(0.0);
	vec2 q = p / max(R, 0.001);
	float d = length(q);
	if (d < 1.9 && forca > 0.0) {
		float a = atan(q.y, q.x) + d * 2.4 - t * giro;
		vec2 uu = vec2(cos(a), sin(a)) * 1.9 + vec2(d * 1.6 - t * 1.5, d * 0.7);
		float n = fluxo(uu, vec2(t * 0.35, -t * 0.5));
		float fio = 1.0 - abs(2.0 * noise(uu * 3.1 + n * 2.5) - 1.0);
		float fino = 1.0 - abs(2.0 * noise(uu * 7.5 + n * 4.0) - 1.0);
		float vao = fluxo(uu * 1.7 + 9.0, vec2(-t * 0.3, t * 0.4));
		float h = (1.0 - d) * 0.85 + (n - 0.5) * 2.7 + (fio - 0.6) * 0.55 + (fino - 0.6) * 0.32 - smoothstep(0.48, 0.72, vao) * 0.55
			- smoothstep(buraco, buraco * 0.3, d) * 1.3 - (1.0 - forca) * 1.1 - smoothstep(1.2, 1.8, d);
		over(s, vec3(0.24, 0.0, 0.025), smoothstep(-0.45, 0.0, h) * 0.7 * forca);
		fogo(s, h * 0.82);
	}
	COLOR = s * borda_quadro(UV);
}
