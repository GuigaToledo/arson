shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primvento_comum.gdshaderinc"
// cauda da nuvem: segue o caminho voado, afina e solta gomos. pts = caminho (unidades), do mais novo ao mais velho
uniform vec2 pts[21];
uniform float u_f = 1.0;
uniform float u_e = 0.81;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec4 s = vec4(0.0);
	float me = 9.0, mk = 0.0, ml = 0.0, mr = 1.0, L = 0.0;
	vec2 a = pts[0];
	for (int i = 1; i <= 20; i++) {
		float k = float(i) / 20.0;
		vec2 b = pts[i], ab = b - a, w = p - a;
		float q = dot(ab, ab), h = q > 1e-9 ? clamp(dot(w, ab) / q, 0.0, 1.0) : 0.0, kk = k - (1.0 - h) / 20.0;
		vec2 e = w - ab * h;
		float r = 0.072 * u_e * pow(max(1.0 - kk, 0.0), 0.75) * (0.80 + 0.34 * noise(vec2((T - kk * 0.95) * 7.0, 2.0))), m = length(e) / max(r, 0.0008);
		if (m < me) { me = m; mk = kk; mr = r; ml = dot(e, vec2(-0.35, 0.94)) / max(r, 0.0008); }
		L += sqrt(q);
		a = b;
	}
	float vis = u_f * smoothstep(0.05, 0.16, L);
	if (vis > 0.0) {
		float tp = T - mk * 0.95, borda = 1.0 + (noise(vec2(tp * 12.0, ml > 0.0 ? 1.0 : 6.0)) - 0.5) * 0.42;
		if (me < borda + 0.4) {
			float px = 0.0014 / max(mr, 0.002), m = me / borda, l = ml * 0.82 + 0.34 + 0.20 * (noise(vec2(tp * 8.0, ml * 1.4)) - 0.5);
			vec3 k = ouro(l);
			float o1 = smoothstep(0.09, 0.03, abs(ml - 0.34 * sin(tp * 6.0) - 0.10)), o2 = smoothstep(0.08, 0.03, abs(ml + 0.42 + 0.18 * sin(tp * 8.0 + 2.0))), o3 = smoothstep(0.07, 0.02, abs(ml - 0.62 - 0.10 * sin(tp * 5.0 + 1.0)));
			k = mix(k, vec3(0.74, 0.48, 0.14), max(max(o1, o2), o3) * smoothstep(0.36, 0.52, noise(vec2(tp * 4.5, 3.0 + floor(ml * 2.0)))) * 0.62);
			k = mix(k, vec3(0.66, 0.40, 0.10), smoothstep(0.87 - px, 1.0 - px * 0.5, m) * 0.75);
			over(s, k, smoothstep(1.0 + px, 1.0 - px, m) * smoothstep(1.02, 0.55 + 0.45 * noise(vec2(ml * 4.0 + tp, tp * 6.0)), mk + 0.10));
		}
		for (int i = 0; i < 10; i++) {      // gomos encostados na nuvem
			float fi = float(i), v = 1.0 - fi / 10.0, h = hash(vec2(fi, 4.0)), h2 = hash(vec2(fi, 9.0));
			int j = int(v * 10.0);
			vec2 a_ = pts[j], d_ = a_ - pts[j + 1];
			if (length(d_) < 0.0004) continue;
			d_ = normalize(d_);
			float rr = (0.050 + 0.016 * h) * u_e * pow(1.0 - v * 0.80, 1.1);
			gomo(s, p, a_ + vec2(-d_.y, d_.x) * (mod(fi, 2.0) * 2.0 - 1.0) * rr * (0.35 + 0.55 * h2) + vec2(0.0, 0.006 * sin(T * 4.0 + h * 9.0)), rr, 1.0);
		}
		for (int i = 0; i < 6; i++) {       // os que se soltam no fim da cauda
			float fi = float(i), q = fract(T * 1.1 + fi / 6.0), c = floor(T * 1.1 + fi / 6.0);
			vec2 o = pts[int(mix(4.0, 20.0, q))] + vec2(hash(vec2(fi, c)) - 0.5, hash(vec2(fi + 4.0, c)) - 0.5) * 0.10 + vec2(0.0, 0.03 * q);
			gomo(s, p, o, 0.020 * (1.0 - q) * (0.4 + 0.9 * hash(vec2(fi, 3.0))), 1.0);
		}
	}
	COLOR = s * vis;
	COLOR *= borda_fina(UV);
}
