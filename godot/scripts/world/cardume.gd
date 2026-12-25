extends Node2D
## Cardume: um lugar de pesca que aparece na beira da água, rende alguns peixes e muda de ponto no mesmo lago.
## Usa o mesmo trabalho das rochas (game/mineracao.gd): está no grupo "rochas" e responde às mesmas perguntas delas.
## Os lugares vêm de data/pesqueiros.json (ferramentas/gerar_pesqueiros.py) e os peixes de data/peixes.json. Sem class_name.

const MUDA := 4.0            # segundos até reaparecer noutro ponto
static var _peixes: Array = []
static var _sh: Shader

var metal := {"id": "pesca", "nome": "Cardume", "nivel": 1, "prof": "pesca", "prof_nome": "Pesca", "ferramenta": "vara", "item": "peixe_", "gema": 0.0,
	"qtd_max": 14, "xp": 18, "raridade": "", "cor": "#9fdcff"}
var trab := {}
var prop: Node2D = null
var altura := 26.0
var peixes: Array = []       # as espécies deste lago, da mais fácil para a mais difícil
var pts: Array = []          # [água x, y, margem x, y]
var margem := Vector2.ZERO   # onde ficar para pescar (na tela)
var _i := 0
var _pivo: Node2D
var _agua: Sprite2D
var _volta := 0.0
var _t := randf()


static func especies() -> Array:
	if _peixes.is_empty():
		var l = JSON.parse_string(FileAccess.get_file_as_string("res://data/peixes.json"))
		_peixes = l if l is Array else []
	return _peixes


static func especie(id: String) -> Dictionary:
	for p in especies():
		if p.id == id:
			return p
	return {}


## Põe os cardumes no mapa. Nada passa pela rede: cada jogador tem os seus.
static func espalhar(ilha: Node2D) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/pesqueiros.json"))
	var n := 0
	for l in (lista if lista is Array else []):
		for k in int(l.n):
			var c = load("res://scripts/world/cardume.gd").new()
			c.peixes = l.peixes.map(func(id): return especie(str(id))).filter(func(e): return not e.is_empty())
			c.pts = l.pts
			c._i = int(float(k) * l.pts.size() / float(l.n))
			if c.peixes.is_empty():
				c.free()
				continue
			c._por()
			ilha.entities.add_child(c)
			n += 1
	return n


func _ready() -> void:
	add_to_group("rochas")
	add_to_group("cardumes")
	add_to_group("cenario")
	metal = metal.duplicate()
	metal.nivel = int(peixes[0].nivel)
	metal.nome = "Cardume de " + str(peixes[-1].nome)
	metal.cor = str(peixes[-1].cor)
	if _sh == null:
		_sh = load("res://shaders/cardume.gdshader")
	_pivo = Node2D.new()
	add_child(_pivo)
	_agua = Sprite2D.new()
	var branco := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	branco.fill(Color.WHITE)
	_agua.texture = ImageTexture.create_from_image(branco)
	_agua.scale = Vector2(32, 16)
	var m := ShaderMaterial.new()
	m.shader = _sh
	var c := Color.html(metal.cor)
	m.set_shader_parameter("peixe", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("semente", randf() * 40.0)
	_agua.material = m
	_agua.z_index = -2
	_pivo.add_child(_agua)


func _por() -> void:
	var p: Array = pts[_i % pts.size()]
	position = Iso.to_screen(Vector2(float(p[0]), float(p[1])))
	margem = Iso.to_screen(Vector2(float(p[2]), float(p[3])))


func cheia() -> bool:
	return _volta <= 0.0


func eh_arvore() -> bool:
	return false


## Por que não dá para pescar ("" = dá).
func recusa(pl) -> String:
	if not pl.ferramentas.has("vara"):
		return "Você precisa de uma vara de pesca (a Iara vende na peixaria do porto)"
	if pl.nivel_de("pesca") < int(metal.nivel):
		return "%s: pesca nível %d (você tem %d)" % [metal.nome, int(metal.nivel), pl.nivel_de("pesca")]
	if not cheia():
		return "O cardume se espalhou; já aparece noutro ponto"
	return ""


## O peixe que mordeu: quase sempre o melhor que o nível alcança; às vezes um mais fácil.
func oque(pl) -> Dictionary:
	var pode: Array = peixes.filter(func(e): return int(e.nivel) <= pl.nivel_de("pesca"))
	if pode.is_empty():
		pode = [peixes[0]]
	var i := pode.size() - 1
	while i > 0 and randf() < 0.3:
		i -= 1
	return pode[i]


func esgotar() -> void:
	trab = {}
	_volta = MUDA
	create_tween().tween_property(_pivo, "modulate:a", 0.0, 0.8)


func _process(delta: float) -> void:
	if _volta > 0.0:
		_volta -= delta
		if _volta <= 0.0:
			# outro ponto do mesmo lago, sem cair em cima de outro cardume
			var livres := range(pts.size()).filter(func(k): return k != _i % pts.size() and not get_tree().get_nodes_in_group("cardumes").any(func(c):
				return c != self and c.position.distance_squared_to(Iso.to_screen(Vector2(float(pts[k][0]), float(pts[k][1])))) < 14400.0))
			if not livres.is_empty():
				_i = livres.pick_random()
			_por()
			create_tween().tween_property(_pivo, "modulate:a", 1.0, 0.8)
		return
	_t += delta
	if _t > 0.4:
		_t = 0.0
		queue_redraw()


func _draw() -> void:
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p == null or not cheia() or p.global_position.distance_squared_to(global_position) > 220.0 * 220.0:
		return
	var txt := "%s · pesca nível %d" % [metal.nome, int(metal.nivel)]
	var fonte := ThemeDB.fallback_font
	var larg := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string_outline(fonte, Vector2(-larg * 0.5, 34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.9))
	draw_string(fonte, Vector2(-larg * 0.5, 34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.html(str(metal.cor)).lightened(0.35))
