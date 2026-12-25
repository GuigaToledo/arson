shader_type canvas_item;
// Pele, olhos e sobrancelhas sobre o corpo de sempre. A máscara tem o mesmo desenho da folha: R pele, G íris, B sobrancelha.
// "ganho" é a cor da pele dividida pela pele original, em luz linear (1 = não muda nada).
uniform sampler2D mascara : filter_linear;
uniform vec3 ganho = vec3(1.0);
uniform float cinza = 0.0;                          // peles que não são de gente: primeiro perde o alaranjado
uniform vec4 iris : source_color = vec4(0.35, 0.23, 0.12, 1.0);
uniform vec4 pelo : source_color = vec4(0.29, 0.17, 0.10, 1.0);

vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
vec3 tela(vec3 c) { return mix(1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 m = texture(mascara, UV).rgb;
	vec3 c = linear(t.rgb);
	float l = dot(c, vec3(0.30, 0.50, 0.20));
	vec3 p = mix(c, vec3(l) * vec3(1.45, 0.92, 0.62), cinza * 0.6) * ganho;
	p = p / (1.0 + 0.42 * max(0.0, max(p.r, max(p.g, p.b)) - 0.35));      // pele clara não estoura na luz
	c = mix(c, p, m.r);
	c = mix(c, linear(iris.rgb) * (0.35 + l * 5.0), m.g * 0.9);
	c = mix(c, linear(pelo.rgb) * (0.30 + l * 1.3), m.b);
	COLOR = vec4(tela(c), t.a);
}
