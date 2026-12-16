extends Node2D
## "!" amarelo brilhante sobre a cabeça de quem tem missão para o jogador. Sem class_name.

var _t := 0.0


func _ready() -> void:
	z_index = 200
	visible = false
	position = Vector2(0, -132)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	var y := sin(_t * 3.5) * 3.0
	var pulso := 0.5 + 0.5 * sin(_t * 5.0)
	for i in 3:
		draw_circle(Vector2(0, y), 22.0 - i * 6.0, Color(1.0, 0.85, 0.2, 0.14 + 0.10 * pulso))
	var f := ThemeDB.fallback_font
	draw_string_outline(f, Vector2(-9, y + 13), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 10, Color(0.25, 0.12, 0.0))
	draw_string(f, Vector2(-9, y + 13), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1.0, 0.9, 0.15))
