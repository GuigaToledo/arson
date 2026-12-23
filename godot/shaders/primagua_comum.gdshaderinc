// Base das primordiais de Água (prompts/previa-primordial-agua-isometrico.html), por cima da Água.
#include "res://shaders/agua_comum.gdshaderinc"
const vec3 SANGUE = vec3(1.0, 0.10, 0.16);
const vec3 NEVE = vec3(0.94, 0.99, 1.0);
vec2 noplano(vec2 p) { return p * vec2(1.0, 2.0); }
vec4 pre(vec4 c) { return vec4(c.rgb * c.a, c.a); }
// pinta uma cor já multiplicada pelo alfa
void por(inout vec4 s, vec4 f, float a) { s.rgb = s.rgb * (1.0 - f.a * a) + f.rgb * a; s.a = s.a * (1.0 - f.a * a) + f.a * a; }
void clarao(inout vec4 s, vec2 p, vec3 k, float r, float f) { if (f > 0.0) s.rgb += k * exp(-length(p) * r) * f; }
vec4 celula(sampler2D tx, vec2 q, vec2 g, float n) {
	if (q.x < 0.004 || q.x > 0.996 || q.y < 0.004 || q.y > 0.996) return vec4(0.0);
	return pre(textureLod(tx, (vec2(mod(n, g.x), floor(n / g.x + 0.001)) + q) / g, 0.0));
}
// mistura os dois quadros vizinhos da folha
vec4 celula2(sampler2D tx, vec2 q, vec2 g, float n, float mx, float o) {
	n = clamp(n, 0.0, mx);
	float a = floor(n);
	return mix(celula(tx, q, g, a + o), celula(tx, q, g, min(a + 1.0, mx) + o), smoothstep(0.2, 0.8, n - a));
}
