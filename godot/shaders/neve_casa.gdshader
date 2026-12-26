shader_type canvas_item;
// Neve em cima dos telhados: a máscara (feita com o prédio em 3D) diz o que está virado para cima.
#include "nevoa_comum.gdshaderinc"
uniform sampler2D mascara : filter_linear_mipmap, hint_default_black;
uniform float nevado = 0.0;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float m = min(texture(mascara, UV).r, textureLod(mascara, UV, 3.0).r * 1.25);      // o topo fino de cada pedra da parede não conta
	float solta = 0.5 + 0.30 * nv_simplex(p * 0.011) + 0.20 * nv_simplex(p * 0.045 + 5.0);
	float n = smoothstep(solta - 0.20, solta + 0.15, m * nevado * 1.45);
	// a telha ainda marca por baixo da neve
	float lum = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	vec3 branco = mix(vec3(0.50, 0.58, 0.74), vec3(0.76, 0.82, 0.93), clamp(0.45 + lum * 0.9 + 0.22 * nv_simplex(p * 0.02 + 9.0), 0.0, 1.0));
	COLOR.rgb = mix(COLOR.rgb, branco, n * 0.94);
}
