extends Sprite2D
## As pás do moinho das fazendas: 12 posições de um quarto de volta (assets/predios/moinho_pas.webp, 4 x 3), rodando sem parar.

const VOLTA := 7.0      # segundos por volta inteira
var _t := 0.0


## `prop`: a torre do moinho; `og`: o canto dela em tiles; `anc`: a âncora das pás em ancoras.json.
static func por(prop: Node2D, og: Vector2, anc: Array) -> void:
	var tex: Texture2D = load("res://assets/predios/moinho_pas.webp")
	if tex == null:
		return
	var s = load("res://scripts/world/moinho.gd").new()
	s.texture = tex
	s.hframes = 4
	s.vframes = 3
	s.centered = false
	s.scale = Vector2(0.5, 0.5)
	s.offset = -Vector2(float(anc[0]), float(anc[1]))
	s.position = Iso.to_screen(og) - prop.position
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prop.add_child(s)


func _process(delta: float) -> void:
	_t = fmod(_t + delta * 48.0 / VOLTA, 12.0)
	if frame != int(_t):
		frame = int(_t)
