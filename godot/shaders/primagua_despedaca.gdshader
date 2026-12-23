shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/primagua_comum.gdshaderinc"
// o corpo congelado se parte em blocos que voam, caem e ficam no chão. origem = pés
// 'copia' = retrato do monstro; centros, lugares e giros dos blocos vêm do script
uniform sampler2D copia : filter_linear, repeat_disable;
uniform float u_lado = 0.8;
uniform float u_pe = 0.8;
uniform float u_e = 1.0;          // tamanho do monstro
uniform float u_raio2 = 0.008;    // alcance de um bloco, ao quadrado
uniform float u_t = 0.0;          // segundos desde a quebra
uniform float u_f = 1.0;
uniform vec2 u_centro[24];
uniform vec4 u_lugar[24];         // xy = onde o bloco está; z = giro; w = altura da sombra (y do chão)
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / (u * u_e);
	vec4 s = vec4(0.0);
	float solto = smoothstep(0.0, 0.05, u_t), nv = smoothstep(0.0, 0.08, u_t);
	if (solto > 0.0) for (int i = 0; i < 24; i++) over(s, vec3(0.0), 0.45 * u_f * solto * smoothstep(0.045, 0.0, length(noplano(p - u_lugar[i].xw))));
	for (int i = 0; i < 24; i++) {
		vec2 w0 = p - u_lugar[i].xy;
		if (dot(w0, w0) > u_raio2) continue;
		mat2 gi = gira(u_lugar[i].z);
		for (int e = 0; e < 4; e++) {      // de trás para a frente: espessura e face
			float k = float(e) / 3.0;
			vec2 g = u_centro[i] + gi * (w0 + vec2(-0.004, 0.011) * (1.0 - k) * solto), g2 = g + (noise(g * 60.0) - 0.5) * 0.010;
			float d1 = 9.0, d2 = 9.0;
			int dono = -1;
			for (int j = 0; j < 24; j++) {
				float d = length(g2 - u_centro[j]);
				if (d < d1) { d2 = d1; d1 = d; dono = j; } else if (d < d2) d2 = d;
			}
			if (dono != i) continue;
			vec2 q = vec2(0.5 + g.x * u_e / u_lado, u_pe - g.y * u_e / u_lado);
			if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) continue;
			vec4 a = textureLod(copia, q, 0.0);
			if (a.a < 0.05) continue;
			a.rgb /= a.a;
			float bo = d2 - d1, m = a.a * u_f * smoothstep(-0.0005, 0.002, bo);
			if (e < 3) { over(s, mix(vec3(0.02, 0.09, 0.26), vec3(0.16, 0.46, 0.78), k) + SANGUE * 0.45 * exp(-u_t * 2.0) * (1.0 - k), m); continue; }
			float lum = dot(a.rgb, vec3(0.33));
			vec3 c = mix(a.rgb * vec3(0.55, 0.85, 1.15), mix(vec3(0.02, 0.13, 0.36), vec3(0.80, 0.95, 1.0), smoothstep(0.08, 0.62, lum)), 0.62);
			c += vec3(0.35, 0.5, 0.6) * pow(noise(g * 70.0 + float(i)), 6.0);
			over(s, mix(c, NEVE, smoothstep(0.0045, 0.0, bo) * nv * 0.85), m);
		}
	}
	COLOR = s * borda_quadro(UV);
}
