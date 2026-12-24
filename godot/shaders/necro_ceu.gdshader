// Céu das primordiais do Necromancer, tela inteira por cima do mundo e abaixo dos botões. astro 0 = Lua de Sangue (a lua 3D sangra e
// o sangue escorre da borda de cima), 1 = Eclipse (disco negro com coroa de fogo violeta).
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/necro_comum.gdshaderinc"
uniform sampler2D lua : filter_linear;
uniform float astro = 0.0;
uniform float ligado = 0.0;           // 0 a 1
uniform float chega = 1.0;            // 0 = enorme no meio da tela, 1 = no lugar dela
uniform float pulso = 0.0;
uniform float prop = 1.78;
void fragment() {
	vec2 q = vec2((UV.x - 0.5) * prop, UV.y - 0.5);              // altura da tela = 1
	float ch = chega * chega * (3.0 - 2.0 * chega);
	float lado = astro < 0.5 ? 1.0 : -1.0;
	vec2 c = mix(vec2(0.0, -0.05), vec2(lado * prop * (astro < 0.5 ? 0.165 : 0.225), -0.345), ch);
	float R = mix(0.46, 0.125, ch) * (1.0 + 0.012 * pulso);
	vec2 d = (q - c) / R; float r = length(d);
	float v = length(q * vec2(1.0 / prop * 1.75, 1.75));         // distância da borda
	float n = fbm(q * 3.2 + vec2(TIME * 0.05, -TIME * 0.02)), n2 = fbm(q * 7.0 - n * 2.0 + vec2(-TIME * 0.07, 0.0));
	float surge = smoothstep(0.0, 0.35, chega);
	vec3 k = vec3(0.0); float a = 0.0;
	if (astro < 0.5) {
		// véu vermelho sobre tudo, mais fechado nas bordas
		float bo = smoothstep(0.55, 1.30, v + (n - 0.5) * 0.5);
		a = 0.16 + 0.62 * bo; k = vec3(0.115, 0.004, 0.006) * (0.85 + 0.35 * pulso) + vec3(0.17, 0.004, 0.006) * bo * (0.5 + n2);
		// feixes que descem da lua
		float fx = smoothstep(0.35, 0.85, ns(d / max(r, 0.01) * 4.0 + TIME * 0.10)) * exp(-max(r - 1.0, 0.0) * 0.55) * smoothstep(0.9, 1.3, r);
		k += vec3(0.42, 0.035, 0.020) * fx * (0.32 + 0.25 * pulso);
		k += vec3(1.0, 0.12, 0.05) * exp(-max(r - 1.0, 0.0) * 3.2) * (0.42 + 0.28 * pulso) * step(1.0, r) * surge;
		// a lua, com nuvens de sangue passando na frente
		vec4 l = texture(lua, d * 0.5 * 0.86 + 0.5) * step(max(abs(d.x), abs(d.y)), 1.10);
		float nv = smoothstep(0.50, 0.72, fbm(d * 1.4 + vec2(TIME * 0.16, n))) * 0.65;
		vec3 lc = l.rgb * l.a * (1.30 + 0.45 * pulso) * (1.0 - nv) + vec3(0.09, 0.0, 0.0) * nv * l.a;
		float la = l.a * surge * mix(0.75, 0.96, ch);
		k = k * (1.0 - la) + lc * surge * mix(0.75, 0.96, ch); a = a * (1.0 - la) + la;
		// sangue que escorre da lua e da borda de cima
		float gx = floor(UV.x * prop * 27.0), h1 = hash_n(vec2(gx, 3.0)), h2 = hash_n(vec2(gx, 9.0));
		float fr = fract(UV.x * prop * 27.0) - 0.5 + (h2 - 0.5) * 0.35, comp = step(0.42, h1) * (0.01 + 0.19 * (h1 - 0.42) * (0.4 + h2)) * (0.6 + 0.4 * sin(TIME * (0.25 + 0.3 * h2) + h2 * 20.0)) * ch + 0.012 * n2;
		float lg = 0.30 - 0.20 * smoothstep(0.0, comp * 0.6 + 0.001, UV.y) + 0.10 * smoothstep(comp - 0.016, comp - 0.006, UV.y) + 0.35 * smoothstep(0.012, 0.0, UV.y);
		float go = smoothstep(lg, lg - 0.14, abs(fr)) * smoothstep(comp + 0.004, comp - 0.004, UV.y);
		vec3 gc = mix(vec3(0.20, 0.004, 0.006), vec3(0.42, 0.012, 0.014), h2) + vec3(0.65, 0.30, 0.28) * smoothstep(0.10, 0.02, abs(fr + 0.14)) * 0.35;
		k = mix(k, gc, go * 0.92); a = mix(a, 1.0, go * 0.92);
	} else {
		float bo = smoothstep(0.50, 1.25, v + (n - 0.5) * 0.6);
		a = 0.30 + 0.62 * bo; k = vec3(0.016, 0.006, 0.034) + vec3(0.055, 0.012, 0.10) * bo * n2;
		// coroa: língua de fogo violeta e branco em volta do disco
		float lin = fbm(d / max(r, 0.01) * (2.2 - 0.35 * r) - TIME * 0.22), l2 = fbm(d / max(r, 0.01) * (5.0 - 0.8 * r) + 7.0 + TIME * 0.35);
		float co = exp(-max(r - 1.0, 0.0) * mix(5.5, 1.5, smoothstep(0.35, 0.75, lin))) * smoothstep(0.97, 1.02, r);
		float ra = smoothstep(0.45, 0.80, ns(d / max(r, 0.01) * 3.4 + 2.0 - TIME * 0.09)) * exp(-max(r - 1.0, 0.0) * 0.50) * smoothstep(1.0, 1.4, r);
		k += (vec3(0.50, 0.16, 1.0) * co * (0.45 + 0.9 * l2) + vec3(1.0, 0.80, 1.0) * exp(-abs(r - 1.015) * 34.0) * (0.8 + 0.4 * pulso) + vec3(0.20, 0.06, 0.42) * ra * 0.6) * surge;
		k += vec3(1.0, 0.92, 1.0) * exp(-length(d - vec2(0.72, -0.70)) * 9.0) * (0.7 + 0.3 * pulso) * surge;      // anel de diamante
		a = max(a, co * 0.75 * surge);
		float di = smoothstep(1.01, 0.985, r) * surge;
		k = mix(k, vec3(0.004, 0.001, 0.010) + vec3(0.05, 0.008, 0.10) * smoothstep(0.55, 0.8, fbm(d * 3.0 + TIME * 0.05)), di * 0.98); a = mix(a, 1.0, di * 0.98);
	}
	COLOR = vec4(k, clamp(a, 0.0, 1.0)) * ligado;
}
