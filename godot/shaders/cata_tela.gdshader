// Gerado da prévia aprovada (prompts/previa-cataclismo-isometrico.html) para o Cataclismo Primordial: Céu Partido.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/cata_comum.gdshaderinc"
uniform sampler2D tela_ : hint_screen_texture, repeat_disable, filter_linear;
// a tela inteira: onda que entorta o ar, o instante mudo antes do golpe e o clarão
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u + PE;
	vec4 col = vec4(0.0);
	float fx = T - X, du = desdeOnda();
	bool mudo = T > TF && T < X;
	if (du < 0.55 || mudo) {
		vec2 dis = vec2(0.0);
		float peso = 1.0;
		if (du < 0.55) {
			vec2 q = p - CEN;
			float r = length(q * vec2(1.0, 1.3)), R = 1.7 * ease3(du / 0.6);
			peso = exp(-pow((r - R) * 11.0, 2.0));
			dis = q / max(r, 0.01) * peso * 0.030 * 1.7 * (1.0 - du / 0.55) * vec2(u, -u);
		}
		vec2 porpx = vec2(dFdx(SCREEN_UV.x) / max(abs(dFdx(vp.x)), 1e-5), dFdy(SCREEN_UV.y) / max(abs(dFdy(vp.y)), 1e-5));
		vec3 c = textureLod(tela_, SCREEN_UV + dis * porpx, 0.0).rgb;
		if (mudo) {
			float s = (T - TF) / (X - TF), g = dot(c, vec3(0.33));
			c = mix(c, vec3(g * g) * 0.55, 0.96);
			vec2 q = p - PE - vec2(0.0, 0.02);
			c *= smoothstep(-0.1, 0.7 + 0.5 * s, length(q * vec2(1.0, 2.0)) * 0.8 + 0.12);
			c += vec3(1.0) * (exp(-length(q * vec2(1.0, 2.0)) * (60.0 - 30.0 * s)) * 1.6 + exp(-abs(q.y) * (420.0 - 150.0 * s)) * smoothstep(0.25 + 2.4 * s, 0.0, abs(q.x)) * 1.1);
			c += ladoK(q.x * 3.0) * exp(-abs(q.y) * 60.0) * smoothstep(0.2 + 1.8 * s, 0.0, abs(q.x)) * 0.30 * s;
		}
		over(col, c, smoothstep(0.02, 0.15, peso));
	}
	float fl = step(0.0, fx) * exp(-max(fx, 0.0) * 5.5) + 0.13 * exp(-du * 14.0);
	over(col, vec3(1.0, 0.985, 0.96), fl);
	COLOR = col;
}
