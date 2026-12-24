// Ruído sem grade quadrada (simplex 2D): o ruído comum, de células quadradas, desenhava um xadrez borrado
// na neblina e nas nuvens. Sem sin(), que corta reto nesta placa. Resultado de 0 a 1.
vec2 nv_dir(vec2 p) {
	vec3 k = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	k += dot(k, k.yzx + 33.33);
	return fract((k.xx + k.yz) * k.zy) * 2.0 - 1.0;
}
float nv_simplex(vec2 p) {
	vec2 i = floor(p + (p.x + p.y) * 0.36602540);
	vec2 a = p - i + (i.x + i.y) * 0.21132487;
	vec2 o = a.x > a.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
	vec2 b = a - o + 0.21132487;
	vec2 c = a - 1.0 + 0.42264973;
	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	h = h * h * h * h;
	return dot(h, vec3(dot(a, nv_dir(i)), dot(b, nv_dir(i + o)), dot(c, nv_dir(i + 1.0)))) * 70.0;
}
// p em pontos do mundo; anda = deslocamento. Bancos largos e achatados, como a vista do jogo.
float nv_bancos(vec2 p, vec2 anda) {
	p = p * vec2(0.00075, 0.0013) + anda;
	p += vec2(nv_simplex(p * 0.6 + 3.7), nv_simplex(p * 0.6 + 19.2)) * 0.22;
	mat2 g = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
	float n = nv_simplex(p) * 0.56;
	p = g * p + anda * 0.7 + 5.3;
	n += nv_simplex(p) * 0.28;
	p = g * p + anda * 0.7 + 1.9;
	n += nv_simplex(p) * 0.16;
	return clamp(0.5 + n * 0.62, 0.0, 1.0);
}
