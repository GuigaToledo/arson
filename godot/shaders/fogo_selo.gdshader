shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
#include "res://shaders/fogo_comum.gdshaderinc"
// círculo mágico rúnico: três camadas girando. plano = matriz que leva o ponto da tela ao plano do círculo.
uniform sampler2D selo : filter_linear_mipmap;
uniform sampler2D halo : filter_linear;
uniform vec4 plano = vec4(1.0, 0.0, 0.0, 2.0);
uniform float raio = 0.2;
uniform float forca = 1.0;
uniform bool colunas = false;
uniform bool violeta = false;  // círculo das magias de Raio
uniform bool cinza = false;    // círculo das magias de Vento: cinza esverdeado
uniform bool azul = false;     // círculo das magias de Água: as mesmas cores com vermelho e azul trocados
float camada(vec2 q, float giro, int canal) {
	vec2 uv = gira(giro) * q * 0.5 / 1.04;
	uv = vec2(uv.x, -uv.y) + 0.5;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return 0.0;
	vec3 a = texture(selo, uv).rgb;
	return canal == 0 ? a.r : (canal == 1 ? a.g : a.b);
}
void fragment() {
	vec2 p = vec2(vp.x, -vp.y) / u;
	mat2 plan = mat2(plano.xy, plano.zw);
	vec2 q = plan * p / raio;
	float d = length(q);
	vec4 s = vec4(0.0);
	if (d < 1.35) {
		float a = atan(q.y, q.x);
		float l = min(1.0, camada(q, t * 0.35, 0) + camada(q, -t * 0.6, 1) + camada(q, t * 1.15, 2));
		vec2 hu = gira(t * 0.35) * q * 0.5 / 1.04;
		float h = texture(halo, vec2(hu.x, -hu.y) + 0.5).r;
		float varre = pow(0.5 + 0.5 * sin(a * 2.0 - t * 5.0 + d * 4.0), 8.0);
		float disco = smoothstep(1.02, 0.85, d);
		float nev = fluxo(gira(d * 2.5 - t * 0.9) * q * 2.6, vec2(t * 0.4, 0.0));
		soma(s, vec3(0.5, 0.12, 0.0) * disco * (0.08 + 0.3 * smoothstep(0.45, 0.8, nev)));
		soma(s, vec3(1.0, 0.32, 0.0) * h * 0.55);
		over(s, mix(vec3(1.0, 0.55, 0.06), vec3(1.0, 0.97, 0.78), clamp(l * 0.75 + varre, 0.0, 1.0)), l * (1.0 + varre * 0.4) * 0.95);
		soma(s, vec3(1.0, 0.5, 0.05) * exp(-abs(d - 1.02) * 14.0) * 0.3);
		float lab = 1.0 - abs(d - 1.05) / 0.05 + (fluxo(vec2(a * 6.0 + t * 2.0, d * 9.0 - t * 3.0), vec2(t, -t * 2.0)) - 0.5) * 3.2 - 0.55;
		over(s, cor(lab * 0.7), smoothstep(0.0, 0.1, lab) * 0.75);
	}
	if (colunas) {
		// cortina de luz subindo da beirada do círculo, contínua de baixo até em cima
		float luz = 0.0, meio = sqrt(max(0.8649 - q.x * q.x, 0.0));
		for (int k = 0; k < 2; k++) {
			float e = k == 0 ? meio : -meio, alto = (q.y - e) / 1.2;
			if (alto > 0.0 && alto < 1.0) luz += smoothstep(0.4, 0.85, noise(vec2(atan(e, q.x) * 9.0 + t * 0.7, 0.0))) * (1.0 - alto) * (1.0 - alto) * smoothstep(0.0, 0.08, alto);
		}
		luz *= smoothstep(0.93, 0.8, abs(q.x));
		soma(s, vec3(1.0, 0.55, 0.1) * min(luz * 0.22, 0.8));
	}
	COLOR = s * forca;
	if (azul) COLOR.rgb = COLOR.bgr;
	if (violeta) COLOR.rgb = dot(COLOR.rgb, vec3(0.45, 0.45, 0.1)) * vec3(0.72, 0.56, 1.25);
	if (cinza) COLOR.rgb = dot(COLOR.rgb, vec3(0.45, 0.45, 0.1)) * vec3(0.8, 0.98, 0.91);
	COLOR *= borda_fina(UV);
}
