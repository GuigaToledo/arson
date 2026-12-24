shader_type canvas_item;
// O Rei do Abismo colossal: respira, as asas pesam, a névoa come as pernas e o relâmpago recorta a silhueta.
#include "fogo_comum.gdshaderinc"
uniform float clarao = 0.0;
uniform float meio = 0.5;           // onde fica o corpo na imagem
uniform float vivo = 1.0;           // 0 = só a silhueta
void fragment() {
	float lado = abs(UV.x - meio);
	float asa = smoothstep(0.10, 0.50, lado) * smoothstep(0.78, 0.20, UV.y);
	vec2 q = UV;
	q.y += sin(t * 1.15 - lado * 3.0) * 0.016 * asa + sin(t * 1.15) * 0.0022 * smoothstep(0.75, 0.15, UV.y);
	q.x += (UV.x - meio) * sin(t * 1.15 + 0.4) * 0.010 * asa;
	vec4 c = texture(TEXTURE, q);
	vec3 b = c.rgb;
	float lu = dot(b, vec3(0.45, 0.4, 0.15));
	b = mix(vec3(0.035, 0.007, 0.010) + b * 0.10, b, vivo);
	float br = smoothstep(0.55, 0.95, b.r) * smoothstep(0.25, 0.6, b.r - b.b);
	b *= mix(1.0, 0.85 + 0.55 * fbm(vec2(q.x * 9.0, q.y * 9.0 - t * 0.5)), br);
	b += vec3(1.0, 0.55, 0.42) * clarao * (0.12 + lu * 0.9);
	float nev = smoothstep(0.42, 0.98, UV.y + (fbm(vec2(UV.x * 5.0 + t * 0.06, UV.y * 4.0 - t * 0.09)) - 0.5) * 0.35);
	b = mix(b, vec3(0.33, 0.052, 0.022), nev * 0.80);
	b = mix(b, vec3(0.26, 0.035, 0.018), 0.13);
	COLOR = vec4(b, c.a * COLOR.a);
}
