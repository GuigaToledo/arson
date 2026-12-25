shader_type canvas_item;
// Cabelo, barba, orelha e chifre (assets/classe/pacotes/aparencia.conj). A folha guarda números: R difuso, G brilho, B fração de
// luz fria. A cor vem do personagem.
uniform vec4 cor : source_color = vec4(0.29, 0.17, 0.10, 1.0);
uniform float lustro = 0.35;

vec3 linear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
vec3 tela(vec3 c) { return mix(1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float dif = t.r * t.r * 2.0;
	float bri = t.g * t.g * 3.0;
	vec3 luz = mix(vec3(1.10, 0.95, 0.80), vec3(0.66, 0.76, 1.02), t.b);
	vec3 c = (dif * linear(cor.rgb) + bri * lustro * mix(vec3(0.55), linear(cor.rgb) * 1.6, 0.6)) * luz;
	c = c / (1.0 + 0.18 * max(c.r, max(c.g, c.b)));      // o loiro não estoura
	COLOR = vec4(tela(c), t.a);
}
