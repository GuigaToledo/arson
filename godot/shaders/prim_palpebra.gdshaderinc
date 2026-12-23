// pálpebras de rocha do Olho da Ruína: 8 quadros abrindo (folha 2x4)
uniform sampler2D tex_olho : filter_linear, repeat_disable;
vec4 palp(vec2 g, float o) {
	vec2 w = vec2(g.x / 3.7 + 0.5, 0.5 - (g.y - 0.06) / 2.4667);
	if (w.x < 0.003 || w.x > 0.997 || w.y < 0.003 || w.y > 0.997) return vec4(0.0);
	float k = o < 0.12 ? o / 0.12 : o < 0.26 ? 1.0 + (o - 0.12) / 0.14 : o < 0.42 ? 2.0 + (o - 0.26) / 0.16 : o < 0.58 ? 3.0 + (o - 0.42) / 0.16 : o < 0.74 ? 4.0 + (o - 0.58) / 0.16 : o < 0.88 ? 5.0 + (o - 0.74) / 0.14 : 6.0 + (o - 0.88) / 0.12;
	k = clamp(k, 0.0, 7.0);
	float a = floor(k), b = min(a + 1.0, 7.0);
	vec2 e = vec2(0.5, 0.25);
	return mix(pre(textureLod(tex_olho, (vec2(mod(a, 2.0), floor(a / 2.0)) + w) * e, 0.0)), pre(textureLod(tex_olho, (vec2(mod(b, 2.0), floor(b / 2.0)) + w) * e, 0.0)), smoothstep(0.25, 0.75, k - a));
}
