shader_type canvas_item;
// Caos no corpo do monstro: ele se parte em faixas que escorregam e em três cores
uniform float u_f = 0.0;
uniform vec2 u_pes;
varying vec2 mundo;
varying vec4 tinta_;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; tinta_ = COLOR; }
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	float h = (mundo.y - u_pes.y) / 330.0, q = floor(TIME * 12.0);
	float fx = floor(h * (26.0 + 10.0 * hash(vec2(q, 1.0))));
	float d = (hash(vec2(fx, q)) - 0.5) * 26.0 * step(0.45, hash(vec2(fx, q + 3.0))) + sin(h * 34.0 + TIME * 9.0) * 4.0;
	float o = 6.0 * (0.6 + 0.6 * sin(TIME * 6.0));
	// escorrega em pontos da textura, para o desenho não invadir o quadro vizinho da folha
	vec4 b = texture(TEXTURE, UV + vec2(d * u_f, 0.0) * TEXTURE_PIXEL_SIZE);
	vec4 a = texture(TEXTURE, UV + vec2((d - o) * u_f, 0.0) * TEXTURE_PIXEL_SIZE), c = texture(TEXTURE, UV + vec2((d + o) * u_f, 0.0) * TEXTURE_PIXEL_SIZE);
	float al = max(b.a, max(a.a, c.a) * 0.62 * u_f);
	vec3 cor_ = vec3(mix(b.r, a.r * a.a, u_f), b.g, mix(b.b, c.b * c.a, u_f));
	cor_ = mix(cor_, cor_ * vec3(1.05, 0.85, 1.25) + vec3(0.07, 0.02, 0.12), u_f);
	COLOR = vec4(cor_ * tinta_.rgb, al * tinta_.a);
}
