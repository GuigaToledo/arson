## Joystick virtual: base redonda e "pino" que segue o dedo.
class_name Joystick
extends Control
const ElemArt := preload("res://scripts/world/elem_art.gd")
const R := 62.0
var knob := Vector2.ZERO

func center() -> Vector2:
	return get_global_rect().get_center()

func hit(pos: Vector2) -> bool:
	return pos.distance_to(center()) < R * 1.6

func set_point(pos: Vector2) -> Vector2:
	knob = (pos - center()).limit_length(R)
	queue_redraw()
	return knob / R

func reset() -> void:
	knob = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	ElemArt.circle(self, c, R, Color(0, 0, 0, 0.35))
	ElemArt.arc(self, c, R, 0, TAU, 48, Color(0.85, 0.7, 0.45, 0.5), 2.5)
	for a in 4:
		var d := Vector2.RIGHT.rotated(a * PI / 2) * (R - 10)
		ElemArt.circle(self, c + d, 3, Color(0.85, 0.7, 0.45, 0.4))
	ElemArt.circle(self, c + knob, 26, Color(0.55, 0.42, 0.28, 0.85))
	ElemArt.arc(self, c + knob, 26, 0, TAU, 32, Color(1, 0.85, 0.55, 0.8), 2.0)
