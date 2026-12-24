extends Node2D
## Colmeia num galho, para capturar com o laço e levar ao criadouro. Cada jogador tem as suas; a
## colmeia volta depois de um tempo. Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const VOLTA := 600.0
const Sitio := preload("res://scripts/world/sitio.gd")
const Decor := preload("res://scripts/world/continent_decor.gd")

var faixa := 1
var _volta := 0.0
var _arte: Sprite2D
var _abelhas: Node2D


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
	add_to_group("cenario")  # longe da tela some (o Perf cuida)
	_mostrar()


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
	_mostrar()
	return "Colmeia capturada! Leve ao criadouro."


func _process(delta: float) -> void:
	if _volta > 0.0:
		_volta -= delta
		if _volta <= 0.0:
			_mostrar()


## O galho seco com os favos (ou só o galho, depois de levada) e as abelhas em volta.
func _mostrar() -> void:
	if _arte == null:
		_arte = Sitio.desenho("faz_colmeia_brava")
		add_child(_arte)
		_abelhas = Sitio.Abelhas.new()
		_abelhas.fase = position.x
		_abelhas.altura = -68.0
		_abelhas.position = Vector2(15, 0)
		_abelhas.scale = Vector2(0.55, 0.55)
		add_child(_abelhas)
	var nome := "faz_colmeia_brava" if cheia() else "faz_colmeia_vazia"
	_arte.texture = load(Sitio.OBJ + nome + ".png")
	_arte.offset = -Sitio.ancora(nome)
	_abelhas.visible = cheia()
