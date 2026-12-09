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

static var _mat: ShaderMaterial
static var amplitude := 1.5  # em pixels, no alto da copa


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform float amp = 1.5;\nvoid vertex() {" + VERTICE + "}\n"
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.set_shader_parameter("amp", amplitude)
	return _mat


## vento de 0 a 1 (Weather.vento).
static func definir(vento: float) -> void:
	var a := 1.2 + 9.0 * vento * vento
	if absf(a - amplitude) < 0.05:
		return
	amplitude = a
	material().set_shader_parameter("amp", a)
