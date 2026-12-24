shader_type canvas_item;
// Vale de lava: o que é brasa na pintura pulsa e corre; o ar treme de calor; relâmpago clareia a pedra.
#include "fogo_comum.gdshaderinc"
uniform float clarao = 0.0;
uniform float brasa = 1.0;
uniform float sombra = 0.0;         // serras: escurece e avermelha com a distância
void fragment() {
	vec2 q = UV;
	float ch = smoothstep(0.52, 0.70, UV.y) * (1.0 - sombra);
	q.x += sin(UV.y * 190.0 - t * 5.0) * 0.00035 * ch + (noise(vec2(UV.x * 60.0, UV.y * 90.0 - t * 1.6)) - 0.5) * 0.0011 * ch;
	vec4 c = texture(TEXTURE, q);
	vec3 b = c.rgb / max(c.a, 0.001);
	float m = smoothstep(0.30, 0.85, b.r) * smoothstep(0.16, 0.45, b.r - b.b);
	float n = fbm(vec2(q.x * 15.0 + t * 0.10, q.y * 34.0 - t * 0.34));
	b *= mix(vec3(1.0), vec3(1.0, 0.66, 0.30), smoothstep(0.55, 1.0, b.g) * m);      // o branco-amarelo vira laranja
	b *= mix(1.0, (0.42 + 1.25 * n) * brasa, m);
	b += vec3(1.0, 0.24, 0.03) * m * pow(n, 3.0) * 0.9 * brasa;
	b += b * vec3(1.6, 1.1, 1.1) * clarao * (1.0 - m);
	b = mix(b, vec3(0.16, 0.022, 0.016), sombra * (0.35 + 0.45 * smoothstep(0.2, 0.62, UV.y)));
	COLOR = vec4(b, c.a);
}
