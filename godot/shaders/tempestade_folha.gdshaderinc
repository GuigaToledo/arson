// folhas de quadros das peças 3D (ferramentas/sprites3d/tempestade_pecas.py): o giro fecha a volta
vec4 folhaQ(sampler2D tx, vec2 g, float n, vec2 grade) {
	n = mod(n, grade.x * grade.y);
	return textureLod(tx, (vec2(mod(n, grade.x), floor(n / grade.x)) + vec2(g.x + 0.5, 0.5 - g.y)) / grade, 0.0);
}
vec4 folhaMix(sampler2D tx, vec2 g, float n, vec2 grade) { return mix(folhaQ(tx, g, floor(n), grade), folhaQ(tx, g, floor(n) + 1.0, grade), fract(n)); }
