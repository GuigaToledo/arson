extends Node2D
## Colmeia num galho, para capturar com o laço e levar ao criadouro. Cada jogador tem as suas; a
## colmeia volta depois de um tempo. Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const VOLTA := 600.0
const Decor := preload("res://scripts/world/continent_decor.gd")

var faixa := 1
var _volta := 0.0
var _t := 0.0
var _na_tela := false


static func espalhar(isl: Node2D) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/colmeias.json"))
	var n := 0
	for c in (lista if lista is Array else []):
		var o = load("res://scripts/world/colmeia.gd").new()
		o.faixa = int(c[0])
		o.position = Iso.to_screen(Vector2(float(c[1]), float(c[2])))
		isl.entities.add_child(o)
		Decor.clareiras.append(Vector3(float(c[1]), float(c[2]), 3.0))
		n += 1
	return n


func _ready() -> void:
	add_to_group("colmeias")
	var v := VisibleOnScreenNotifier2D.new()
	v.rect = Rect2(-60, -110, 120, 130)
	v.screen_entered.connect(func(): _na_tela = true)
	v.screen_exited.connect(func(): _na_tela = false)
	add_child(v)


func cheia() -> bool:
	return _volta <= 0.0


func capturar(pl) -> String:
	if not cheia():
		return "Não deu: essa colmeia está vazia."
	if Aranhas.criacao(pl) < faixa:
		return "Não deu: criação nível %d." % faixa
	if pl.mp < Aranhas.MANA_LACO:
		return "Não deu: mana insuficiente."
	if not pl.add_loot("colmeia_%d" % faixa):
		return "Não deu: sem espaço na mochila."
	pl.mp -= Aranhas.MANA_LACO
	pl.ganhar_profissao("criacao", "Criação", 8 + faixa)
	_volta = VOLTA
	pl.save()
	queue_redraw()
	return "Colmeia capturada! Leve ao criadouro."


func _process(delta: float) -> void:
	if _volta > 0.0:
		_volta -= delta
		if _volta <= 0.0:
			queue_redraw()
	if _na_tela and cheia():
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	# tronco seco com um galho
	var casca := Color(0.33, 0.22, 0.13)
	draw_line(Vector2(-12, 2), Vector2(-9, -74), casca, 7.0)
	draw_line(Vector2(-9, -68), Vector2(16, -78), casca, 4.0)
	if not cheia():
		return
	draw_line(Vector2(11, -76), Vector2(11, -66), Color(0.2, 0.14, 0.08), 1.5)
	for i in 5:
		var larg: float = [6.0, 10.0, 12.0, 10.0, 6.0][i]
		draw_set_transform(Vector2(11, -62 + i * 6), 0.0, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, larg, Color(0.86, 0.6, 0.14) if i % 2 == 0 else Color(0.97, 0.74, 0.24))
		draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(11, -46), 2.6, Color(0.15, 0.08, 0.02))
	for i in 5:
		var a := _t * (1.6 + i * 0.3) + i * 1.3
		var p := Vector2(11, -52) + Vector2(cos(a) * (16.0 + i * 3), sin(a * 1.7) * 11.0)
		draw_circle(p, 1.9, Color(1.0, 0.85, 0.2))
		draw_line(p + Vector2(-1, -1.5), p + Vector2(1.5, -3), Color(1, 1, 1, 0.8), 1.0)
