extends Node2D
## Machado na mão de um NPC (Tobias, o Lenhador): cabo e lâmina de aço desenhados ao lado do
## corpo, com o ferro para baixo, como quem carrega o machado. Sem class_name.


func _ready() -> void:
	z_index = 3
	queue_redraw()


func _draw() -> void:
	var mao := Vector2(15, -34)
	var ponta := Vector2(19, -4)
	draw_line(mao + Vector2(0, -5), ponta, Color(0.1, 0.06, 0.03), 4.6)
	draw_line(mao + Vector2(0, -5), ponta, Color(0.52, 0.34, 0.17), 3.0)
	# cabeça do machado perto da ponta do cabo (lâmina para baixo e para fora)
	var c := ponta + Vector2(0, -3)
	var lamina := PackedVector2Array([c + Vector2(-2, -5), c + Vector2(10, -9), c + Vector2(12, 3), c + Vector2(-2, 5)])
	draw_colored_polygon(lamina, Color(0.72, 0.75, 0.8))
	draw_polyline(PackedVector2Array([lamina[0], lamina[1], lamina[2], lamina[3], lamina[0]]), Color(0.18, 0.2, 0.25), 1.2)
	draw_line(c + Vector2(10, -8), c + Vector2(12, 2), Color(0.95, 0.97, 1.0), 1.4)
