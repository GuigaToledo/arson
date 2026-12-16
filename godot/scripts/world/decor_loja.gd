extends Node2D
## Enfeites das lojas desenhados por código: pães, rolos de tecido, manequim e a placa da porta.
## Sem class_name: quem usa faz preload.

var tipo := ""
var texto := ""
## Nome dado à casa no editor de mapas, escrito na placa.
var nome := ""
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


## Direção da parede na tela (a placa é desenhada deitada nela, em perspectiva isométrica).
var eixo := Vector2(1, 0.5)


## Placa grande presa à parede, com o símbolo do estabelecimento (sem letras).
func _placa() -> void:
	var u := eixo.normalized() * 1.0
	if u.x < 0.0:
		u = -u
	draw_set_transform_matrix(Transform2D(u, Vector2(0, 1), Vector2.ZERO))
	if nome != "":
		_placa_nome(52.0 if texto != "" else 0.0)  # com símbolo, o nome vai embaixo dele
	if texto == "":
		draw_set_transform_matrix(Transform2D())
		return
	var L := 74.0
	var A := 74.0
	var r := Rect2(-L * 0.5, -A * 0.5, L, A)
	var madeira := Color(0.36, 0.21, 0.09)
	draw_rect(r.grow(5), Color(0.1, 0.06, 0.03))
	draw_rect(r.grow(3), madeira)
	draw_rect(r, Color(0.13, 0.09, 0.07))
	draw_rect(r.grow(-3), Color(0.9, 0.72, 0.36, 0.7), false, 1.5)
	for q in [r.position + Vector2(5, 5), Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), r.end - Vector2(5, 5)]:
		draw_circle(q, 2.2, Color(0.8, 0.65, 0.3))
	_simbolo(texto, Vector2.ZERO, 26.0)
	draw_set_transform_matrix(Transform2D())


## Tábua com o nome da casa, na largura do texto.
func _placa_nome(y: float) -> void:
	var fonte := ThemeDB.fallback_font
	var largo := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22.0
	var r := Rect2(-largo * 0.5, y - 14.0, largo, 28.0)
	draw_rect(r.grow(4), Color(0.1, 0.06, 0.03))
	draw_rect(r.grow(2), Color(0.36, 0.21, 0.09))
	draw_rect(r, Color(0.13, 0.09, 0.07))
	draw_string(fonte, Vector2(-largo * 0.5 + 11.0, y + 6.0), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.86, 0.45))


## Desenha o símbolo de um estabelecimento (moeda, bigorna, carretel, pão, espadas, cruz, livro).
func _simbolo(qual: String, c: Vector2, s: float) -> void:
	var ouro := Color(1.0, 0.82, 0.3)
	match qual:
		"Mercador":
			draw_circle(c, s, Color(0.45, 0.3, 0.05))
			draw_circle(c, s * 0.92, ouro)
			draw_arc(c, s * 0.66, 0, TAU, 24, Color(0.62, 0.42, 0.08), 2.5)
			draw_line(c + Vector2(0, -s * 0.4), c + Vector2(0, s * 0.4), Color(0.62, 0.42, 0.08), 3.0)
			draw_circle(c + Vector2(-s * 0.3, -s * 0.3), s * 0.12, Color(1, 1, 0.8, 0.8))
		"Ferreiro":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 0.15), c + Vector2(s * 0.55, -s * 0.15), c + Vector2(s, -s * 0.5), c + Vector2(s * 0.55, s * 0.05), c + Vector2(s * 0.35, s * 0.05), c + Vector2(s * 0.3, s * 0.45), c + Vector2(s * 0.7, s * 0.7), c + Vector2(-s * 0.7, s * 0.7), c + Vector2(-s * 0.3, s * 0.45), c + Vector2(-s * 0.35, s * 0.05), c + Vector2(-s, s * 0.05)]), Color(0.7, 0.72, 0.78))
			draw_line(c + Vector2(-s * 0.2, -s * 0.9), c + Vector2(s * 0.5, -s * 0.35), Color(0.55, 0.35, 0.15), 4.0)
			draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 1.0), Vector2(s * 0.5, s * 0.3)), Color(0.6, 0.62, 0.68))
		"Tecelagem":
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.8), Vector2(s * 1.4, s * 0.25)), Color(0.55, 0.38, 0.2))
			draw_rect(Rect2(c + Vector2(-s * 0.7, s * 0.55), Vector2(s * 1.4, s * 0.25)), Color(0.55, 0.38, 0.2))
			draw_rect(Rect2(c + Vector2(-s * 0.55, -s * 0.55), Vector2(s * 1.1, s * 1.1)), Color(0.75, 0.25, 0.35))
			for k in 4:
				draw_line(c + Vector2(-s * 0.55, -s * 0.4 + k * s * 0.27), c + Vector2(s * 0.55, -s * 0.3 + k * s * 0.27), Color(1, 0.7, 0.75, 0.8), 1.6)
			draw_line(c + Vector2(s * 0.5, -s * 0.9), c + Vector2(s * 0.9, s * 0.6), Color(0.85, 0.85, 0.9), 2.4)
		"Padaria":
			draw_circle(c + Vector2(0, s * 0.15), s * 1.05, Color(0.4, 0.22, 0.08))
			draw_circle(c, s, Color(0.85, 0.58, 0.25))
			draw_circle(c + Vector2(-s * 0.3, -s * 0.35), s * 0.35, Color(1, 0.8, 0.5, 0.7))
			for k in 3:
				draw_line(c + Vector2(-s * 0.5 + k * s * 0.5, -s * 0.5), c + Vector2(-s * 0.7 + k * s * 0.5, s * 0.35), Color(0.5, 0.28, 0.1), 2.6)
		"Guilda":
			for sx in [-1, 1]:
				draw_line(c + Vector2(-sx * s * 0.8, -s * 0.9), c + Vector2(sx * s * 0.8, s * 0.7), Color(0.85, 0.87, 0.92), 4.0)
				draw_line(c + Vector2(sx * s * 0.55, s * 0.45), c + Vector2(sx * s * 1.0, s * 0.2), Color(0.8, 0.6, 0.2), 4.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.45, -s * 0.5), c + Vector2(s * 0.45, -s * 0.5), c + Vector2(s * 0.4, s * 0.25), c + Vector2(0, s * 0.7), c + Vector2(-s * 0.4, s * 0.25)]), Color(0.2, 0.55, 0.3))
		"Templo":
			draw_rect(Rect2(c + Vector2(-s * 0.18, -s), Vector2(s * 0.36, s * 2.0)), Color(0.95, 0.88, 0.6))
			draw_rect(Rect2(c + Vector2(-s * 0.7, -s * 0.5), Vector2(s * 1.4, s * 0.34)), Color(0.95, 0.88, 0.6))
			draw_arc(c + Vector2(0, -s * 0.33), s * 0.95, 0, TAU, 24, Color(1, 0.95, 0.7, 0.5), 2.0)
		"Biblioteca":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.5), c + Vector2(-s, -s * 0.7), c + Vector2(-s, s * 0.6), c + Vector2(0, s * 0.8)]), Color(0.45, 0.25, 0.12))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.5), c + Vector2(s, -s * 0.7), c + Vector2(s, s * 0.6), c + Vector2(0, s * 0.8)]), Color(0.55, 0.32, 0.15))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.4), c + Vector2(-s * 0.88, -s * 0.58), c + Vector2(-s * 0.88, s * 0.5), c + Vector2(0, s * 0.68)]), Color(0.93, 0.87, 0.7))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.4), c + Vector2(s * 0.88, -s * 0.58), c + Vector2(s * 0.88, s * 0.5), c + Vector2(0, s * 0.68)]), Color(0.97, 0.92, 0.78))
			draw_line(c + Vector2(0, -s * 0.4), c + Vector2(0, s * 0.68), Color(0.4, 0.22, 0.1), 2.0)
		_:
			draw_circle(c, s, ouro)
