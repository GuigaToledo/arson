shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/lava_comum.gdshaderinc"
// vulcão (render 3D) que sobe da cratera, escorre lava e afunda. origem = nó; o pé fica em 'pe'
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform float meia = 0.37;   // meia largura do pé
uniform float pe = 0.12;     // quanto o pé fica abaixo da origem
uniform float dur = 6.0;
void fragment() {
	vec2 b = vec2(0.0, -pe);
	vec2 q = vec2(vp.x, -vp.y) / u - b;
	float nasce = ease3(t / 1.4);
	float k = nasce * (1.0 - smoothstep(dur - 1.2, dur, t));
	float erup = smoothstep(0.65, 1.15, t) * (1.0 - smoothstep(dur - 2.3, dur - 1.5, t));
	float calor = clamp(nasce * (0.55 + 0.45 * erup) * (1.0 - smoothstep(dur - 1.6, dur - 0.2, t) * 0.9), 0.0, 1.0);
	vec4 s = vec4(0.0);
	if (k > 0.01) {
		float L = meia * 2.0 / 0.725;
		float x = q.x / (meia * 1.18);
		float chao = -meia * 0.62 * sqrt(clamp(1.0 - x * x, 0.0, 1.0)) + (noise(vec2(q.x * 30.0, 4.0)) - 0.5) * 0.035;
		float fora = smoothstep(-0.006, 0.006, q.y - chao);   // o que está enterrado não aparece
		over(s, vec3(0.0), 0.55 * k * smoothstep(1.3, 0.8, length(vec2(q.x / (meia * 1.2), (q.y + 0.01) / (meia * 0.62)))));
		vec2 g = (q - vec2(0.0, L * 0.156 - (1.0 - k) * meia * 1.15)) / L;
		if (abs(g.x) < 0.497 && abs(g.y) < 0.497) {
			vec2 uv = vec2(g.x + 0.5, 0.5 - g.y);
			vec4 c = texture(atlas, vec2(uv.x * 0.5, uv.y));
			float a = c.a * fora;
			float m = texture(atlas, vec2(uv.x * 0.5 + 0.5, uv.y)).r;
			float viz = 0.0;
			for (int i = 0; i < 6; i++) {
				float an = float(i) * 1.047;
				viz += texture(atlas, vec2((uv.x + cos(an) * 0.014) * 0.5 + 0.5, uv.y + sin(an) * 0.014)).r;
			}
			if (a > 0.01) {
				vec3 cr = c.rgb * (0.62 + 0.25 * erup) * vec3(1.0, 0.86, 0.84);
				vec3 rio = magma(vec2(q.x * 30.0, q.y * 20.0 + t * 2.4), 0.95, t);
				rio = mix(rio, vec3(1.0, 0.9, 0.42), smoothstep(0.75, 1.0, m) * 0.4);
				cr = mix(cr, rio, smoothstep(0.12, 0.6, m) * clamp(calor + 0.1, 0.0, 1.0));
				cr = mix(cr, cr * vec3(0.34, 0.22, 0.22), smoothstep(0.12, 0.6, m) * (1.0 - clamp(calor * 1.4, 0.0, 1.0)));
				over(s, cr, a);
			}
			soma(s, vec3(1.0, 0.36, 0.0) * viz / 6.0 * calor * fora * 0.45);
		}
	}
	COLOR = s * borda_quadro(UV);
}
