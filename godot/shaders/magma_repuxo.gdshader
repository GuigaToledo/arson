shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// coluna de lava rasgada saindo da cratera. origem = boca
uniform float dur = 3.2;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float k = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(dur - 0.7, dur, t));
	vec4 s = vec4(0.0);
	float pulso = 0.82 + 0.18 * sin(t * 7.3) * sin(t * 3.1);
	float h = q.y / (0.7 * pulso * (0.35 + 0.65 * k));
	float larg = 0.06 + 0.13 * h;
	float x = q.x + (noise(vec2(q.y * 9.0 - t * 5.0, 1.0)) - 0.5) * 0.07 * h;
	if (k > 0.0 && q.y > -0.04 && abs(x) < 0.42) {
		vec2 g = vec2(x * 14.0, q.y * 7.0 - t * 6.0);
		float n = fbm(g + vec2(fbm(g * 1.9) * 1.1, 0.0));
		float cheio = 1.25 - abs(x) / max(larg, 0.02) - h * 0.85 + (n - 0.5) * 2.6;
		if (cheio > 0.0) {
			float quente = clamp(cheio * 0.55 + (1.0 - h) * 0.45 + (n - 0.5) * 0.9, 0.0, 1.0);
			vec3 c = mix(vec3(0.42, 0.03, 0.01), vec3(1.0, 0.3, 0.0), smoothstep(0.1, 0.45, quente));
			c = mix(c, vec3(1.0, 0.72, 0.08), smoothstep(0.45, 0.72, quente));
			c = mix(c, vec3(1.0, 0.97, 0.7), smoothstep(0.74, 0.98, quente));
			float crosta = smoothstep(0.62, 0.75, fbm(g * 2.3 + 4.0)) * smoothstep(0.25, 0.7, h);
			c = mix(c, vec3(0.12, 0.02, 0.015), crosta * 0.85);
			over(s, c, smoothstep(0.0, 0.09, cheio) * k);
		}
		soma(s, vec3(1.0, 0.36, 0.0) * exp(-length(vec2(x * 2.6, q.y - 0.16)) * 4.5) * 0.3 * k);
	}
	COLOR = s * borda_quadro(UV);
}
