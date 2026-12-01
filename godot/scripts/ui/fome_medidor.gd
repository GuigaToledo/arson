extends Control
## Medidor de fome (canto de baixo, à direita): barra vertical que esvazia com o tempo.
## Cheia = acabou de comer; enquanto tem algo, vida e mana voltam em dobro.
## Tocar nele come o alimento mais simples da mochila. Sem class_name: o HUD faz preload.

const Comida := preload("res://scripts/game/comida.gd")
const Registro := preload("res://scripts/game/registro.gd")
var player: Player
var _pisca := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(40, 132)
	mouse_filter = MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_pisca += delta
	if player != null and visible:
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var toque: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if toque and player != null:
		comer_algo()
		accept_event()


## Come o alimento que dá menos barriga primeiro (guarda os melhores). Devolve o id ou "".
func comer_algo() -> String:
	var melhor := ""
	for id in player.loot:
		if Comida.eh(str(id)) and (melhor == "" or Comida.segundos(str(id)) < Comida.segundos(melhor)):
			melhor = str(id)
	if melhor == "":
		Registro.add("aviso", "Você não tem comida. A Dona Berta, a padeira, vende na cidade.")
		return ""
	player.comer(melhor)
	return melhor


func _draw() -> void:
	if player == null:
		return
	var f: float = clampf(player.saciedade / Comida.MAXIMO, 0.0, 1.0)
	var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.02, 0.6))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 0.55, 0.32), false, 2.0)
	var barra := Rect2(w * 0.5 - 8, 28, 16, size.y - 36)
	draw_rect(barra, Color(0.1, 0.08, 0.06))
	var cor := Color(0.95, 0.35, 0.2).lerp(Color(0.5, 0.85, 0.3), clampf(f * 1.6, 0.0, 1.0))
	if f <= 0.0 and fmod(_pisca, 1.0) < 0.5:
		cor = Color(1, 0.2, 0.15)
	var h := barra.size.y * f
	draw_rect(Rect2(barra.position.x, barra.end.y - h, barra.size.x, h), cor)
	draw_rect(barra, Color(0, 0, 0, 0.8), false, 1.5)
	# pãozinho no alto
	var c := Vector2(w * 0.5, 14)
	draw_set_transform(c, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2.ZERO, 10.0, Color(0.36, 0.2, 0.08))
	draw_circle(Vector2(0, -1.5), 9.0, Color(0.82, 0.56, 0.24) if f > 0.0 else Color(0.5, 0.4, 0.3))
	draw_set_transform(Vector2.ZERO)
	var fonte := ThemeDB.fallback_font
	var t := "%dm" % int(ceil(player.saciedade / 60.0)) if f > 0.0 else "fome"
	var tw := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(fonte, Vector2(w * 0.5 - tw * 0.5, size.y - 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.92, 0.75))
