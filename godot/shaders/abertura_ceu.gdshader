shader_type canvas_item;
// Céu da abertura: tempestade de fumaça e sangue girando em volta do eclipse, acesa por baixo pela lava.
#include "fogo_comum.gdshaderinc"
uniform vec2 olho = vec2(0.0);      // deslocamento da câmera (unidades de meia altura de tela)
uniform float zoom_c = 1.0;
uniform float aspecto = 1.78;
uniform float clarao = 0.0;
uniform float claro_x = 0.0;
uniform float furia = 1.0;          // 0 = céu quieto, 1 = eclipse aceso
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(aspecto, 1.0) / zoom_c + olho;
	vec2 l = p - vec2(0.0, -0.50);
	float d = length(l);
	float a = atan(l.y, l.x);
	vec2 g = gira(0.9 / (0.35 + d)) * l;                      // a tempestade gira em volta do eclipse
	float n = fluxo(g * vec2(1.5, 2.3) + vec2(t * 0.030, 0.0), vec2(t * 0.022, -t * 0.012));
	float n2 = fbm(p * vec2(1.9, 5.0) + vec2(-t * 0.05, n * 1.6));
	float baixo = smoothstep(-0.95, 0.35, p.y);
	vec3 c = mix(vec3(0.012, 0.005, 0.010), vec3(0.20, 0.022, 0.014), baixo);
	float nu = smoothstep(0.30, 0.86, n * 0.75 + n2 * 0.38);
	c = mix(c, mix(vec3(0.05, 0.010, 0.016), vec3(0.62, 0.095, 0.022), baixo), nu * 0.85);
	c += vec3(0.95, 0.24, 0.035) * pow(nu, 3.0) * baixo * 0.75;
	c += vec3(0.75, 0.15, 0.02) * smoothstep(0.55, 0.0, abs(p.y - 0.22)) * 0.30 * (0.7 + 0.5 * n2);
	float r = 0.255;
	float cor_ = fbm(vec2(a * 2.2, d * 3.0 - t * 0.16)) * 0.5 + fbm(vec2(a * 5.0 + 9.0, d * 5.0 - t * 0.30)) * 0.5;
	float halo = exp(-max(0.0, d - r) * (7.0 - 4.6 * cor_)) * furia;
	c += vec3(1.0, 0.17, 0.035) * halo * (0.55 + 0.7 * cor_);
	c += vec3(1.0, 0.72, 0.42) * exp(-abs(d - r - 0.004) * 95.0) * furia * (0.55 + 0.9 * smoothstep(-0.8, 0.9, sin(a * 1.0 + 0.6)));
	c = mix(c, vec3(0.010, 0.003, 0.005) + vec3(0.05, 0.006, 0.006) * n2, smoothstep(r + 0.004, r - 0.006, d) * furia);
	float q = exp(-pow((p.x - claro_x) * 0.9, 2.0)) * smoothstep(0.75, -0.8, p.y);
	c += vec3(1.0, 0.42, 0.34) * clarao * (0.10 + q * (0.30 + 0.95 * nu));
	COLOR = vec4(c, 1.0);
}
