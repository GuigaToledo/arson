shader_type canvas_item;
// Cardume à flor da água: vultos de peixe nadando em roda, anéis que se abrem e respingos claros. Desenhado num losango de 2 x 1.
uniform vec3 peixe = vec3(0.6, 0.8, 0.9);
uniform float semente = 0.0;

float h1(float n) {
	vec2 p = fract(vec2(n * 0.1031, n * 0.1137) + 0.37);
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, 2.0);
	float r = length(q);
	float t = TIME + semente;
	vec3 cor = vec3(0.0);
	float a = 0.0;
	// vultos
	for (int i = 0; i < 6; i++) {
		float f = float(i);
		float vel = 0.55 + 0.35 * h1(f + 3.0);
		float ang = t * vel * (h1(f) > 0.5 ? 1.0 : -1.0) + f * 1.05;
		float raio = 0.28 + 0.34 * h1(f + 7.0) + 0.06 * sin(t * 0.9 + f * 2.0);
		vec2 c = vec2(cos(ang), sin(ang)) * raio;
		vec2 d = vec2(-sin(ang), cos(ang)) * (h1(f) > 0.5 ? 1.0 : -1.0);
		vec2 l = q - c;
		float x = dot(l, d);
		float y = dot(l, vec2(-d.y, d.x)) + 0.018 * sin(x * 34.0 - t * 11.0 + f) * smoothstep(0.06, -0.12, x);
		float corpo = 0.036 * sqrt(max(0.0, 1.0 - pow(abs(x - 0.02) / 0.105, 2.0)));
		float cauda = (x < -0.07 && x > -0.135) ? (-x - 0.07) * 0.62 : 0.0;
		float m = smoothstep(0.014, -0.006, abs(y) - max(corpo, cauda));
		m *= step(-0.135, x) * step(x, 0.125);
		vec3 k = mix(vec3(0.02, 0.05, 0.08), peixe * 0.75, 0.42 + 0.5 * smoothstep(0.0, 0.03, y));
		cor = mix(cor, k, m * 0.75);
		a = max(a, m * 0.72);
	}
	// anéis que se abrem onde um deles toca a superfície
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float fase = t * 0.42 + f * 0.37;
		float n = floor(fase);
		float k = fract(fase);
		vec2 c = (vec2(h1(n * 3.1 + f * 17.0), h1(n * 5.7 + f * 29.0)) - 0.5) * 0.95;
		float d = length(q - c);
		float an = smoothstep(0.024, 0.0, abs(d - k * 0.34)) + 0.6 * smoothstep(0.018, 0.0, abs(d - k * 0.2));
		an *= (1.0 - k) * (1.0 - k);
		cor = mix(cor, vec3(0.86, 0.95, 1.0), clamp(an, 0.0, 1.0));
		a = max(a, clamp(an, 0.0, 1.0) * 0.8);
		// respingo no começo do anel
		float gota = smoothstep(0.05, 0.0, d) * smoothstep(0.16, 0.0, k);
		cor = mix(cor, vec3(1.0), gota);
		a = max(a, gota);
	}
	float borda = smoothstep(1.0, 0.72, r);
	COLOR = vec4(cor, a * borda * COLOR.a);
}
