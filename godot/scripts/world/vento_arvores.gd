extends RefCounted
## Árvores balançando com o vento: um material só para todas (continuam desenhadas em lote).
## A copa vai e volta e o pé fica parado. Quem atualiza a força é o ClimaChao.
## Sem class_name: quem usa faz preload.

## Trecho de vértice compartilhado com o shader da árvore queimada (fogo_arvore.gd).
const VERTICE := "
	float alto = 1.0 - UV.y;
	float fase = MODEL_MATRIX[3].x * 0.013 + MODEL_MATRIX[3].y * 0.021;
	float balanco = sin(TIME * (1.1 + amp * 0.12) + fase) + 0.35 * sin(TIME * 2.9 + fase * 1.7);
	VERTEX.x += balanco * amp * alto * alto;
"

## Neve no que está em cima: na borda de cima do desenho e nas partes que pegam luz por cima. A copa pega mais.
const NEVE := "
#include \"res://shaders/nevoa_comum.gdshaderinc\"
uniform float nevado = 0.0;
uniform float copa = 0.0;
uniform float borda = 0.75;
void fragment() {
	if (nevado > 0.01) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec2 p = UV / px;
		vec3 pesos = vec3(0.3, 0.59, 0.11);
		float ceu = 1.0 - min(texture(TEXTURE, UV - vec2(0.0, px.y * 4.0)).a, min(texture(TEXTURE, UV - vec2(0.0, px.y * 9.0)).a, texture(TEXTURE, UV - vec2(px.x * 3.0, px.y * 14.0)).a + 0.25));
		float lum = dot(COLOR.rgb, pesos);
		float cai = lum - dot(texture(TEXTURE, UV + vec2(0.0, px.y * 5.0)).rgb, pesos);
		float ruido = 0.6 * nv_simplex(p * 0.02) + 0.4 * nv_simplex(p * 0.09 + 3.0);
		float alto = clamp(ceu, 0.0, 1.0) * borda + clamp(cai * (2.2 + 1.6 * copa), -0.2, 0.55) + copa * (0.24 + 0.3 * (0.5 - UV.y)) + ruido * 0.2;
		float n = smoothstep(0.42, 0.72, alto * (0.35 + 0.95 * nevado)) * smoothstep(0.0, 0.25, nevado);
		COLOR.rgb = mix(COLOR.rgb, mix(vec3(0.58, 0.66, 0.81), vec3(0.88, 0.92, 0.99), clamp(0.35 + lum * 1.3 + cai * 1.5, 0.0, 1.0)), n * 0.92);
	}
}
"

static var _mat: ShaderMaterial
static var amplitude := 1.5  # em pixels, no alto da copa


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform float amp = 1.5;\nvoid vertex() {" + VERTICE + "}\n" + NEVE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("amp", amplitude)
		_mat.set_shader_parameter("copa", 1.0)
	return _mat


## vento de 0 a 1 (Weather.vento).
static func definir(vento: float) -> void:
	var a := 1.2 + 9.0 * vento * vento
	if absf(a - amplitude) < 0.05:
		return
	amplitude = a
	material().set_shader_parameter("amp", a)
