// Peças comuns do Necromancer (prompts/previa-necromancer-isometrico.html). Ruído sem sin(): ver memória dos quadrados.
float hash_n(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_n(i), hash_n(i + vec2(1.0, 0.0)), f.x), mix(hash_n(i + vec2(0.0, 1.0)), hash_n(i + vec2(1.0, 1.0)), f.x), f.y); }
float fbm(vec2 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { v += a * ns(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p; a *= 0.5; } return v; }
// beirada irregular da cova: 1 = na borda; q já dividido pelo raio, y para cima
float borda(vec2 q, float s) { float l = max(length(q), 0.0001); vec2 d = q / l; return l + (ns(d * 2.6 + s) - 0.5) * 0.42 + (ns(d * 8.0 + s * 3.0) - 0.5) * 0.16; }
void over(inout vec4 o, vec3 c, float a) { a = clamp(a, 0.0, 1.0); o = vec4(c * a + o.rgb * (1.0 - a), a + o.a * (1.0 - a)); }
