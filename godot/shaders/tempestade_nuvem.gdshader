shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
#include "res://shaders/tempestade_folha.gdshaderinc"
// nuvem de tempestade girando (render 3D volumétrico: R = luz, G = clarão de dentro, B = alfa). origem = centro
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float vao = 1.3;
uniform float bum = 1.4;
uniform float dur = 3.4;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	float nasce = ease3(t / 0.4), forca = nasce * (1.0 - smoothstep(dur - 0.8, dur, t));
	float mudo = smoothstep(bum - 0.16, bum - 0.1, t) * (1.0 - step(bum, t)), cai = step(bum, t) * (1.0 - smoothstep(bum + 0.35, bum + 0.8, t));
	vec2 g = p / (vec2(vao, vao * 0.625) * mix(0.8, 1.0, nasce));
	vec4 s = vec4(0.0);
	if (abs(g.x) < 0.495 && abs(g.y) < 0.49) {
		vec4 c = folhaMix(atlas, g, t * 11.0, vec2(4.0));
		float a = smoothstep(0.10 + 0.5 * (1.0 - forca), 0.62 + 0.35 * (1.0 - forca), c.b) * forca, l = mix(0.4, c.r, smoothstep(0.1, 0.6, c.b));
		vec3 cr = mix(vec3(0.010, 0.010, 0.026), vec3(0.33, 0.33, 0.47), smoothstep(0.22, 0.86, l)) * (0.7 + 0.5 * smoothstep(-0.35, 0.35, g.y));
		vec3 r;
		for (int i = 0; i < 3; i++) { float fi = float(i); r[i] = step(0.55, hash(vec2(floor(t * (10.0 - fi)), fi + 1.0))) * hash(vec2(floor(t * (27.0 - fi * 2.0)), fi + 4.0)); }
		float br = mix(mix(r.x, r.z, smoothstep(-0.2, -0.02, g.x)), r.y, smoothstep(0.04, 0.2, g.x)) * (1.0 - mudo) + cai, gd = c.g * smoothstep(0.1, 0.5, c.b);
		cr += vec3(0.30, 0.22, 0.85) * gd * br * 0.75 + vec3(0.75, 0.75, 0.8) * smoothstep(0.35, 1.1, gd) * l * br * 0.8;
		over(s, cr, a);
	}
	COLOR = s * borda_quadro(UV);
}
