shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// espinho de rocha negra, aceso por baixo. origem = base no chão
uniform float larg = 0.05;
uniform float alt = 0.18;
uniform float semente = 1.0;
uniform float dur = 3.0;
void fragment() {
	vec2 q = vec2(vp.x, -vp.y) / u;
	float H = alt * ease3(t / 0.25);
	float luz = 1.0 - smoothstep(dur * 0.55, dur, t);
	vec4 s = vec4(0.0);
	float y = q.y / max(H, 0.001);
	if (H > 0.006 && y > -0.2 && y < 1.15 && abs(q.x) < larg * 2.0) {
		float x = q.x / larg - (hash(vec2(semente, 1.0)) - 0.5) * 0.9 * y;
		float dente = abs(fract(y * (1.6 + hash(vec2(semente, 2.0))) + hash(vec2(semente, 5.0))) - 0.5);
		float lado = x < 0.0 ? 0.85 + 0.3 * hash(vec2(semente, 6.0)) : 0.85 + 0.3 * hash(vec2(semente, 7.0));
		float m = (1.0 - y) * lado - abs(x) - dente * 0.42 * min(1.0, (1.0 - y) * 2.0);
		float dentro = smoothstep(-0.012, 0.012, m) * smoothstep(-0.012, 0.012, y + 0.07 * (1.0 - abs(x)));
		float aresta = (hash(vec2(semente, 3.0)) - 0.5) * 0.5 * (1.0 - y) + (abs(fract(y * 2.7 + semente) - 0.5) - 0.25) * 0.3;
		float face = x < aresta ? (x < aresta - 0.38 * (1.0 - y) ? 0.55 : 1.0) : 0.0;
		vec3 c = mix(vec3(0.035, 0.007, 0.014), vec3(0.22, 0.075, 0.07), face) * (0.85 + 0.3 * noise(q * 120.0 + semente));
		c += vec3(1.0, 0.28, 0.0) * (1.0 - smoothstep(-0.05, 0.42, y)) * (0.35 + 0.4 * (1.0 - face)) * luz;
		c += vec3(1.0, 0.45, 0.04) * smoothstep(0.07, 0.0, m) * luz * (1.0 - 0.55 * y);
		c += vec3(0.9, 0.25, 0.02) * smoothstep(0.035, 0.0, abs(x - aresta)) * (1.0 - smoothstep(0.1, 0.8, y)) * luz;
		over(s, c, dentro);
	}
	COLOR = s * (1.0 - smoothstep(dur - 0.4, dur, t));
	COLOR *= borda_fina(UV);
}
