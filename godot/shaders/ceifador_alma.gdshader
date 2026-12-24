// modo 0 = alma arrancada: o próprio desenho do monstro, translúcido e esticado; modo 1 = caveira da alma solta.
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 quadro = vec2(100.0);
uniform float kres = 1.0;
uniform float modo = 0.0;
uniform float solto = 0.0;                         // 0 = ainda no corpo, 1 = já é só fio
uniform float forca = 1.0;
uniform float sem = 1.0;
const vec2 FOLGA = vec2(30.0);
varying vec2 vf;
void vertex() {
	if (modo < 0.5) {
		vec2 c = (UV - reg.xy) / reg.zw, s = sign(c - 0.5);
		VERTEX += s * FOLGA * kres;
		vf = c * quadro + s * FOLGA;
	}
}
vec4 am(sampler2D tex, vec2 f, vec4 rg, vec2 qd) {
	if (f.x < 0.5 || f.y < 0.5 || f.x > qd.x - 0.5 || f.y > qd.y - 0.5) return vec4(0.0);
	return textureLod(tex, rg.xy + f / qd * rg.zw, 0.0);
}
void fragment() {
	if (modo < 0.5) {
		vec2 f = vf, g = f; float b = 1.0 - f.y / quadro.y;
		g.x += (fbm(vec2(f.y * 0.035 + TIME * 2.4, sem)) - 0.5) * (16.0 + 70.0 * solto) * (1.0 - b * 0.4);
		g.x = quadro.x * 0.5 + (g.x - quadro.x * 0.5) * (1.0 + 3.0 * solto * (1.0 - b));
		vec4 c = am(TEXTURE, g, reg, quadro); float a = 0.0;
		for (int i = 1; i <= 6; i++) a += am(TEXTURE, g + vec2(sin(float(i) * 1.7 + TIME * 3.0) * 2.0, float(i) * -5.0), reg, quadro).a;
		a /= 6.0;
		float l = dot(c.rgb, vec3(0.35, 0.45, 0.2)), ed = clamp(c.a - am(TEXTURE, g + vec2(3.0, 0.0), reg, quadro).a, 0.0, 1.0) + clamp(c.a - am(TEXTURE, g - vec2(3.0, 0.0), reg, quadro).a, 0.0, 1.0);
		float n = fbm(f * 0.045 + vec2(sem, TIME * 1.6)), pe = smoothstep(0.0, 0.45, b + (n - 0.5) * 0.7);
		vec3 k = mix(vec3(0.10, 0.03, 0.26), vec3(0.66, 0.46, 0.98), smoothstep(0.05, 0.80, sqrt(max(l, 0.0)) * (0.6 + 0.8 * n))) * c.a + vec3(0.62, 0.30, 1.0) * ed * 0.8 + vec3(0.26, 0.07, 0.62) * a * (0.4 + n) * 0.7;
		COLOR = vec4(k, 0.30 * c.a) * forca * pe;
	} else {
		vec4 c = texture(TEXTURE, UV); vec2 d = vec2(4.0 / 1024.0, 0.0);
		float n = fbm(UV * vec2(61.0, 7.7) + vec2(sem, TIME * 2.0));
		vec3 k = mix(vec3(0.07, 0.02, 0.20), vec3(0.80, 0.66, 1.0), smoothstep(0.12, 0.95, c.r)) * (0.8 + 0.4 * n) + vec3(0.55, 0.22, 1.0) * (c.a - texture(TEXTURE, UV + d).a * texture(TEXTURE, UV - d).a) * 0.7;
		COLOR = vec4(k * c.a, c.a * 0.85) * forca;
	}
}
