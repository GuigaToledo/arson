## Habilidades (Magia, Defesa) com nível e barra de progresso. K esconde/mostra.
class_name SkillPanel
extends Control
var player: Player

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if player == null:
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.03, 0.7))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.38, 0.22, 0.8), false, 1.0)
	var y := 15.0
	for k in player.skills:
		var sk: Array = player.skills[k]
		var f := clampf(float(sk[1]) / float(Rules.skill_need(k, int(sk[0]))), 0, 1)
		draw_string_outline(font, Vector2(8, y), Rules.skill_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		draw_string(font, Vector2(8, y), Rules.skill_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.88, 0.8))
		draw_string_outline(font, Vector2(70, y), str(sk[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		draw_string(font, Vector2(70, y), str(sk[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.82, 0.3))
		draw_rect(Rect2(98, y - 8, 94, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(99, y - 7, 92 * f, 3), Color(1, 0.65, 0.2))
		y += 19.0
