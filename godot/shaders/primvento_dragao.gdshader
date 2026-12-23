shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// Colapso: o dragão de vento. Enrolado (3x3, mistura u_n e u_n2) ou voando (6x5, com o borrão dos quadros de trás)
uniform sampler2D folha_ : filter_linear;
uniform bool u_voa = false;
uniform float u_n = 0.0;
uniform float u_n2 = 0.0;
uniform float u_k = 0.0;
uniform float u_s = 1.0;      // tamanho
uniform float u_f = 1.0;
uniform vec3 u_luz = vec3(0.0);
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	vec2 g = p / u_s;
	vec4 c = vec4(0.0);
	if (u_voa) {
		g /= 1.093;
		vec2 q = vec2(g.x + 0.5904, 0.7764 - g.y / 1.1), G = vec2(6.0, 5.0);
		float v = smoothstep(3.0, 9.0, u_n);
		c = celula(folha_, q, G, u_n);
		por(s, celula(folha_, q, G, max(u_n - 2.0, 0.0)), 0.20 * v);
		por(s, celula(folha_, q, G, max(u_n - 1.0, 0.0)), 0.34 * v);
	} else {
		vec2 q = vec2(g.x + 0.5, 0.5 - (g.y - 0.2266) / 0.75);
		c = mix(celula(folha_, q, vec2(3.0), u_n), celula(folha_, q, vec2(3.0), u_n2), smoothstep(0.3, 0.7, u_k));
	}
	if (c.a > 0.004) {
		float ar = pow(1.0 - abs(2.0 * noise(vec2(g.x * 26.0 + g.y * 8.0, g.y * 20.0 - T * 6.0) + fbm(g * 16.0) * 1.5) - 1.0), 6.0), l = dot(c.rgb, vec3(0.33)) / max(c.a, 0.01);
		c.rgb *= 0.46 + 0.74 * l * l;
		c.rgb += c.a * (vec3(0.75, 1.0, 0.95) * ar * 0.16 + u_luz * l * l * 0.9);
	}
	por(s, c, 1.0);
	COLOR = s * u_f;
}
