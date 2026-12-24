#ifndef SORTEIO
#define SORTEIO
// Sorteio de 0 a 1 com números inteiros. Conta quebrada (fract, sin) a placa arredonda diferente em cada lado da
// célula do ruído, e as peças não encaixam: aparecem quinas retas na névoa, nas chamas e no chão. Inteiro não arredonda.
uvec2 sorteio2u(vec2 p) {
	uvec2 v = floatBitsToUint(p + 0.0) * 1664525u + 1013904223u;
	v ^= v >> 16u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> 16u;
	return v;
}
float sorteio(vec2 p) { return float(sorteio2u(p).x >> 8u) / 16777216.0; }
vec2 sorteio2(vec2 p) { return vec2(sorteio2u(p) >> 8u) / 16777216.0; }
#endif
