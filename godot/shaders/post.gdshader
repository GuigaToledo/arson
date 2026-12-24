shader_type canvas_item;
// Pós-processamento do mundo (antes da interface): cor de cinema no tom das referências
// (sombras frias, luz quente, dessaturado), brilho (bloom) nas luzes, neblina baixa se movendo,
// vinheta e granulação fina. "full" = 0 no celular / níveis baixos (só cor e vinheta).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 cam = vec2(0.0);                 // canto da tela, em pontos do mundo
uniform vec2 vista = vec2(1920.0, 1080.0);    // tamanho da tela, em pontos do mundo
uniform float full = 1.0;
uniform float fog_amount = 0.10;
uniform float fog_on = 1.0;
uniform vec3 fog_col = vec3(0.42, 0.44, 0.48);

float hash(vec2 p) { vec3 h = fract(vec3(p.xyx) * 0.1031); h += dot(h, h.yzx + 33.33); return fract((h.x + h.y) * h.z); }
#include "nevoa_comum.gdshaderinc"

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	if (full > 0.5) {
		// brilho: média borrada das áreas claras ao redor
		vec2 px = SCREEN_PIXEL_SIZE * 6.0;
		vec3 b = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			vec2 o = vec2(cos(a), sin(a));
			vec3 s1 = textureLod(screen_tex, uv + o * px, 2.0).rgb;
			vec3 s2 = textureLod(screen_tex, uv + o * px * 2.5, 3.0).rgb;
			b += max(s1 - 0.55, 0.0) + max(s2 - 0.55, 0.0) * 0.8;
		}
		c += b * 0.16;
	}
	if (fog_on > 0.5) {
		// neblina baixa, presa ao mundo (anda com a câmera) e se movendo devagar
		float n = nv_bancos(cam + uv * vista, vec2(TIME * 0.012, TIME * 0.005));
		c = mix(c, fog_col, n * fog_amount);
		c += (hash(FRAGCOORD.xy) - 0.5) * 0.006;   // sem degraus de cor
	}
	// cor: contraste, um pouco menos saturado, sombras azuladas e luzes quentes
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.86);
	c = (c - 0.5) * 1.12 + 0.5;
	c += vec3(-0.012, 0.0, 0.025) * (1.0 - smoothstep(0.0, 0.35, l));
	c += vec3(0.035, 0.015, -0.02) * smoothstep(0.45, 0.9, l);
	// vinheta
	vec2 d = uv - 0.5;
	c *= 1.0 - dot(d, d) * 0.9;
	// granulação fina
	if (full > 0.5) {
		c += (hash(uv * 1000.0 + TIME) - 0.5) * 0.025;
	}
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}
