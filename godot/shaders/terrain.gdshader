shader_type canvas_item;
// Chão da ilha: mistura texturas reais (ambientCG, CC0) conforme o mapa em texto.
// w0 = grama, terra, areia, calçamento | w1 = floresta, rocha, água, terra amaldiçoada (cemitério)

uniform vec2 map_size = vec2(56.0, 56.0);
uniform sampler2D w0 : filter_linear, repeat_disable;
uniform sampler2D w1 : filter_linear, repeat_disable;
// neve do continente: branco por cima do chão
uniform sampler2D neve : filter_linear, repeat_disable, hint_default_black;
// Poucas unidades de textura (celulares e muitas placas só têm 16 no total):
// cores/normais = [grama_a, terra, areia, calçamento, floresta_a, rocha, grama_b, floresta_b, cemitério] (ambientCG CC0)
// atlas 3x3 (célula = borda + textura); cell_* = (borda, textura) em fração do atlas
uniform sampler2D cores : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normais : filter_linear_mipmap, repeat_disable;
uniform vec2 cell_c = vec2(0.0098, 0.3137);
uniform vec2 cell_n = vec2(0.0185, 0.2963);
uniform float tex_scale = 0.3;
// qualidade (Perf): 0 = leve (sem anti-repetição nem relevo), 1 = média (sem relevo), 2 = completa
uniform int q = 2;
// clima (clima_chao.gd)
uniform float molhado = 0.0;   // 0 a 1: chão encharcado e poças
uniform float nevado = 0.0;    // 0 a 1: neve acumulada
uniform float pingos = 0.0;    // chuva caindo agora
uniform float vento = 0.2;

varying vec2 grid;
varying float na_neve;
uniform float claridade = 0.0;   // 0 = noite, 1 = dia limpo (day_night.gd)

// sem seno: no Vulkan, com sin(p * 127.1 e 311.7, o mesmo ponto dava valores
// diferentes dos dois lados da célula do ruído e o chão aparecia com emendas
#include "sorteio.gdshaderinc"
float hash(vec2 p) { return sorteio(p); }
#include "nevoa_comum.gdshaderinc"
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

const mat2 ROT = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
// g = derivadas do uv do chão (xy = dFdx, zw = dFdy), para o mipmap certo dentro do atlas
vec4 cel(sampler2D s, vec2 cell, float L, vec2 uv, vec4 g) {
	vec2 base = vec2(mod(L, 3.0), floor(L / 3.0)) * (cell.y + cell.x * 2.0) + cell.x;
	return textureGrad(s, base + fract(uv) * cell.y, g.xy * cell.y, g.zw * cell.y);
}
vec3 at(float L, vec2 uv, float m, vec4 g) {
	vec3 c = cel(cores, cell_c, L, uv, g).rgb;
	if (m < 0.01) return c;
	return mix(c, cel(cores, cell_c, L, ROT * uv * 0.71 + vec2(0.37, 0.11), g * 0.71).rgb, m);
}
vec3 atn(float L, vec2 uv, float m, vec4 g) {
	vec3 c = cel(normais, cell_n, L, uv, g).rgb;
	if (m < 0.01) return c;
	return mix(c, cel(normais, cell_n, L, ROT * uv * 0.71 + vec2(0.37, 0.11), g * 0.71).rgb, m);
}

// Gotas batendo: em cada célula nasce um anel que cresce e some. xy = inclinação da água, z = respingo do começo.
vec3 aneis(vec2 p, float k) {
	vec2 c = floor(p);
	vec2 r = sorteio2(c + k);
	float f = TIME * (1.1 + 0.7 * r.y) + r.x * 13.0;
	float u = fract(f);
	vec2 onde = sorteio2(c + vec2(floor(f) * 7.0, k * 3.0));
	if (onde.x > 0.25 + 0.75 * pingos) return vec3(0.0);
	vec2 d = fract(p) - (0.3 + 0.4 * sorteio2(c.yx + vec2(k, floor(f) * 5.0)));
	float l = length(d);
	float x = (l - u * 0.28) / 0.035;
	float some = (1.0 - u) * (1.0 - u);
	float anel = exp(-x * x) * some;
	return vec3(d / max(l, 0.001) * anel * -x * 1.6, exp(-l * l * 900.0) * smoothstep(0.16, 0.0, u) + anel * 0.22);
}

// altura das ondas da água, em três tamanhos que andam para lados diferentes
float ondas(vec2 p) {
	float t = TIME;
	float h = nv_simplex(p * vec2(0.55, 0.7) + vec2(t * 0.10, t * 0.07)) * 0.5;
	h += nv_simplex(ROT * p * 1.35 - vec2(t * 0.16, t * 0.05)) * 0.3;
	h += nv_simplex(ROT * ROT * p * 3.1 + vec2(t * 0.12, -t * 0.22)) * 0.14;
	return h;
}

void vertex() {
	grid = vec2(VERTEX.x / 64.0 + VERTEX.y / 32.0, VERTEX.y / 32.0 - VERTEX.x / 64.0) * 0.5;
}

void fragment() {
	na_neve = 0.0;
	vec2 g = grid;
	vec2 jit = q > 0 ? vec2(vnoise(g * 1.3), vnoise(g * 1.3 + 17.3)) - 0.5 : vec2(0.0);
	vec2 wuv = (g + jit * 0.7) / map_size;
	float n = q > 0 ? vnoise(g * 2.7) * 0.6 + vnoise(g * 8.0) * 0.4 : vnoise(g * 2.7);
	vec4 a = pow(texture(w0, wuv) * (0.7 + n * 0.6), vec4(3.0));
	vec4 b = pow(texture(w1, wuv) * (0.7 + n * 0.6), vec4(3.0));
	float sum = a.r + a.g + a.b + a.a + b.r + b.g + b.b + b.a + 0.0001;
	a /= sum;
	b /= sum;

	vec2 uv = g * tex_scale;
	vec4 gd = vec4(dFdx(uv), dFdy(uv));
	// contra repetição: cada camada mistura a textura com ela mesma girada e em outra escala,
	// por manchas grandes de ruído; grama e floresta ainda alternam entre duas texturas
	float m = q > 0 ? smoothstep(0.3, 0.7, vnoise(g * 0.31 + 5.1)) : 0.0;
	bool rel = q > 1;
	float vg = smoothstep(0.35, 0.65, vnoise(g * 0.17 + 11.0));
	vec3 col = vec3(0.0);
	vec3 nm = vec3(0.0);
	if (a.r + b.r > 0.003) {
		float m2 = q > 0 ? 1.0 - m : 0.0;
		vec3 ga = mix(at(0.0, uv, m, gd), at(6.0, uv, m2, gd), vg);
		col += ga * a.r;
		if (rel) nm += mix(atn(0.0, uv, m, gd), atn(6.0, uv, m2, gd), vg) * (a.r);
		vec3 fo = q > 0 ? mix(at(4.0, uv, m, gd), at(7.0, uv, m2, gd), smoothstep(0.3, 0.7, vnoise(g * 0.23 + 3.0))) : at(4.0, uv, 0.0, gd);
		col += fo * b.r;
		if (rel) nm += atn(4.0, uv, m, gd) * b.r;
	}
	if (a.g > 0.003) { col += at(1.0, uv, m, gd) * a.g; if (rel) nm += atn(1.0, uv, m, gd) * a.g; }
	if (a.b > 0.003) { col += at(2.0, uv, m, gd) * a.b; if (rel) nm += atn(2.0, uv, m, gd) * a.b; }
	if (a.a > 0.003) { col += at(3.0, uv * 1.25, 0.0, gd * 1.25) * a.a; if (rel) nm += atn(3.0, uv * 1.25, 0.0, gd * 1.25) * a.a; }
	if (b.g > 0.003) { col += at(5.0, uv * 0.8, m, gd * 0.8) * b.g; if (rel) nm += atn(5.0, uv * 0.8, m, gd * 0.8) * b.g; }
	if (b.a > 0.003) { col += at(8.0, uv, m, gd) * b.a * 0.85; if (rel) nm += atn(8.0, uv, m, gd) * b.a; }
	nm += vec3(0.5, 0.5, 1.0) * (rel ? b.b : 1.0);
	// sujeira e manchas grandes (quebra a uniformidade) e cor do dark fantasy (menos saturada)
	col *= 1.0 + 0.085 * nv_simplex(g * 0.27 + 2.0) + 0.045 * nv_simplex(g.yx * 0.71 + 9.0);   // manchas sem grade
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(lum), col, 0.86);

	// grama deitando com o vento, e encontro de dois chãos um pouco mais fundo
	if (q > 0) {
		col *= 1.0 + 0.10 * nv_simplex(g * 0.42 - vec2(TIME, TIME * 0.4) * (0.12 + 0.5 * vento)) * (a.r + b.r * 0.4) * (0.35 + vento);
		float maior = max(max(max(a.r, a.g), max(a.b, a.a)), max(max(b.r, b.g), max(b.b, b.a)));
		col *= 1.0 - 0.30 * (1.0 - maior);
	}
	float seco = 1.0 - b.b;
	float alto = dot(col, vec3(0.3, 0.59, 0.11));      // pedra e folha saltam; a junta e a terra ficam embaixo

	// ---- água: fundo que se vê na beira, ondas, reflexo do céu, espuma e brilho
	if (b.b > 0.003) {
		float t = TIME;
		float prof = b.b * 0.4;
		vec2 px = 2.2 / map_size;
		prof += 0.15 * (texture(w1, wuv + vec2(px.x, 0.0)).b + texture(w1, wuv - vec2(px.x, 0.0)).b + texture(w1, wuv + vec2(0.0, px.y)).b + texture(w1, wuv - vec2(0.0, px.y)).b);
		float fundo = smoothstep(0.35, 1.0, prof);
		vec2 inc = vec2(0.0);
		float h = ondas(g);
		if (q > 0) inc = vec2(ondas(g + vec2(0.06, 0.0)) - h, ondas(g + vec2(0.0, 0.06)) - h) / 0.06;
		vec3 pg = vec3(0.0);
		if (pingos > 0.02) { pg = aneis(g * 2.3, 1.0) + aneis(ROT * g * 3.1 + 5.0, 2.0) * 0.7; inc += pg.xy * 1.4; }
		vec3 leito = at(1.0, uv * 1.1 + inc * 0.012, 0.0, gd * 1.1) * vec3(0.42, 0.62, 0.58);
		if (q > 0) {      // luz dançando no fundo raso
			float c1 = 1.0 - abs(nv_simplex(g * 1.5 + inc * 0.12 + vec2(t * 0.16, -t * 0.11)));
			float c2 = 1.0 - abs(nv_simplex(ROT * g * 1.9 - vec2(t * 0.13, t * 0.15)));
			leito += vec3(0.30, 0.42, 0.34) * pow(c1 * c2, 7.0) * claridade;
		}
		vec3 agua = mix(leito, vec3(0.030, 0.125, 0.150), 0.25 + 0.70 * fundo);
		vec3 ceu = mix(vec3(0.14, 0.25, 0.31), vec3(0.32, 0.45, 0.52), smoothstep(-0.5, 0.6, nv_simplex(g * vec2(0.11, 0.16) + inc * 0.10 + t * 0.012)));
		float refl = clamp(0.34 + 0.13 * (inc.x + inc.y) + 0.10 * h, 0.12, 0.60);
		agua = mix(agua, ceu, refl * (0.45 + 0.55 * fundo));
		float brilho = pow(clamp(0.5 + 0.30 * (inc.x * 0.8 + inc.y * 0.6), 0.0, 1.0), 9.0);
		agua += vec3(0.62, 0.70, 0.68) * brilho * 0.55 * smoothstep(0.1, 0.6, nv_simplex(g * 0.9 - t * 0.05) * 0.5 + 0.5);
		// espuma: a onda sobe na margem e se desfaz em renda
		float beira = 1.0 - smoothstep(0.42, 0.80, prof);
		float vai = 0.5 + 0.5 * sin(t * 0.8 + nv_simplex(g * 0.25) * 4.0);
		float linha = smoothstep(0.0, 0.10, b.b - 0.16 - 0.22 * vai) * (1.0 - smoothstep(0.12, 0.46, b.b - 0.16 - 0.22 * vai));
		float renda = smoothstep(0.05, 0.75, 1.0 - abs(nv_simplex(g * 3.3 + inc * 0.2)) * 1.3 - 0.35 * abs(nv_simplex(g * 7.0 - t * 0.1)));
		agua += vec3(0.58, 0.64, 0.62) * clamp(linha * renda * 0.85 + beira * pow(renda, 5.0) * 0.12, 0.0, 1.0);
		agua += vec3(0.55, 0.62, 0.68) * pg.z * 0.5;
		col += agua * b.b;
		nm = mix(nm, vec3(clamp(0.5 - inc * 0.10, 0.2, 0.8), 1.0), b.b);
	}
	// beira molhada da areia e da terra perto da água
	col *= 1.0 - 0.38 * smoothstep(0.03, 0.45, b.b) * seco;

	// ---- chuva: tudo escurece e ganha cor, e a água junta nas partes baixas
	if (molhado > 0.01 && seco > 0.01) {
		float mo = molhado * seco;
		col = mix(col, col * col * 1.1 + col * 0.42, mo * 0.85);
		if (rel) {
			vec3 nn = normalize(nm * 2.0 - 1.0);
			col += vec3(0.42, 0.50, 0.58) * pow(clamp(dot(nn, normalize(vec3(-0.45, -0.55, 0.9))), 0.0, 1.0), 22.0) * 0.16 * mo;
		}
		float baixo = 0.5 + 0.36 * nv_simplex(g * 0.31 + 41.0) + 0.14 * nv_simplex(g * 1.15 + 7.0) + (alto - 0.18) * 0.35 + 0.10 * (a.r + b.r);
		float nivel = molhado * 0.50 - baixo;
		float poca = smoothstep(0.0, 0.035, nivel) * smoothstep(0.55, 0.9, seco);
		if (poca > 0.001) {
			vec3 pg = pingos > 0.02 ? aneis(g * 2.6, 3.0) + aneis(ROT * g * 3.7 + 9.0, 4.0) * 0.7 : vec3(0.0);
			vec2 trem = pg.xy * 0.5 + 0.05 * vec2(nv_simplex(g * 2.0 + TIME * 0.3), nv_simplex(g * 2.0 - TIME * 0.27));
			vec3 ceu = mix(vec3(0.20, 0.26, 0.32), vec3(0.58, 0.67, 0.74), smoothstep(-0.55, 0.65, nv_simplex(g * vec2(0.35, 0.5) + trem * 1.6 + TIME * 0.02)));
			float fdo = smoothstep(0.0, 0.16, nivel);
			vec3 agua = mix(col * 0.55, ceu, 0.52 + 0.30 * fdo + clamp((trem.x + trem.y) * 0.8, -0.2, 0.3));
			agua += vec3(0.62, 0.70, 0.78) * pg.z * 0.55;
			col = mix(col * (1.0 - 0.25 * smoothstep(-0.05, 0.0, nivel)), agua, poca);
			nm = mix(nm, vec3(clamp(0.5 - trem * 0.35, 0.2, 0.8), 1.0), poca);
		}
		if (pingos > 0.02) col += vec3(0.55, 0.62, 0.70) * aneis(g * 2.0 + 3.0, 5.0).z * 0.30 * (1.0 - poca) * seco;
	}

	COLOR = vec4(col, 1.0);
	float nv = texture(neve, wuv).r;
	nv = nv > 0.01 ? smoothstep(0.32, 0.68, nv + (vnoise(g * 2.3) - 0.5) * 0.5) : 0.0;
	if (nevado > 0.01) {      // vai juntando nos cantos, em volta do que é alto, até cobrir tudo
		float onde = 0.5 + 0.30 * nv_simplex(g * 0.38 + 13.0) + 0.16 * nv_simplex(g * 1.3 + 3.0) + (alto - 0.18) * 0.9 + 0.05 * nv_simplex(g * 5.0);
		nv = max(nv, smoothstep(onde - 0.10, onde + 0.12, nevado * 1.15) * smoothstep(0.75, 0.98, seco) * min(1.0, 0.35 + nevado));
	}
	if (nv > 0.01) {
		float monte = nv_simplex(g * 0.45 + 3.7) * 0.6 + nv_simplex(g * 1.4 + 8.1) * 0.3;
		vec2 inc = vec2(0.0);
		if (q > 0) {
			float m1 = nv_simplex((g + vec2(0.15, 0.0)) * 0.45 + 3.7) * 0.6 + nv_simplex((g + vec2(0.15, 0.0)) * 1.4 + 8.1) * 0.3;
			float m3 = nv_simplex((g + vec2(0.0, 0.15)) * 0.45 + 3.7) * 0.6 + nv_simplex((g + vec2(0.0, 0.15)) * 1.4 + 8.1) * 0.3;
			inc = (vec2(m1, m3) - monte) / 0.15;
		}
		float sol = clamp(0.55 + 0.38 * (inc.x * 0.4 - inc.y * 0.9) + 0.18 * monte, 0.0, 1.0);
		vec3 branco = mix(vec3(0.72, 0.79, 0.90), vec3(0.97, 0.98, 1.0), sol);
		branco *= 0.97 + 0.05 * nv_simplex(g * 7.0);
		branco += vec3(0.14) * smoothstep(0.965, 0.995, sorteio(floor(g * 42.0))) * claridade;   // cristais
		COLOR.rgb = mix(COLOR.rgb * (1.0 - 0.25 * smoothstep(0.0, 0.5, nv)), branco, smoothstep(0.1, 0.75, nv) * 0.97);
		nm = mix(nm, vec3(clamp(0.5 - inc * 0.12, 0.3, 0.7), 1.0), nv * 0.8);
		na_neve = nv;
	}
	NORMAL_MAP = nm;
}

// De dia a neve já está quase branca só com o sol: a luz do personagem, das tochas e das magias por cima estourava num
// clarão. Quanto mais claro o dia, menos elas somam na neve; à noite e nos outros chãos nada muda.
void light() {
	float soma = LIGHT_IS_DIRECTIONAL ? 1.0 : 1.0 - 0.86 * na_neve * claridade;
	LIGHT = vec4(LIGHT_COLOR.rgb * LIGHT_ENERGY * COLOR.rgb * max(0.0, dot(NORMAL, LIGHT_DIRECTION)) * soma, LIGHT_COLOR.a);
}
