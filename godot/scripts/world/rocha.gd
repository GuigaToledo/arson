extends Node2D
## Recurso do mundo: rocha de minério ou árvore rara. Um trabalho a esgota; volta depois de um tempo.
## Cada jogador tem as suas (não passam pela rede). Sem class_name: quem usa faz preload.

const OBJ := "res://assets/objetos/"
## Ponto da imagem que fica no chão.
const APOIO := Vector2(75, 138)
const ESCALA := 0.5

static var _metais := {}
static var _madeiras := {}
## Altura do desenho na tela (para o toque e o nome).
var altura := 62.0

var metal := {}
var _cheia := true
## O que já saiu desta rocha neste trabalho (sai aos poucos; quem vai embora antes leva só o que saiu).
var trab := {}
var _volta_em := 0
var _sprite: Sprite2D
var _t := 0.0


static func metais() -> Dictionary:
	if _metais.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/metais.json"))
		for m in (l if l is Array else []):
			_metais[str(m.id)] = m
	return _metais


static func madeiras() -> Dictionary:
	if _madeiras.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/madeiras.json"))
		for m in (l if l is Array else []):
			_madeiras[str(m.id)] = m
	return _madeiras


## Monta as rochas e as árvores raras do mapa.
static func espalhar(isl: Node2D) -> int:
	var n := 0
	for par in [["res://data/rochas.json", metais()], ["res://data/arvores.json", madeiras()]]:
		var lista = JSON.parse_string(FileAccess.get_file_as_string(par[0]))
		for r in (lista if lista is Array else []):
			var m: Dictionary = par[1].get(str(r[0]), {})
			if m.is_empty():
				continue
			var no = load("res://scripts/world/rocha.gd").new()
			no.metal = m
			no.position = Iso.to_screen(Vector2(float(r[1]), float(r[2])))
			isl.entities.add_child(no)
			n += 1
	return n


func _ready() -> void:
	add_to_group("rochas")
	add_to_group("cenario")  # o Perf esconde o que está longe da tela
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.scale = Vector2(ESCALA, ESCALA)
	var apoio: Array = metal.get("apoio", [APOIO.x, APOIO.y])
	_sprite.position = -Vector2(float(apoio[0]), float(apoio[1])) * ESCALA
	if metal.has("apoio"):
		altura = float(apoio[1]) * ESCALA
	add_child(_sprite)
	var corpo := StaticBody2D.new()
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 15.0
	forma.shape = c
	corpo.position = Vector2(0, -6)
	corpo.add_child(forma)
	add_child(corpo)
	_encher()


func _encher() -> void:
	_cheia = true
	_volta_em = 0
	_sprite.texture = load(OBJ + str(metal.get("img", "rocha_" + str(metal.id))) + ".png")
	if metal.has("apoio"):
		_sprite.position = -Vector2(float(metal.apoio[0]), float(metal.apoio[1])) * ESCALA


func cheia() -> bool:
	return _cheia


## Minerada: apaga e volta depois.
func esgotar() -> void:
	_cheia = false
	trab = {}
	_volta_em = Time.get_ticks_msec() + int(metal.volta) * 1000
	_sprite.texture = load(OBJ + str(metal.get("vazia", "rocha_vazia")) + ".png")
	if metal.has("vazia"):
		_sprite.position = -Vector2(75, 40) * ESCALA  # o toco fica no pé da árvore


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.3:
		return
	_t = 0.0
	if _volta_em > 0 and Time.get_ticks_msec() >= _volta_em:
		_encher()
	queue_redraw()


func _draw() -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p == null or p.global_position.distance_squared_to(global_position) > 220.0 * 220.0:
		return
	var txt := "%s · nível %d" % [metal.nome, int(metal.nivel)] if cheia() else "esgotada"
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	# nas árvores o nome vai ao pé: em cima a copa cobriria
	var pos := Vector2(-larg * 0.5, 18.0 if metal.has("apoio") else -66.0)
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.9))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.html(str(metal.cor)).lightened(0.35) if cheia() else Color(0.6, 0.57, 0.52))
