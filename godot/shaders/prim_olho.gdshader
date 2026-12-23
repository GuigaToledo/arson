shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/prim_comum.gdshaderinc"
#include "res://shaders/prim_palpebra.gdshaderinc"
// Olho da Ruína, atrás do monstro. origem = pés do alvo; u_c = centro do olho
uniform vec2 u_c = vec2(0.0, 0.62);
uniform float u_tam = 0.315;
uniform float u_abre = 0.1;
uniform float u_fenda = 0.1;
uniform float u_ira = 0.0;
uniform float u_resta = 1.0;
uniform float u_alfa = 1.0;
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	vec2 g = (p - u_c) / u_tam, mira = vec2(0.03 * sin(t * 0.9), -0.11);
	float o = u_abre;
	vec4 s = vec4(0.0);
	escurece(s, 0.5 * smoothstep(1.9, 0.6, length(g * vec2(0.8, 1.1))));
	{
		float d = length((g - vec2(0.0, 0.12)) * vec2(0.70, g.y > 0.0 ? 0.80 : 1.25));
		if (d < 1.9) {
			float n = fluxo(vec2(g.x * 2.3 + sin(g.y * 3.0 - t * 2.0) * 0.2, g.y * 1.5 - t * 1.7), vec2(0.0, -t * 0.6));
			float h = (1.20 - d) * 1.5 + (n - 0.5) * 2.3 - 0.18 + 0.25 * min(u_ira, 1.6) - smoothstep(1.3, 1.8, d);
			over(s, mix(vec3(0.10, 0.004, 0.006), cor(h * 0.62), smoothstep(0.0, 0.5, h)), smoothstep(-0.05, 0.22, h) * 0.85);
		}
	}
	float W = pow(max(0.0, 1.0 - pow(min(abs(g.x), 1.0), 2.1)), 0.75), beira = 0.10 * g.x * abs(g.x);
	if (abs(g.x) < 1.06 && g.y < beira + 0.56 * o * W + 0.09 && g.y > beira - 0.46 * o * W - 0.09) {
		vec2 q = g - mira;
		float r = length(q), a = atan(q.y, q.x), R = 0.45;
		vec2 ea = vec2(cos(a), sin(a));
		float ve = 1.0 - abs(2.0 * fbm(g * vec2(3.2, 5.0) + 3.0) - 1.0);
		vec3 e = mix(vec3(0.16, 0.012, 0.008), vec3(0.50, 0.05, 0.012), fbm(g * 4.0)) + AMBAR * pow(ve, 9.0) * 1.1 * smoothstep(0.35, 0.9, length(g * vec2(1.0, 1.6)));
		float f1 = noise(ea * 9.0 + vec2(r * 3.0 - t * 1.1)), f2 = noise(ea * 22.0 + vec2(r * 5.0 - t * 2.0)), f3 = fluxo(ea * 2.4 + vec2(r * 2.0 - t * 0.7, 0.0), vec2(t * 0.3, 0.0));
		float h = 0.98 - r / R * 0.72 + (f1 - 0.5) * 0.42 + (f2 - 0.5) * 0.30 + (f3 - 0.5) * 0.55 + u_ira * 0.18;
		vec3 ir = cor(clamp(h, 0.0, 1.05));
		ir *= mix(1.0, 0.35, smoothstep(R * 0.80, R, r));
		ir = mix(ir, vec3(0.10, 0.01, 0.0), smoothstep(0.80, 0.95, f2) * 0.5 * smoothstep(0.1, 0.3, r));
		e = mix(e, ir, smoothstep(R + 0.012, R - 0.012, r));
		float volta = fract(0.25 - a / 6.2832);      // arco em volta da íris: tempo que falta
		e += vec3(1.0, 0.8, 0.35) * smoothstep(0.022, 0.0, abs(r - R - 0.022)) * step(volta, u_resta) * 1.3;
		e += AMBAR * exp(-abs(r - R - 0.022) * 22.0) * step(volta, u_resta) * 0.8;
		float w = u_fenda * pow(max(0.0, 1.0 - pow(abs(q.y) / 0.36, 2.0)), 0.8), dp = abs(q.x + 0.012 * sin(q.y * 22.0 + t * 3.0)) - w;
		e = mix(e, vec3(0.008, 0.0, 0.002), smoothstep(0.012, -0.012, dp) * step(abs(q.y), 0.36));
		e += vec3(1.0, 0.72, 0.25) * exp(-abs(dp) * 38.0) * 0.75 * step(abs(q.y), 0.40);
		e *= 0.55 + 0.6 * smoothstep(1.15, 0.2, length(g * vec2(1.0, 1.2)));
		e *= mix(0.35, 1.0, smoothstep(beira + 0.52 * o * W, beira + 0.52 * o * W - 0.22, g.y));
		e += vec3(1.0, 0.9, 0.7) * smoothstep(0.055, 0.0, length((g - vec2(-0.17, 0.17) - mira * 0.5) * vec2(1.0, 1.5))) * 0.75;
		over(s, e, smoothstep(1.06, 1.0, abs(g.x)));
	}
	vec4 f = palp(g, o);
	f.rgb *= 0.95 + 0.55 * u_ira;
	por(s, f, 1.0);
	soma(s, AMBAR * exp(-length(g * vec2(1.0, 1.7)) * 2.6) * (0.10 + 0.35 * u_ira) * o);
	COLOR = s * u_alfa * borda_quadro(UV);
}
