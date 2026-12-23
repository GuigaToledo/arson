shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primluz_comum.gdshaderinc"
// cristal lapidado: 12 faces (duas pirâmides de seis lados), com as de trás vistas por dentro. COLOR = cor
uniform float largura = 0.56;
uniform float gira_ = 1.5;
uniform float tomba = 0.42;
uniform float ext = 3.0;      // meio quadro, em meias alturas do cristal
uniform float px = 0.08;
void fragment() {
	vec2 id;
	vec2 q = peca(UV, id) * ext;
	float ac = id.y / 9.0, giro = TIME * gira_ + id.x * 1.3, g = length(q);
	vec3 k = COLOR.rgb;
	vec4 s = vec4(0.0);
	soma(s, k * exp(-g * 1.56) * (0.20 + 0.55 * ac) * smoothstep(ext, ext * 0.6, g));
	if (abs(q.x) < 1.2 && abs(q.y) < 1.2) {
		float ct = cos(tomba), st = sin(tomba), tn = -9.0, t2 = -9.0, tf = 9.0, tg = 9.0;
		vec3 o = vec3(q.x, -q.y * ct, -q.y * st), d = vec3(0.0, -st, ct), nn = vec3(0.0), nf = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 1.0472 + giro, sy = i < 6 ? 1.0 : -1.0;
			vec3 n = vec3(cos(a) / largura, sy, sin(a) / largura);
			float gd = dot(n, d);
			float tt = (1.0 - dot(n, o)) / (abs(gd) < 1e-4 ? 1e-4 : gd);
			if (gd < 0.0) { if (tt > tn) { t2 = tn; tn = tt; nn = n; } else t2 = max(t2, tt); }
			else { if (tt < tf) { tg = tf; tf = tt; nf = n; } else tg = min(tg, tt); }
		}
		float gr = tf - tn, al = smoothstep(0.0, px * 7.0, gr);
		if (al > 0.0) {
			nn = normalize(nn); nf = normalize(nf);
			vec3 lz = normalize(vec3(-0.45, 0.75, -0.62)), v = -d;
			float di = max(dot(nn, lz), 0.0), fr = pow(1.0 - clamp(dot(nn, v), 0.0, 1.0), 2.5), bt = pow(max(dot(reflect(-lz, nn), v), 0.0), 9.0);
			float dn = max(dot(-nf, normalize(vec3(0.5, -0.35, -0.6))), 0.0), it = 0.5 + 0.5 * sin(dot(nf, vec3(7.0, 11.0, 5.0)) + gr * 3.0);
			vec3 c = k * k * (0.16 + 0.62 * di) + k * (0.30 * dn + 0.34 * it * smoothstep(0.0, 0.9, gr));
			c = mix(c, tom(fract(dot(nn, vec3(0.31, 0.53, 0.27)) + dot(nf, vec3(0.2, 0.4, 0.3)) + giro * 0.05), 0.6), 0.20);
			c += mix(k, vec3(1.0), 0.6) * fr * 0.55 + vec3(bt * 0.55);
			c += mix(k, vec3(1.0), 0.75) * (smoothstep(0.075 + px * 2.0, 0.0, tn - t2) * 0.75 + smoothstep(0.06 + px * 2.0, 0.0, tg - tf) * 0.22);
			c += vec3(1.0) * smoothstep(px * 8.0 + 0.05, 0.0, gr) * 0.25;
			over(s, mix(c, vec3(1.0), ac * (0.45 + 0.35 * it)), al * 0.96);
		}
	}
	estrela4(s, q, 0.42, k, ac * 0.9 * smoothstep(ext, ext * 0.5, g));
	estrela4(s, q - vec2(-0.13, -0.43), 0.26, vec3(1.0), pow(max(0.0, sin(TIME * 2.1 + id.x * 2.4)), 24.0) * 0.8 * smoothstep(ext, ext * 0.5, g));
	COLOR = s * COLOR.a;
}
