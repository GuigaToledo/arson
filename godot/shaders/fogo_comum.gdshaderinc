// Base das magias de Fogo (estilo anime). Coordenadas em "unidades" (~altura do personagem = 0,28),
// com y para cima. Saída pré-multiplicada: over() pinta por cima, soma() acrescenta brilho.
uniform float t = 0.0;
uniform float u = 330.0;     // pixels por unidade
varying vec2 vp;
void vertex() { vp = VERTEX; }

float hash(vec2 p) { vec3 h = fract(vec3(p.xyx) * 0.1031); h += dot(h, h.yzx + 33.33); return fract((h.x + h.y) * h.z); }
// sorteio do ruído sem sin(): com sin()*43758 a placa arredondava diferente em cada lado da célula e o fogo
// saía com cortes retos
float hash_n(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_n(i), hash_n(i + vec2(1.0, 0.0)), f.x), mix(hash_n(i + vec2(0.0, 1.0)), hash_n(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 3; i++) { v += a * noise(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p; a *= 0.5; }
	return v * 1.08;
}
float fluxo(vec2 p, vec2 v) {
	vec2 w = vec2(fbm(p + v * 0.6), fbm(p + vec2(5.2, 1.3) - v * 0.4));
	return fbm(p + w * 1.9 + v);
}
float ease3(float x) { x = clamp(x, 0.0, 1.0); return 1.0 - pow(1.0 - x, 3.0); }
mat2 gira(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }
vec3 cor(float h) {
	vec3 c = vec3(0.42, 0.02, 0.03);
	c = mix(c, vec3(0.93, 0.13, 0.01), smoothstep(0.04, 0.16, h));
	c = mix(c, vec3(1.0, 0.42, 0.0), smoothstep(0.24, 0.34, h));
	c = mix(c, vec3(1.0, 0.70, 0.04), smoothstep(0.46, 0.56, h));
	c = mix(c, vec3(1.0, 0.90, 0.28), smoothstep(0.66, 0.74, h));
	c = mix(c, vec3(1.0, 0.99, 0.82), smoothstep(0.86, 0.98, h));
	return c;
}
void over(inout vec4 s, vec3 c, float a) { a = clamp(a, 0.0, 1.0); s.rgb = s.rgb * (1.0 - a) + c * a; s.a = s.a * (1.0 - a) + a; }
void soma(inout vec4 s, vec3 c) { s.rgb += c; }
void fogo(inout vec4 s, float h) {
	over(s, cor(h), smoothstep(-0.02, 0.05, h));
	soma(s, vec3(1.0, 0.3, 0.0) * 0.2 * smoothstep(-0.35, 0.0, h) * (1.0 - smoothstep(0.0, 0.1, h)));
}
float massa(vec2 p, vec2 c, float larg, float alt, float tm) {
	vec2 q = p - c;
	q.x /= larg; q.y /= alt;
	float n = fluxo(vec2(q.x * 2.1, q.y * 1.7 - tm * 2.3), vec2(0.0, -tm * 1.1));
	float l = fluxo(vec2(q.x * 5.0 + sin(q.y * 4.0 - tm * 7.0) * 0.45, q.y * 2.2 - tm * 4.4), vec2(tm * 0.3, -tm));
	float b = 1.0 - length(vec2(q.x * (1.0 + max(q.y, 0.0) * 0.9), q.y < 0.0 ? q.y * 1.7 : q.y * 0.82));
	return b * 1.25 + (n - 0.5) * 1.15 + (l - 0.5) * smoothstep(-0.3, 0.6, q.y);
}
// apaga suavemente perto da borda do quadro (nenhum efeito termina num corte reto)
float borda_quadro(vec2 uv01) { vec2 d = min(uv01, 1.0 - uv01); return smoothstep(0.0, 0.08, min(d.x, d.y)); }
// o mesmo, numa faixa mais fina: para desenhos que ocupam quase o quadro inteiro
float borda_fina(vec2 uv01) { vec2 d = min(uv01, 1.0 - uv01); return smoothstep(0.0, 0.045, min(d.x, d.y)); }
