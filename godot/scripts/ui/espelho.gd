extends CanvasLayer
## "Mudar aparência", aberta pela aba Personagem: raça, pele, cabelo, barba, olhos e mostrar o elmo. De graça, quando quiser.

const Boneco := preload("res://scripts/ui/boneco.gd")
const Opcoes := preload("res://scripts/ui/aparencia_opcoes.gd")

var player: Player
var _a := {}
var _bo: Control
var _lista: VBoxContainer


static func abrir(onde: Node, p: Player) -> void:
	var e = load("res://scripts/ui/espelho.gd").new()
	e.player = p
	onde.add_child(e)


func _ready() -> void:
	layer = 40
	_a = Aparencia.valida(player.aparencia)
	add_child(UiKit.veu(0.72, 2.0))
	var vp := get_viewport().get_visible_rect().size
	var col := UiKit.montar_janela(self, Vector2(minf(1040.0, vp.x - 40.0), minf(610.0, vp.y - 24.0)), queue_free)
	Foco.janela(col.get_parent(), queue_free, {"prende": true})
	col.add_child(UiKit.cabeca("Mudar aparência", 24))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(h)
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(330, 0)
	h.add_child(esq)
	_bo = Boneco.new()
	_bo.escala = 3.2
	_bo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(_bo)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	esq.add_child(g)
	for par in [["« Girar", -1], ["Girar »", 1]]:
		var b := UiKit.button(par[0], func(): _bo.girar(int(par[1])), 14)
		b.custom_minimum_size = Vector2(120, 34)
		g.add_child(b)
	var rolo := ScrollContainer.new()
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rolo)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 9)
	rolo.add_child(_lista)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 10)
	col.add_child(pe)
	for x in [["Voltar", queue_free, false], ["Sortear", _sortear, false], ["Ficar assim", _aplicar, true]]:
		var b := UiKit.button(x[0], x[1], 15, x[2])
		b.custom_minimum_size = Vector2(170, 38)
		pe.add_child(b)
	_montar()
	_mostra()


func _montar() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	_lista.add_child(UiKit.title("Raça", 17))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 7)
	f.add_theme_constant_override("v_separation", 7)
	_lista.add_child(f)
	for r in Aparencia.opcoes("raca"):
		var b := Button.new()
		b.text = str(r.nome)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(108, 32)
		UiKit.vestir_botao(b, 14, false, str(r.id) == str(_a.raca), 8)
		b.pressed.connect(_raca.bind(str(r.id)))
		f.add_child(b)
	Opcoes.montar(_lista, _a, _mudou)


func _raca(id: String) -> void:
	_a.raca = id
	_a.merge(Aparencia.valida(_a), true)      # a pele depende da raça
	_montar.call_deferred()
	_mostra()


func _sortear() -> void:
	Opcoes.sortear(_a)
	_montar.call_deferred()
	_mostra()


## O que o personagem está usando, sem o elmo: aqui o que interessa é ver o rosto e o cabelo.
func _mostra() -> void:
	var itens: Dictionary = preload("res://scripts/game/transmog.gd").ids(player)
	itens.erase(EquipSlot.Slot.HEAD)
	_bo.mostrar(player.classe, itens, _a)


func _mudou() -> void:
	_bo.vestir(_a)


func _aplicar() -> void:
	player.aparencia = Aparencia.valida(_a)
	Aparencia.aplicar(player.visual, player.aparencia)
	player.save()
	queue_free()
