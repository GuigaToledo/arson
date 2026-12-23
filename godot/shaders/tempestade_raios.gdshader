shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/raio_comum.gdshaderinc"
// raios do Furacão Elétrico: arcos no funil, quedas da nuvem, silêncio com um fio aceso e o raio gigante. origem = pé
uniform float escala = 1.0;
uniform float topo = 0.76;    // altura do centro da nuvem
uniform float bum = 1.4;
uniform bool leve = false;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * escala);
	vec4 s = vec4(0.0);
	float desce = ease3((t - 0.2) / 0.4), implode = clamp((t - bum + 0.4) / 0.26, 0.0, 1.0); implode *= implode;
	float forte = desce * (1.0 - smoothstep(bum - 0.17, bum - 0.08, t)), aperta = mix(1.0, 0.06, implode), d = t - bum;
	float mudo = smoothstep(bum - 0.16, bum - 0.1, t) * (1.0 - step(bum, t));
	float som = 1.0 - smoothstep(0.35, 0.95, length(p * vec2(0.9, 1.0)));
	over(s, vec3(0.0, 0.0, 0.02), 0.5 * mudo * som);
	{   // chuva
		vec2 g = vec2((p.x + p.y * 0.22) * 46.0, p.y * 2.6 + t * 7.0), id = floor(g), f = fract(g) - 0.5;
		soma(s, vec3(0.35, 0.42, 0.6) * step(0.86, hash(id)) * smoothstep(0.22, 0.0, abs(f.x)) * smoothstep(0.5, 0.1, abs(f.y)) * 0.35 * desce * (1.0 - mudo) * som * (1.0 - smoothstep(1.0, 1.7, d)));
	}
	if (forte > 0.0) {
		for (int i = 0; i < 4; i++) {
			float fi = float(i), h = 0.08 + 0.11 * fi, R = (0.07 + 0.30 * pow(h / 0.55, 1.5)) * aperta * 1.15;
			arco(s, p, vec2(sin(h * 5.5 - t * 3.4) * 0.08 * h * aperta, h), R, R * 0.36, 0.0, t * 11.0 + fi * 1.9, 2.6, 0.0036, forte * step(0.35, hash(vec2(fi, floor(t * 10.0)))), 1.0);
		}
		if (!leve) for (int i = 0; i < 2; i++) {
			float fi = float(i), passo = floor(t * 5.0 + fi * 0.5), f = 1.0 - smoothstep(0.15, 0.75, fract(t * 5.0 + fi * 0.5));
			float liga = forte * (1.0 - implode) * smoothstep(0.4, 0.5, t) * f, an = 6.28 * hash(vec2(passo, fi));
			if (liga <= 0.01) continue;
			vec2 pe = vec2(cos(an) * 0.5, sin(an) * 0.25) * (0.6 + 0.4 * hash(vec2(passo, 9.0)));
			raioReal(s, p, vec2(pe.x * 0.65, topo - 0.12), pe, 0.005, 0.10, liga, passo * 3.0 + fi * 11.0);
			estalo(s, p, pe, liga);
		}
	}
	if (mudo > 0.0) descarga(s, p, vec2(0.0, topo - 0.1), vec2(0.0), 0.0018, 0.02, mudo, floor(t * 20.0));
	if (d > 0.0) {
		float cai = 1.0 - smoothstep(0.4, 0.8, d), q = floor(t * 15.0);
		if (cai > 0.0) {
			float y = topo - p.y, dx = abs(p.x - quebra(y * 0.8, q * 5.0) * 0.05 * smoothstep(0.0, 0.1, y) * smoothstep(0.0, 0.1, p.y));
			float dentro = smoothstep(-0.012, 0.01, p.y) * smoothstep(-0.04, 0.04, y), w = 0.030 * cai * (0.8 + 0.4 * hash(vec2(q, 3.0)));
			soma(s, vec3(0.36, 0.2, 1.0) * exp(-dx / (w * 2.6)) * dentro * cai * 0.8);
			over(s, vec3(0.62, 0.66, 1.0), smoothstep(w * 1.25, w * 0.8, dx) * dentro * cai);
			over(s, vec3(1.0), smoothstep(w * 0.85, w * 0.4, dx) * dentro * cai);
			for (int i = 0; i < (leve ? 2 : 4); i++) {
				float fi = float(i);
				raioReal(s, p, vec2((fi - 1.5) * 0.16, topo - 0.04), vec2((fi - 1.5) * 0.05, 0.01 * mod(fi, 2.0)), 0.010, 0.15, cai, 83.0 + fi * 8.0 + q * 3.0);
			}
			estalo(s, p, vec2(0.0), cai);
			float r = length((p - vec2(0.0, 0.03)) * vec2(1.0, 1.7));
			soma(s, vec3(0.75, 0.75, 1.0) * exp(-r * 6.0) * smoothstep(0.6, 0.2, r) * cai * 1.1);
		}
		float fc = 1.0 - smoothstep(0.38, 0.75, d);
		if (fc > 0.0) for (int i = 0; i < (leve ? 6 : 12); i++) {
			float fi = float(i), an = fi * (leve ? 1.0472 : 0.5236) + 0.2;
			descarga(s, p, vec2(0.0), vec2(cos(an), sin(an) * 0.5) * (0.5 + 0.2 * hash(vec2(fi, 6.0))) * ease3(d / 0.2), 0.0052, 0.11, fc, fi * 13.0 + q * 3.0);
		}
		faiscas(s, p, vec2(0.0, 0.03), d, 1.6, 3.0);
	}
	COLOR = s * borda_quadro(UV);
}
