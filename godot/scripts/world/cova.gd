extends Node2D
## Cova do Cemitério Velho: só o Necromancer cava, e só à noite. Cada uma abre uma vez por noite para cada jogador (game/almas.gd).
## Usa o mesmo trabalho das rochas (game/mineracao.gd): por isso está no grupo "rochas" e responde às mesmas perguntas delas.

const Almas := preload("res://scripts/game/almas.gd")
const Sitio := preload("res://scripts/world/sitio.gd")
const DESENHOS := ["cova", "cova2", "cova3"]

var metal := {"id": "cova", "nome": "Cova velha", "nivel": 1, "prof": "cova", "prof_nome": "Cova", "ferramenta": "", "gema": 0.0, "qtd_max": 1, "frac": 0.25,
	"xp": 0, "raridade": "", "cor": "#8a7a5a"}
var trab := {}
var prop: Node2D = null
var altura := 58.0
var n := 0
var _pivo: Node2D            # game/mineracao.gd sacode esta peça a cada golpe, como nas rochas
var _fechada: Sprite2D
var _aberta: Sprite2D
var _nevoa: CPUParticles2D
var _t := randf()


func _ready() -> void:
	add_to_group("rochas")
	add_to_group("cenario")
	_fechada = Sitio.desenho(DESENHOS[n % DESENHOS.size()])
	_aberta = Sitio.desenho("cova_aberta")
	_pivo = Node2D.new()
	add_child(_pivo)
	_pivo.add_child(_fechada)
	_pivo.add_child(_aberta)
	_nevoa = CPUParticles2D.new()
	_nevoa.amount = 7
	_nevoa.lifetime = 3.2
	var bafo := GradientTexture2D.new()      # mancha macia, sem borda
	bafo.fill = GradientTexture2D.FILL_RADIAL
	bafo.fill_from = Vector2(0.5, 0.5)
	bafo.fill_to = Vector2(0.5, 0.0)
	bafo.width = 48
	bafo.height = 48
	var b := Gradient.new()
	b.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
	b.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	bafo.gradient = b
	_nevoa.texture = bafo
	_nevoa.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_nevoa.emission_rect_extents = Vector2(24, 8)
	_nevoa.gravity = Vector2(0, -7)
	_nevoa.initial_velocity_max = 6.0
	_nevoa.scale_amount_min = 0.6
	_nevoa.scale_amount_max = 1.3
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.35, 0.9, 0.6, 0.0), Color(0.35, 0.9, 0.6, 0.30), Color(0.2, 0.5, 0.4, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_nevoa.color_ramp = g
	add_child(_nevoa)
	_mostrar()


func _dono():
	return get_tree().get_first_node_in_group("player")


func cheia() -> bool:
	var p = _dono()
	return p != null and Almas.noite() and not Almas.aberta(p, n)


func eh_arvore() -> bool:
	return false


## Por que não dá para cavar ("" = dá).
func recusa(pl) -> String:
	if not Almas.eh_dele(pl):
		return "Só o Necromancer sabe o que fazer com quem dorme aqui"
	if not Almas.noite():
		return "Os mortos só acordam à noite (faltam uns %d min)" % Almas.falta_noite()
	if Almas.aberta(pl, n):
		return "Você já abriu esta cova hoje. Amanhã à noite ela fecha de novo"
	return ""


func esgotar() -> void:
	trab = {}
	var p = _dono()
	if p == null:
		return
	Almas.marcar(p, n)
	_mostrar()
	Almas.desenterrar(p, global_position)


func _mostrar() -> void:
	var p = _dono()
	var ja: bool = p != null and Almas.aberta(p, n)
	_aberta.visible = ja
	_fechada.visible = not ja
	_nevoa.emitting = not ja and Almas.noite() and Almas.eh_dele(p)


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_mostrar()
