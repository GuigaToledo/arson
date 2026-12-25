// Estado do monstro no próprio corpo (fogo, lava, gelo, congelado, água, raio, natureza, pedra, veneno): o desenho sai da
// silhueta do quadro atual, então as chamas lambem o corpo, a geada gruda nele e a água escorre por ele.
// Desenhado por cima do corpo numa cópia do sprite (world/estado_fx.gd).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform vec4 reg = vec4(0.0, 0.0, 1.0, 1.0);      // recorte do quadro na folha (uv)
uniform vec2 quadro = vec2(100.0);                 // tamanho do quadro em pixels
uniform vec2 pe = vec2(50.0, 90.0);                // onde o pé fica no quadro
uniform float alto = 80.0;                         // altura do corpo em pixels da folha
uniform float modo = 0.0;
uniform float forca = 1.0;
uniform float sem = 2.3;
varying vec2 vf;
varying vec4 md;
void vertex() {
	md = COLOR;
	vec2 c = (UV - reg.xy) / reg.zw, s = sign(c - 0.5), fo = alto * vec2(0.24, 0.38);
	VERTEX += s * fo;
	vf = c * quadro + s * fo;
}
float am(sampler2D tex, vec2 f, vec4 rg, vec2 qd) {
	if (f.x < 0.5 || f.y < 0.5 || f.x > qd.x - 0.5 || f.y > qd.y - 0.5) return 0.0;
	return textureLod(tex, rg.xy + f / qd * rg.zw, 0.0).a;
}
#define A(v) am(TEXTURE, (v), reg, quadro)
vec3 brasa(float h) {
	vec3 c = mix(vec3(0.42, 0.02, 0.03), vec3(0.93, 0.13, 0.01), smoothstep(0.04, 0.16, h));
	c = mix(c, vec3(1.0, 0.42, 0.0), smoothstep(0.24, 0.34, h));
	c = mix(c, vec3(1.0, 0.70, 0.04), smoothstep(0.46, 0.56, h));
	c = mix(c, vec3(1.0, 0.90, 0.28), smoothstep(0.66, 0.74, h));
	return mix(c, vec3(1.0, 0.99, 0.82), smoothstep(0.86, 0.98, h));
}
// pedaços de cristal ou placa: x = distância da emenda, y = sorteio do pedaço
vec2 placa(vec2 p) {
	vec2 ip = floor(p), fp = fract(p);
	float d1 = 8.0, d2 = 8.0, id = 0.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)), r = g + sorteio2(ip + g) * 0.9 - fp;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = sorteio(ip + g + 7.0); } else if (d < d2) { d2 = d; }
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
// pontos que sobem (vel > 0) ou caem, um por célula
float pontos(vec2 q, vec2 esc, float vel, float s) {
	vec2 g = q * esc; float col = floor(g.x);
	g.y -= TIME * vel * (0.7 + 0.6 * hash_n(vec2(col, s)));
	vec2 id = vec2(col, floor(g.y)), c = fract(g) - 0.5;
	vec2 r = sorteio2(id + s);
	c -= (r - 0.5) * 0.6;
	return smoothstep(0.17, 0.02, length(c)) * step(0.55, hash_n(id - s));
}
void fragment() {
	vec2 f = vf, q = vec2(f.x - pe.x, pe.y - f.y) / alto;      // q: 0 no pé, 1 na cabeça
	float a = A(f), e = alto * 0.020, T = TIME;
	vec4 o = vec4(0.0);
	float topo = clamp(a - A(f - vec2(0.0, e * 1.5)), 0.0, 1.0), lado = clamp(a - min(A(f - vec2(e, 0.0)), A(f + vec2(e, 0.0))), 0.0, 1.0);
	if (modo < 1.5) {
		// 0 fogo, 1 lava
		float fu = 0.0;
		for (int i = 1; i <= 7; i++) { float w = float(i); fu += A(f + vec2((ns(vec2(q.y * 8.0 - T * 3.4, w * 0.35 + sem)) - 0.5) * w * alto * 0.030, w * alto * 0.042)) * (1.0 - w / 8.0); }
		fu /= 2.7;
		if (fu + a > 0.004) {
			float la = step(0.5, modo), n = fbm(vec2(q.x * 7.5 + sem, q.y * 4.2 - T * 2.7)), n2 = fbm(vec2(q.x * 15.0 - sem, q.y * 7.0 - T * 4.6));
			float pd = smoothstep(0.34, 0.66, ns(q * vec2(4.0, 2.6) + vec2(sem, -T * 0.45)) * 0.65 + ns(vec2(q.x * 6.0 + sem * 2.0, T * 0.7)) * 0.35);
			over(o, vec3(0.030, 0.009, 0.007), a * forca * (0.34 + 0.30 * n));
			vec2 pl = placa(q * 7.0 + sem);
			float v = mix(pow(max(0.0, 1.0 - abs(fbm(q * 6.0 + sem) - 0.47) * 9.0), 2.0), smoothstep(0.16, 0.02, pl.x), la);
			if (la > 0.5) over(o, vec3(0.055, 0.022, 0.018) * (0.6 + pl.y), a * forca * 0.62 * smoothstep(1.1, 0.3, q.y + (n - 0.5) * 0.7));
			o.rgb += vec3(1.0, 0.27, 0.03) * v * a * forca * (0.30 + 0.60 * pd);
			o.rgb += vec3(1.0, 0.36, 0.05) * (topo * 0.55 + lado * 0.40) * forca * (0.25 + pd);
			float h = min(fu, 1.0) * (0.42 + 0.95 * pd) + (n - 0.47) * 1.45 + (n2 - 0.47) * 0.55 - 0.50 - a * 0.26 - la * 0.10;
			over(o, brasa(h * 1.02 - a * 0.10), smoothstep(0.0, 0.10, h) * smoothstep(0.02, 0.10, fu) * forca * mix(0.94, 0.80, a));
			o.rgb += vec3(1.0, 0.28, 0.0) * 0.24 * smoothstep(-0.40, 0.0, h) * (1.0 - smoothstep(0.0, 0.14, h)) * min(1.0, fu * 2.0) * forca;
			o.rgb += vec3(1.0, 0.62, 0.20) * pontos(q, vec2(11.0, 8.0), 5.0, sem) * smoothstep(0.02, 0.2, fu) * forca;
		}
	} else if (modo < 2.5) {
		// 2 lento de gelo: geada subindo dos pés e grudada nas bordas de cima, vapor frio escorrendo
		float fd = 0.0;
		for (int i = 1; i <= 5; i++) { float w = float(i); fd += A(f - vec2((ns(vec2(q.y * 5.0 + T, w * 0.4 + sem)) - 0.5) * w * alto * 0.03, w * alto * 0.034)) * (1.0 - w / 6.0); }
		fd /= 2.0;
		float n = fbm(q * 6.0 + sem), n2 = fbm(q * 19.0 - sem);
		float cv = smoothstep(0.42, 0.72, (1.0 - q.y) * 0.62 * forca + (n - 0.47) * 1.15 + topo * 0.55 + lado * 0.12);
		float ag = pow(max(0.0, 1.0 - abs(ns(q * vec2(15.0, 11.0) + n * 3.0) - 0.5) * 7.0), 2.0);
		over(o, vec3(0.10, 0.34, 0.66), a * 0.30 * forca);
		over(o, mix(vec3(0.42, 0.70, 0.95), vec3(0.95, 0.99, 1.0), smoothstep(0.35, 0.72, n2)), a * cv * 0.88 * forca);
		o.rgb += vec3(0.60, 0.88, 1.0) * a * forca * (ag * (0.12 + 0.40 * cv) + topo * 0.55 + lado * 0.28);
		o.rgb += vec3(1.0) * pontos(q, vec2(13.0, 13.0), 0.0, floor(T * 1.6) + sem) * a * forca * (0.5 + 0.5 * sin(T * 9.0 + q.x * 40.0));
		float nv = fbm(q * vec2(5.0, 7.0) + vec2(sem, T * 0.9));
		over(o, vec3(0.62, 0.84, 1.0), min(fd, 1.0) * (1.0 - a) * smoothstep(0.42, 0.72, nv) * 0.42 * forca);
	} else if (modo < 3.5) {
		// 3 congelado: casca de gelo facetada, mais larga que o corpo, crescendo de baixo para cima
		vec2 pl = placa(q * vec2(5.2, 3.6) + sem), p2 = placa(q * vec2(11.0, 8.0) - sem);
		float R = alto * (0.026 + 0.050 * pl.y), sd = a, me = a;
		for (int i = 0; i < 8; i++) { float g = float(i) * 0.7854; float s = A(f + vec2(cos(g), sin(g)) * R); sd = max(sd, s); me += s; }
		me /= 9.0;
		float so = smoothstep(0.0, 0.10, forca * 1.5 - q.y - pl.y * 0.16), ar = smoothstep(0.075, 0.0, pl.x), a2 = smoothstep(0.10, 0.0, p2.x);
		vec3 c = mix(vec3(0.07, 0.27, 0.58), vec3(0.62, 0.88, 1.0), clamp(pl.y * 0.62 + p2.y * 0.20 + q.y * 0.22, 0.0, 1.0));
		over(o, c, sd * so * mix(0.70, 0.50, a));
		o.rgb += vec3(0.75, 0.95, 1.0) * sd * so * (ar * 0.52 + a2 * 0.12 + topo * 0.3);
		o.rgb += vec3(0.85, 0.97, 1.0) * sd * so * smoothstep(0.50, 0.12, me) * 0.75;
		o.rgb += vec3(1.0) * sd * so * exp(-pow((q.x * 1.3 + q.y * 0.6 - mod(T * 0.55 + sem, 2.6) + 0.7) * 8.0, 2.0)) * 0.42;
		over(o, vec3(0.93, 0.98, 1.0), sd * so * smoothstep(0.55, 0.80, fbm(q * 9.0 + sem) + topo * 0.35 + (0.25 - q.y) * 0.35) * 0.75);
	} else if (modo < 4.5) {
		// 4 encharcado: película de água correndo pelo corpo, fios brilhantes e pingos caindo das bordas
		float fd = 0.0;
		for (int i = 1; i <= 6; i++) { float w = float(i); fd = max(fd, A(f - vec2(0.0, w * alto * 0.028)) * (1.0 - w / 7.5)); }
		float tor = (fbm(q * vec2(4.0, 3.0) + sem) - 0.5) * 0.35, n = fbm(vec2((q.x + tor) * 13.0 + sem, q.y * 3.2 + T * 1.5));
		float fio = pow(max(0.0, 1.0 - abs(n - 0.47) * 8.0), 2.0), n2 = fbm(vec2((q.x + tor) * 26.0 - sem, q.y * 5.0 + T * 2.4)), br = smoothstep(0.60, 0.74, n2);
		over(o, vec3(0.005, 0.055, 0.17), a * 0.42 * forca);
		over(o, vec3(0.02, 0.36, 0.78), a * forca * (0.16 + 0.42 * smoothstep(0.36, 0.62, n)));
		o.rgb += vec3(0.10, 0.62, 0.95) * a * forca * fio * 0.70 + vec3(0.80, 0.97, 1.0) * a * forca * (br * fio * 1.0 + topo * 0.62 + lado * (0.25 + 0.5 * n));
		float pg = smoothstep(0.62, 0.72, ns(vec2(q.x * 30.0 + sem, q.y * 9.0 + T * 7.0))) * fd * (1.0 - a);
		over(o, vec3(0.30, 0.76, 1.0), pg * 0.85 * forca);
		o.rgb += vec3(0.65, 0.92, 1.0) * pg * pg * forca * 0.6;
	} else if (modo < 5.5) {
		// 5 eletrizado: raios finos correndo pela pele e pela borda
		float pa = floor(T * 15.0), ds = 0.0;
		for (int i = 0; i < 8; i++) { float g = float(i) * 0.7854; ds = max(ds, A(f + vec2(cos(g), sin(g)) * alto * 0.045)); }
		ds = max(ds, a);
		vec2 w = q + (vec2(ns(q * 9.0 + pa * 3.1), ns(q * 9.0 - pa * 2.3)) - 0.5) * 0.10;
		float r1 = 1.0 - abs(2.0 * ns(w * 4.2 + vec2(pa * 1.7, sem)) - 1.0), r2 = 1.0 - abs(2.0 * ns(w * 6.5 - vec2(sem, pa * 2.9)) - 1.0);
		float v1 = smoothstep(0.90, 0.985, r1), v2 = smoothstep(0.93, 0.99, r2), pi_ = 0.55 + 0.45 * hash_n(vec2(pa, sem));
		over(o, vec3(0.05, 0.03, 0.16), a * 0.32 * forca);
		o.rgb += vec3(0.42, 0.30, 1.0) * ds * forca * (smoothstep(0.62, 0.97, r1) * 0.42 + smoothstep(0.70, 0.98, r2) * 0.26) * pi_;
		o.rgb += vec3(0.92, 0.93, 1.0) * ds * forca * (v1 + v2 * 0.8);
		o.rgb += vec3(0.55, 0.50, 1.0) * forca * (topo + lado) * (0.25 + 0.55 * pi_);
	} else if (modo < 6.5 || modo > 7.5) {
		// 6 seiva venenosa da Natureza, 8 veneno: veias subindo do pé, crosta de musgo e bolhas
		float ve = step(7.5, modo), n = fbm(q * 6.0 + sem), n2 = fbm(q * 14.0 - sem + vec2(0.0, T * 0.25));
		vec3 cl = mix(vec3(0.42, 0.95, 0.16), vec3(0.62, 1.0, 0.10), ve), es = mix(vec3(0.020, 0.070, 0.012), vec3(0.030, 0.085, 0.004), ve);
		float vv = pow(max(0.0, 1.0 - abs(fbm(q * vec2(5.5, 4.0) + n * 1.2 + sem) - 0.47) * 10.0), 2.0), so = smoothstep(0.0, 0.25, forca * 1.45 - q.y + (n - 0.5) * 0.5);
		over(o, es, a * so * (0.34 + 0.36 * smoothstep(0.42, 0.62, n)));
		over(o, vec3(0.10, 0.27, 0.05), a * so * smoothstep(0.52, 0.66, n2) * (0.55 - 0.35 * ve));
		o.rgb += cl * a * so * (vv * (0.55 + 0.35 * sin(T * 3.0 - q.y * 9.0)) + topo * 0.35 + lado * 0.22);
		float bo = pontos(q, vec2(12.0, 10.0), 1.5, sem);
		o.rgb += cl * bo * a * so * (0.45 + 0.4 * ve);
	} else {
		// 7 atordoado pela Terra: crosta de pedra rachada tomando o corpo a partir do chão, areia escorrendo
		vec2 pl = placa(q * vec2(7.0, 6.0) + sem);
		float n = fbm(q * 8.0 + sem), n2 = fbm(q * 24.0 - sem), al = 0.62 * forca, so = smoothstep(0.02, -0.02, q.y - al - (pl.y - 0.5) * 0.34), fd = 0.0;
		for (int i = 1; i <= 5; i++) { float w = float(i); fd = max(fd, A(f - vec2(0.0, w * alto * 0.030)) * (1.0 - w / 6.0)); }
		vec3 c = mix(vec3(0.13, 0.090, 0.058), vec3(0.50, 0.385, 0.265), clamp(pl.y * 0.6 + n2 * 0.55 - 0.05, 0.0, 1.0));
		over(o, c, a * so * 0.93);
		over(o, vec3(0.018, 0.010, 0.006), a * so * smoothstep(0.10, 0.02, pl.x) * 0.92);
		o.rgb += vec3(0.95, 0.72, 0.42) * a * so * (topo * 0.45 + lado * 0.14 + smoothstep(0.10, 0.16, pl.x) * smoothstep(0.24, 0.16, pl.x) * 0.10);
		over(o, vec3(0.62, 0.48, 0.32), (1.0 - a) * fd * smoothstep(0.55, 0.72, ns(vec2(q.x * 34.0 + sem, q.y * 14.0 + T * 5.0))) * step(q.y, al) * 0.7 * forca);
	}
	COLOR = vec4(o.rgb * md.rgb, o.a) * md.a;
}
