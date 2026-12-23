// Base das primordiais de Fogo (prompts/previa-primordial-fogo-isometrico.html), por cima de Fogo e Lava.
#include "res://shaders/lava_comum.gdshaderinc"
const vec3 AMBAR = vec3(1.0, 0.42, 0.04);
mat2 rota(float a) { return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))); }
float trecho(float x, float a, float b) { return clamp((x - a) / (b - a), 0.0, 1.0); }
vec2 noplano(vec2 p) { return p * vec2(1.0, 2.0); }
vec4 pre(vec4 c) { return vec4(c.rgb * c.a, c.a); }
// pinta uma cor já multiplicada pelo alfa
void por(inout vec4 s, vec4 f, float a) { s.rgb = s.rgb * (1.0 - f.a * a) + f.rgb * a; s.a = s.a * (1.0 - f.a * a) + f.a * a; }
void escurece(inout vec4 s, float a) { over(s, vec3(0.0), a); }
void explode(inout vec4 s, vec2 p, float R, float tm, float dur, float sem) {
	if (tm < 0.0 || tm > dur) return;
	float k = tm / dur;
	vec2 q = p / (R * (0.35 + 0.75 * ease3(k * 2.2)));
	q.y *= 0.95;
	float d = length(q);
	if (d > 2.0) return;
	float n = fluxo(q * 1.5 + sem - vec2(0.0, k * 1.4), vec2(0.0, -tm * 1.3)), b = 1.0 - abs(2.0 * noise(q * 3.4 + n * 2.6 + sem - vec2(0.0, tm * 2.4)) - 1.0);
	float h = (1.0 - d) * 1.25 + (n - 0.5) * 2.1 + (b - 0.5) * 0.6 - k * k * 2.1 + 0.18 - smoothstep(1.5, 1.9, d);
	float fu = (1.05 - d) * 1.2 + (fluxo(q * 1.2 + sem + 4.0, vec2(0.0, -tm * 0.6)) - 0.5) * 2.2 - abs(k - 0.55) * 1.6 - smoothstep(1.4, 1.9, d);
	over(s, vec3(0.045, 0.016, 0.018) + vec3(0.20, 0.04, 0.01) * clamp(fu, 0.0, 1.0), smoothstep(0.0, 0.5, fu) * 0.8 * smoothstep(0.12, 0.4, k));
	fogo(s, h);
}
