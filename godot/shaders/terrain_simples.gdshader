shader_type canvas_item;
// Chão de segurança (app Android depois de fechar sozinho): só cores por terreno, sem texturas.
uniform vec2 map_size = vec2(56.0, 56.0);
uniform sampler2D w0 : filter_linear, repeat_disable;
uniform sampler2D w1 : filter_linear, repeat_disable;
// neve do continente: branco por cima do chão
uniform sampler2D neve : filter_linear, repeat_disable, hint_default_black;
varying vec2 grid;
varying float na_neve;
uniform float claridade = 0.0;   // 0 = noite, 1 = dia limpo (day_night.gd)

uniform float molhado = 0.0;
uniform float nevado = 0.0;

void vertex() {
	grid = vec2(VERTEX.x / 64.0 + VERTEX.y / 32.0, VERTEX.y / 32.0 - VERTEX.x / 64.0) * 0.5;
}

void fragment() {
	na_neve = 0.0;
	vec2 wuv = grid / map_size;
	vec4 a = texture(w0, wuv);
	vec4 b = texture(w1, wuv);
	float s = a.r + a.g + a.b + a.a + b.r + b.g + b.b + b.a + 0.0001;
	vec3 col = vec3(0.24, 0.3, 0.15) * a.r + vec3(0.33, 0.26, 0.18) * a.g + vec3(0.6, 0.53, 0.38) * a.b
		+ vec3(0.38, 0.36, 0.33) * a.a + vec3(0.16, 0.22, 0.12) * b.r + vec3(0.32, 0.31, 0.3) * b.g
		+ vec3(0.06, 0.15, 0.17) * b.b + vec3(0.2, 0.2, 0.17) * b.a;
	COLOR = vec4(col / s * (1.0 - 0.35 * molhado * (1.0 - b.b / s)), 1.0);
	float nv = smoothstep(0.32, 0.68, max(texture(neve, wuv).r, nevado * 0.6 * (1.0 - b.b / s)));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.82, 0.86, 0.93), nv);
	na_neve = nv;
}

// De dia a neve já está quase branca só com o sol: a luz do personagem, das tochas e das magias por cima estourava num
// clarão. Quanto mais claro o dia, menos elas somam na neve; à noite e nos outros chãos nada muda.
void light() {
	float soma = LIGHT_IS_DIRECTIONAL ? 1.0 : 1.0 - 0.86 * na_neve * claridade;
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * COLOR.rgb * max(0.0, dot(NORMAL, LIGHT_DIRECTION)) * soma, LIGHT_COLOR.a);
}
