// Corpo e crânio do Mago Esqueleto: `chega` de 0 (nada) a 1 (inteiro). No meio, as bordas ardem em fogo verde. `sobe` faz surgir do chão para cima.
shader_type canvas_item;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 quadro = vec2(200.0);
uniform float chega = 1.0;
uniform float sobe = 0.0;
void fragment() {
	vec4 c = COLOR;
	if (chega < 0.999) {
		vec2 u = (UV - reg.xy) / reg.zw;
		float n = fbm(u * quadro * 0.045) * 0.75 + fbm(u * quadro * 0.13 + 7.0) * 0.25;
		float v = chega * 1.35 - 0.12 - mix(n, (1.0 - u.y) * 0.72 + n * 0.30, sobe);
		float borda = smoothstep(0.17, 0.0, v) * step(0.0, v);
		c.rgb = mix(c.rgb, mix(vec3(0.16, 0.72, 0.05), vec3(0.95, 1.0, 0.66), smoothstep(0.09, 0.0, v)), borda);
		c.a *= smoothstep(0.0, 0.02, v);
	}
	COLOR = c;
}
