#[compute]
#version 450
// Compacta uma imagem RGBA8 em BC7 (modo 6: uma reta de cor com transparência, 16 passos por bloco de 4x4).
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(set = 0, binding = 0, std430) readonly buffer Entrada { uint px[]; };
layout(set = 0, binding = 1, std430) writeonly buffer Saida { uvec4 bloco[]; };
layout(push_constant, std430) uniform P { uint larg; uint alt; uint bl; uint ini; uint lw; uint lh; uint nivel; uint nada; };
const float W[16] = float[](0., 4., 9., 13., 17., 21., 26., 30., 34., 38., 43., 47., 51., 55., 60., 64.);
uvec4 b;
void poe(inout uint pos, uint v, uint n) {
	uint i = pos >> 5u, s = pos & 31u;
	b[i] |= v << s;
	if (s + n > 32u) b[i + 1u] |= v >> (32u - s);
	pos += n;
}
// ponta da reta: 7 bits por canal mais um bit comum aos quatro
uvec4 ponta(vec4 c, out uint p) {
	vec4 v = clamp(c, 0., 255.);
	uvec4 q0 = uvec4(clamp(floor(v * .5 + .5), 0., 127.)), q1 = uvec4(clamp(floor((v - 1.) * .5 + .5), 0., 127.));
	vec4 e0 = vec4(q0 * 2u) - v, e1 = vec4(q1 * 2u + 1u) - v;
	bool um = v.a > 254.5 || (v.a > .5 && dot(e1, e1) < dot(e0, e0));
	p = um ? 1u : 0u;
	return um ? q1 : q0;
}
// ponto (x, y) da versão reduzida `nivel` vezes pela metade; a cor conta pelo peso da transparência, para o contorno não escurecer
vec4 pega(uint x, uint y) {
	x = min(x, lw - 1u); y = min(y, lh - 1u);
	if (nivel == 0u) return unpackUnorm4x8(px[y * larg + x]) * 255.;
	uint lado = 1u << nivel, passo = max(1u, lado >> 3u);
	vec3 cor = vec3(0.); float a = 0., n = 0.;
	for (uint j = passo >> 1u; j < lado; j += passo) for (uint i = passo >> 1u; i < lado; i += passo) {
		uint xx = x * lado + i, yy = y * lado + j;
		n += 1.;
		if (xx >= larg || yy >= alt) continue;
		vec4 c = unpackUnorm4x8(px[yy * larg + xx]) * 255.;
		cor += c.rgb * c.a; a += c.a;
	}
	return a > 0. ? vec4(cor / a, a / n) : vec4(0.);
}
void main() {
	uvec2 g = gl_GlobalInvocationID.xy;
	uint linhas = (lh + 3u) >> 2u;
	if (g.x >= bl || g.y >= linhas) return;
	vec4 c[16];
	vec3 som = vec3(0.);
	float pes = 0.;
	for (uint i = 0u; i < 16u; i++) {
		c[i] = pega(g.x * 4u + (i & 3u), g.y * 4u + (i >> 2u));
		som += c[i].rgb * c[i].a;
		pes += c[i].a;
	}
	b = uvec4(0u);
	uint saida = ini + g.y * bl + g.x;
	if (pes < 1.) { b.x = 0x40u; bloco[saida] = b; return; }
	som /= pes;
	vec4 m = vec4(0.);
	for (uint i = 0u; i < 16u; i++) { if (c[i].a < 4.) c[i].rgb = som; m += c[i]; }
	m /= 16.;
	vec4 eixo = vec4(0.);
	mat4 cov = mat4(0.);
	for (uint i = 0u; i < 16u; i++) { vec4 d = c[i] - m; cov += outerProduct(d, d); }
	eixo = cov[0];
	for (int k = 1; k < 4; k++) if (dot(cov[k], cov[k]) > dot(eixo, eixo)) eixo = cov[k];
	for (int k = 0; k < 6; k++) { eixo = cov * eixo; float t = max(max(abs(eixo.x), abs(eixo.y)), max(abs(eixo.z), abs(eixo.w))); if (t < 1e-6) break; eixo /= t; }
	float n2 = dot(eixo, eixo), lo = 0., hi = 0.;
	if (n2 > 1e-9) for (uint i = 0u; i < 16u; i++) { float t = dot(c[i] - m, eixo) / n2; lo = min(lo, t); hi = max(hi, t); }
	vec4 A = m + eixo * lo, B = m + eixo * hi;
	uvec4 qa, qb; uint pa, pb; uint idx[16];
	for (int volta = 0; volta < 3; volta++) {
		qa = ponta(A, pa); qb = ponta(B, pb);
		vec4 a = vec4(qa * 2u + pa), d = vec4(qb * 2u + pb) - a;
		float dd = max(dot(d, d), 1e-6), aa = 0., ab = 0., bb = 0.;
		vec4 xa = vec4(0.), xb = vec4(0.);
		for (uint i = 0u; i < 16u; i++) {
			float t = clamp(dot(c[i] - a, d) / dd, 0., 1.) * 64.;
			uint k = uint(clamp(t * 15. / 64. + .5, 0., 15.));
			if (k > 0u && abs(W[k - 1u] - t) < abs(W[k] - t)) k--;
			else if (k < 15u && abs(W[k + 1u] - t) < abs(W[k] - t)) k++;
			idx[i] = k;
			float s = W[k] / 64., r = 1. - s;
			aa += r * r; ab += r * s; bb += s * s; xa += c[i] * r; xb += c[i] * s;
		}
		float det = aa * bb - ab * ab;
		if (volta == 2 || abs(det) < 1e-4) break;
		A = (xa * bb - xb * ab) / det; B = (xb * aa - xa * ab) / det;      // melhores pontas para esses índices
	}
	if (idx[0] >= 8u) { uvec4 t = qa; qa = qb; qb = t; uint tp = pa; pa = pb; pb = tp; for (uint i = 0u; i < 16u; i++) idx[i] = 15u - idx[i]; }
	uint pos = 0u;
	poe(pos, 0x40u, 7u);
	for (int k = 0; k < 4; k++) { poe(pos, qa[k], 7u); poe(pos, qb[k], 7u); }
	poe(pos, pa, 1u); poe(pos, pb, 1u);
	poe(pos, idx[0], 3u);
	for (uint i = 1u; i < 16u; i++) poe(pos, idx[i], 4u);
	bloco[saida] = b;
}
