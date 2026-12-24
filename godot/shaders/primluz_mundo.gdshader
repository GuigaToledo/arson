shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// mundo parado: o chão da área perde a cor, com runas imóveis e uma beirada de vidro que entorta o ar
uniform sampler2D tela_ : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D selo;      // R anel externo, G estrelas do meio
uniform float u_raio = 1.3;
uniform float u_b = 0.0;     // até onde a área já chegou
uniform float u_f = 1.0;
float desenho(vec2 q, float a, float canal) { vec2 w = gira(a) * q * 0.48 + 0.5; if (w.x < 0.0 || w.x > 1.0 || w.y < 0.0 || w.y > 1.0) return 0.0; vec4 c = textureLod(selo, w, 0.0); return canal < 0.5 ? c.r : c.g; }
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u, g = plano(p);
	float d = length(g), e = d - u_b;
	vec4 s = vec4(0.0);
	if (e < 0.12 && u_b > 0.01) {
		vec2 dir = g / max(d, 0.001);
		vec2 o = dir * vec2(1.0, -0.5) * 6.0 * exp(-abs(e) * 26.0) * sign(e);      // em pixels
		vec2 uv2 = SCREEN_UV + vec2(o.x * dFdx(SCREEN_UV.x) / max(abs(dFdx(vp.x)), 1e-5), o.y * dFdy(SCREEN_UV.y) / max(abs(dFdy(vp.y)), 1e-5));
		vec3 c = textureLod(tela_, uv2, 0.0).rgb;
		float l = dot(c, vec3(0.30, 0.54, 0.16)), dentro = smoothstep(0.004, -0.004, e);
		c = mix(c, vec3(l) * vec3(0.95, 1.03, 1.13) * 1.14 + 0.012, dentro);
		over(s, c, smoothstep(0.10, 0.05, abs(e)) * (1.0 - dentro) + dentro);
		float f = dentro * smoothstep(0.0, 0.8, t), n = fbm(g * 3.0) * 0.10;
		soma(s, vec3(0.65, 0.9, 1.0) * pow(0.5 + 0.5 * sin((d + n) * 46.0), 16.0) * 0.06 * f * smoothstep(0.05, 0.3, d));
		vec2 q = g / u_raio;
		soma(s, vec3(0.85, 0.98, 1.0) * min(desenho(q, 0.4, 0.0) + desenho(q, 1.1, 1.0) * 0.6, 1.0) * 0.13 * f);
		soma(s, (vec3(0.85, 0.98, 1.0) * exp(-abs(e) * 150.0) * 0.75 + arcoiris(clamp(e / 0.03, -1.0, 1.0)) * smoothstep(0.03, 0.015, abs(e)) * 0.28 + vec3(0.55, 0.85, 1.0) * exp(-abs(e) * 20.0) * 0.09 * smoothstep(0.12, 0.06, e)) * (0.8 + 0.2 * noise(dir * 9.0)));
	}
	COLOR = s * u_f;
	COLOR *= borda_fina(UV);
}
