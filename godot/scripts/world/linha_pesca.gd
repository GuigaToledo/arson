extends Node2D
## Linha e boia do pescador contratado (world/empregados_mundo.gd). A posição é a da boia. Sem class_name.

var pescador: Node2D
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(pescador):
		queue_free()
		return
	if visible and pescador.is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(pescador):
		return
	var de: Vector2 = pescador.global_position - global_position
	# a ponta do caniço sobe e desce com o gesto (8 quadros)
	var puxa := 0.5 - 0.5 * cos(float(pescador.visual._frame) / 8.0 * TAU)
	var ponta := de + Vector2(56, -57).lerp(Vector2(47, -74), puxa)
	var boia := Vector2(sin(_t * 1.3) * 2.0, sin(_t * 2.1) * 1.4)
	var pts := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		pts.append(ponta.lerp(boia, k) + Vector2(0, sin(PI * k) * (10.0 - 6.0 * puxa)))
	draw_polyline(pts, Color(0.93, 0.95, 0.98, 0.6), 1.0, true)
	for i in 2:      # anéis na água
		var r := fposmod(_t * 0.5 + i * 0.5, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, 3.0 + 13.0 * r, 0.0, TAU, 24, Color(0.85, 0.94, 1.0, 0.45 * (1.0 - r)), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(boia + Vector2(0, -1.0), 2.4, Color(0.93, 0.9, 0.82))
	draw_circle(boia + Vector2(0, -2.6), 2.0, Color(0.78, 0.16, 0.1))
