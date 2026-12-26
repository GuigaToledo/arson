extends Node2D
## Montaria guardada na baia do estábulo: a mesma folha de world/montaria.gd, parada, com sombra. Sem class_name: quem usa faz load.

const Montaria := preload("res://scripts/world/montaria.gd")
var tipo := "lhama"
var lado := 3            # em oitavos de volta, sentido horário a partir da direita
var _s: Sprite2D
var _t := 0.0


func _ready() -> void:
	var b: Dictionary = Montaria.BICHOS[tipo]
	_t = randf() * 4.0
	var sombra := Sprite2D.new()
	sombra.texture = LightKit.radial()
	sombra.modulate = Color(0, 0, 0, 0.42)
	sombra.scale = Vector2(float(b.comprido) * 2.2, float(b.comprido) * 1.1) / float(sombra.texture.get_width())
	add_child(sombra)
	_s = Sprite2D.new()
	_s.texture = load(Montaria.PASTA % tipo)
	_s.region_enabled = true
	_s.centered = false
	var r: Dictionary = Montaria.recortes(tipo)
	_s.set_meta("recortes", r)
	_s.scale = Vector2.ONE * (1.0 if tipo == "tigre" else Montaria.K) / float(r.fator)
	_s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_s)
	_process(0.0)


func _process(d: float) -> void:
	_t += d * 2.4
	var b: Dictionary = Montaria.BICHOS[tipo]
	Montaria._quadro(_s, lado * int(b.colunas) + int(_t) % Montaria.PARADA, Vector2(b.sela.x, b.chao))
