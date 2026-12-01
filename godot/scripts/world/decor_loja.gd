extends Node2D
## Enfeites das lojas desenhados por código: pães, rolos de tecido, manequim e a placa da porta.
## Sem class_name: quem usa faz preload.

var tipo := ""
var texto := ""
## Cor do manequim.
var cor := Color(0.55, 0.12, 0.18)
## Altura (pixels) do tampo onde os pães ficam.
var alto := 0.0


func _draw() -> void:
	match tipo:
		"paes": _paes()
		"rolos": _rolos()
		"manequim": _manequim()
		"placa": _placa()


func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, ry / rx))
	draw_circle(Vector2.ZERO, rx, col)
	draw_set_transform(Vector2.ZERO)


func _sombra(rx: float) -> void:
	_oval(Vector2(0, 2), rx, rx * 0.45, Color(0, 0, 0, 0.35))


func _paes() -> void:
	var y := -alto
	for p in [Vector2(-34, -12), Vector2(-17, -4), Vector2(2, 5), Vector2(21, 14), Vector2(-20, -17), Vector2(14, 2)]:
		var c: Vector2 = p + Vector2(0, y)
		_oval(c + Vector2(0, 2), 9, 5, Color(0.36, 0.2, 0.08))
		_oval(c, 8.5, 4.6, Color(0.78, 0.52, 0.22))
		_oval(c + Vector2(-2, -1.5), 3.5, 1.6, Color(0.95, 0.76, 0.42))
		for k in 2:
			draw_line(c + Vector2(-2 + k * 4, -3), c + Vector2(-4 + k * 4, 1), Color(0.5, 0.3, 0.12), 1.2, true)


## Estante baixa com rolos de pano empilhados (a ponta do rolo aparece).
func _rolos() -> void:
	_sombra(30.0)
	var madeira := Color(0.28, 0.17, 0.08)
	draw_rect(Rect2(-29, -58, 4, 58), madeira)
	draw_rect(Rect2(25, -58, 4, 58), madeira)
	var panos := [Color(0.62, 0.09, 0.12), Color(0.08, 0.22, 0.55), Color(0.85, 0.65, 0.18), Color(0.12, 0.42, 0.22),
		Color(0.42, 0.14, 0.5), Color(0.82, 0.78, 0.68), Color(0.75, 0.32, 0.06), Color(0.1, 0.45, 0.5), Color(0.3, 0.3, 0.34)]
	for linha in 3:
		var y := -10.0 - linha * 18.0
		draw_rect(Rect2(-29, y + 7, 58, 3), madeira.lightened(0.12))
		for i in 3:
			var c := Vector2(-16 + i * 16, y)
			var col: Color = panos[(linha * 3 + i) % panos.size()]
			draw_circle(c, 7.5, col.darkened(0.35))
			draw_circle(c, 6.0, col)
			draw_arc(c, 3.2, 0.0, TAU, 14, col.lightened(0.35), 1.2, true)
			draw_circle(c, 1.2, col.darkened(0.5))


func _manequim() -> void:
	_sombra(15.0)
	var madeira := Color(0.3, 0.19, 0.09)
	draw_line(Vector2(0, 0), Vector2(0, -22), madeira, 3.0, true)
	draw_line(Vector2(-10, 1), Vector2(10, 1), madeira, 3.0, true)
	var manto := PackedVector2Array([Vector2(-6, -62), Vector2(6, -62), Vector2(12, -46), Vector2(9, -42), Vector2(15, -16),
		Vector2(-15, -16), Vector2(-9, -42), Vector2(-12, -46)])
	draw_colored_polygon(manto, cor)
	draw_line(Vector2(0, -60), Vector2(0, -18), cor.lightened(0.3), 1.5, true)
	draw_rect(Rect2(-9, -44, 18, 3), Color(0.85, 0.65, 0.2))
	draw_circle(Vector2(0, -68), 5.5, Color(0.7, 0.55, 0.38))


func _placa() -> void:
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
	var r := Rect2(-larg * 0.5, -13, larg, 24)
	for x in [r.position.x + 8, r.end.x - 8]:
		draw_line(Vector2(x, r.position.y - 9), Vector2(x, r.position.y), Color(0.12, 0.1, 0.08), 2.0, true)
	draw_line(Vector2(r.position.x, r.position.y - 9), Vector2(r.end.x, r.position.y - 9), Color(0.12, 0.1, 0.08), 3.0, true)
	draw_rect(r.grow(2), Color(0.12, 0.07, 0.03))
	draw_rect(r, Color(0.38, 0.23, 0.1))
	draw_rect(r.grow(-2), Color(0.9, 0.72, 0.36), false, 1.0)
	draw_string(fonte, Vector2(r.position.x + 12, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.9, 0.65))
