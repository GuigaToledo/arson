extends Node2D
## Rocha de minério no mundo: dá de 2 a 4 minérios, esgota e volta depois de um tempo. Cada jogador
## tem as suas (não passam pela rede). Sem class_name: quem usa faz preload.

const OBJ := "res://assets/objetos/"
## Ponto da imagem que fica no chão.
const APOIO := Vector2(75, 138)
const ESCALA := 0.5

static var _metais := {}

var metal := {}
var resta := 0
var _volta_em := 0
var _sprite: Sprite2D
var _t := 0.0


static func metais() -> Dictionary:
	if _metais.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/metais.json"))
		for m in (l if l is Array else []):
			_metais[str(m.id)] = m
	return _metais


## Monta todas as rochas do mapa (data/rochas.json).
static func espalhar(isl: Node2D) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/rochas.json"))
	var n := 0
	for r in (lista if lista is Array else []):
		var m: Dictionary = metais().get(str(r[0]), {})
		if m.is_empty():
			continue
		var rocha = load("res://scripts/world/rocha.gd").new()
		rocha.metal = m
		rocha.position = Iso.to_screen(Vector2(float(r[1]), float(r[2])))
		isl.entities.add_child(rocha)
		n += 1
	return n


func _ready() -> void:
	add_to_group("rochas")
	add_to_group("cenario")  # o Perf esconde o que está longe da tela
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.scale = Vector2(ESCALA, ESCALA)
	_sprite.position = -APOIO * ESCALA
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
	resta = randi_range(2, 4)
	_volta_em = 0
	_sprite.texture = load(OBJ + "rocha_%s.png" % metal.id)


func cheia() -> bool:
	return resta > 0


## Tira um minério; quando acaba, a rocha apaga e volta depois.
func tirar() -> void:
	resta -= 1
	if resta <= 0:
		_volta_em = Time.get_ticks_msec() + int(metal.volta) * 1000
		_sprite.texture = load(OBJ + "rocha_vazia.png")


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
	var pos := Vector2(-larg * 0.5, -66)
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.9))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.html(str(metal.cor)).lightened(0.35) if cheia() else Color(0.6, 0.57, 0.52))
