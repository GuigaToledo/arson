shader_type canvas_item;
// Véu dos menus: o jogo aparece por trás, desfocado e escuro, com uma névoa violeta bem fraca passando devagar.

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float desfoque = 2.0;      // 0 = nítido; sobe de um em um a cada dobro do borrão
uniform float escuro = 0.70;       // quanto a noite cobre o jogo
uniform float nevoa = 1.0;
uniform vec3 noite = vec3(0.016, 0.018, 0.042);
uniform vec3 violeta = vec3(0.115, 0.080, 0.265);
uniform vec2 lado = vec2(1129.0, 635.0);

float grao(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float onda(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grao(i), grao(i + vec2(1.0, 0.0)), f.x), mix(grao(i + vec2(0.0, 1.0)), grao(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bruma(vec2 p) {
	return onda(p) * 0.55 + onda(p * 2.1 + 7.3) * 0.30 + onda(p * 4.3 + 1.7) * 0.15;
}

void fragment() {
	vec2 passo = SCREEN_PIXEL_SIZE * exp2(desfoque) * 0.9;
	vec3 c = textureLod(tela, SCREEN_UV, desfoque).rgb * 0.28;
	c += textureLod(tela, SCREEN_UV + vec2(passo.x, passo.y), desfoque).rgb * 0.18;
	c += textureLod(tela, SCREEN_UV + vec2(-passo.x, passo.y), desfoque).rgb * 0.18;
	c += textureLod(tela, SCREEN_UV + vec2(passo.x, -passo.y), desfoque).rgb * 0.18;
	c += textureLod(tela, SCREEN_UV + vec2(-passo.x, -passo.y), desfoque).rgb * 0.18;
	// o que sobra do jogo esfria e perde cor, para o texto de cima sempre ler bem
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l) * vec3(0.72, 0.76, 1.05), c, 0.45);
	c = min(c, vec3(0.62));
	vec2 p = UV * lado / 260.0;
	float n = bruma(p + vec2(TIME * 0.020, TIME * -0.008) + bruma(p * 0.7 - TIME * 0.012) * 0.9);
	vec3 cor = mix(c, noite, escuro);
	cor += violeta * smoothstep(0.42, 0.95, n) * 0.55 * nevoa;
	vec2 b = UV - 0.5;
	cor *= 1.0 - dot(b, b) * 0.55;
	cor += (grao(FRAGCOORD.xy) - 0.5) * 0.008;
	COLOR = vec4(cor, COLOR.a);
}
