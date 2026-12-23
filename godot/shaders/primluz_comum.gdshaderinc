// Base das primordiais de Luz (prompts/previa-primordial-luz-isometrico.html).
#include "res://shaders/fogo_comum.gdshaderinc"
const vec3 TURQ = vec3(0.16, 0.95, 0.86);
const vec3 OURO = vec3(1.0, 0.74, 0.26);
const vec3 VIO = vec3(0.52, 0.24, 1.0);
vec2 plano(vec2 p) { return p * vec2(1.0, 2.0); }
vec3 tom(float h, float sat) { vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); return mix(vec3(1.0), k, sat); }
vec3 arcoiris(float x) { return tom(clamp(x * 0.5 + 0.5, 0.0, 1.0) * 0.80, 0.88); }
void estrela4(inout vec4 s, vec2 p, float r, vec3 k, float f) {
	if (f <= 0.0) return;
	vec2 q = abs(p) / r;
	if (q.x + q.y > 9.0) return;
	float d = length(q);
	soma(s, (k * exp(-d * 1.8) * 0.9 + vec3(1.0) * exp(-d * 5.0) + mix(k, vec3(1.0), 0.6) * (exp(-q.y * 16.0 - q.x * 0.75) + exp(-q.x * 16.0 - q.y * 0.95))) * f * smoothstep(9.0, 5.0, q.x + q.y));
}
// Peças desenhadas por primluz_fx.gd (classe Pontos): cada uma guarda o número (x) e a intensidade (y, 0..9)
// em dezenas do UV; o resto é a posição de -1 a 1.
vec2 peca(vec2 uv01, out vec2 id) { id = floor(uv01 / 10.0 + 0.5); return uv01 - id * 10.0; }
