extends HBoxContainer
## Aba Transmog do menu: à esquerda o personagem e os espaços do corpo; à direita as aparências que o jogador já desbloqueou para o
## espaço escolhido. Clicar numa veste só o desenho; os atributos continuam os da peça que está usando (game/transmog.gd).

const Transmog := preload("res://scripts/game/transmog.gd")
const Boneco := preload("res://scripts/ui/boneco.gd")
const Classe := preload("res://scripts/equipment/item_classe.gd")

var player: Player
var espaco: int = Transmog.S.CHEST
var classe := ""               # filtro da grade ("" = todas)
var faltando := false          # mostra também as que ainda não tem
var _boneco: Control
var _espacos := {}
var _grade: HFlowContainer
var _titulo: Label
var _fala: Label
var _filtros: HBoxContainer
var _original: Button
var _conjunto: Button
var _mostrado := ""


func _init() -> void:
	add_theme_constant_override("separation", 14)


func _ready() -> void:
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(380, 0)
	esq.add_theme_constant_override("separation", 6)
	add_child(esq)
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 6)
	esq.add_child(corpo)
	corpo.add_child(_coluna(Transmog.ESPACOS.slice(0, 5)))
	_boneco = Boneco.new()
	_boneco.escala = 3.2
	_boneco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boneco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(_boneco)
	corpo.add_child(_coluna(Transmog.ESPACOS.slice(5)))
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 8)
	for par in [["« Girar", -1], ["Girar »", 1]]:
		var b := UiKit.botao(par[0], func(): _boneco.girar(int(par[1])), 13)
		b.custom_minimum_size.x = 120
		g.add_child(b)
	esq.add_child(g)
	esq.add_child(UiKit.botao("Voltar tudo ao original", _limpar, 13))
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(dir)
	_titulo = UiKit.title("", 20)
	dir.add_child(_titulo)
	_filtros = HBoxContainer.new()
	_filtros.add_theme_constant_override("separation", 6)
	dir.add_child(_filtros)
	var rolo := ScrollContainer.new()
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dir.add_child(rolo)
	_grade = HFlowContainer.new()
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("h_separation", 8)
	_grade.add_theme_constant_override("v_separation", 8)
	rolo.add_child(_grade)
	_fala = UiKit.label("", 14)
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.custom_minimum_size.y = 40
	dir.add_child(_fala)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 8)
	dir.add_child(pe)
	_original = UiKit.botao("Aparência original", func(): _usar(""), 14)
	pe.add_child(_original)
	_conjunto = UiKit.botao("Vestir o conjunto inteiro", _vestir_conjunto, 14, true)
	pe.add_child(_conjunto)


func _coluna(quais: Array) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	for s: int in quais:
		var q := ItemSlot.new()
		q.custom_minimum_size = Vector2(60, 60)
		q.focus_mode = Control.FOCUS_ALL
		q.pressed.connect(func():
			espaco = s
			atualizar())
		v.add_child(q)
		_espacos[s] = q
	return v


func atualizar() -> void:
	if player == null or not is_node_ready():
		return
	Transmog.anotar(player)
	var chave := str([player.classe, Transmog.ids(player), player.aparencia])
	if chave != _mostrado:
		_mostrado = chave
		_boneco.mostrar(player.classe, Transmog.ids(player), player.aparencia)
	for s: int in _espacos:
		var q: ItemSlot = _espacos[s]
		q.set_item(player.vista.get_item(s) if player.vista != null else player.equipment.get_item(s), s)
		q.selected = s == espaco
		q.tooltip_text = EquipSlot.slot_name(s) + ("\nAparência trocada" if player.transmog.has(s) else "")
		q.queue_redraw()
	var tenho: Array = Transmog.lista(player, espaco)
	var tudo: Array = Transmog.todas(espaco)
	_titulo.text = "%s: %d de %d aparências" % [EquipSlot.slot_name(espaco), tenho.size(), maxi(tudo.size(), tenho.size())]
	_por_filtros()
	for f in _grade.get_children():
		_grade.remove_child(f)
		f.queue_free()
	var usada := str(player.transmog.get(espaco, ""))
	for id: String in tudo if faltando else tenho:
		if classe != "" and Classe.partes(id)[1] != classe:
			continue
		_grade.add_child(_cartao(id, player.visuais.has(id), id == usada))
	var real: EquipmentItem = player.equipment.get_item(espaco)
	if real == null:
		_dizer("Você não está usando nada neste espaço. A aparência escolhida aparece quando vestir uma peça.")
	elif usada == "":
		_dizer("Usando %s, com a aparência dela mesma." % real.display_name)
	else:
		_dizer("Usando %s com a aparência de %s. Os atributos continuam os de %s." % [real.display_name, ItemDB.get_item(usada).display_name, real.display_name])
	_original.disabled = usada == ""
	_conjunto.visible = _faltam_no_conjunto(usada).size() > 0


func _dizer(t: String) -> void:
	_fala.text = t


func _por_filtros() -> void:
	for f in _filtros.get_children():
		_filtros.remove_child(f)
		f.queue_free()
	for par in [["", "Todas"]] + Classe.NOMES.keys().map(func(k): return [k, Classe.NOMES[k]]):
		_filtros.add_child(UiKit.aba_botao(par[1], func():
			classe = par[0]
			atualizar(), classe == par[0], 13))
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filtros.add_child(vao)
	_filtros.add_child(UiKit.aba_botao("Mostrar as que faltam", func():
		faltando = not faltando
		atualizar(), faltando, 13))


func _cartao(id: String, tem: bool, em_uso: bool) -> Control:
	var it := ItemDB.get_item(id)
	var q := ItemSlot.new()
	q.custom_minimum_size = Vector2(76, 76)
	q.focus_mode = Control.FOCUS_ALL
	q.set_item(it, espaco)
	q.selected = em_uso
	var p := Classe.partes(id)
	q.tooltip_text = "%s\n%s, nível %d%s" % [it.display_name, Classe.NOMES[p[1]], p[0], "" if tem else "\nAinda não desbloqueada: consiga a peça uma vez"]
	q.set_meta("id", id)
	if tem:
		q.pressed.connect(func(): _usar("" if em_uso else id))
	else:
		q.modulate = Color(0.32, 0.32, 0.38, 0.8)
	return q


func _usar(id: String) -> void:
	Transmog.usar(player, espaco, id)
	atualizar()


func _limpar() -> void:
	for s in player.transmog.keys():
		Transmog.usar(player, int(s), "")
	atualizar()


## Outras peças do mesmo conjunto que o jogador já tem e ainda não está mostrando.
func _faltam_no_conjunto(id: String) -> Array:
	var p := Classe.partes(id)
	if p.is_empty():
		return []
	return Classe.PECAS.map(func(pc): return Classe.id_de(p[0], p[1], pc)).filter(func(o):
		return Transmog.base(o) != "" and player.visuais.has(o) and str(player.transmog.get(Transmog.espaco(o), "")) != o)


func _vestir_conjunto() -> void:
	for id: String in _faltam_no_conjunto(str(player.transmog.get(espaco, ""))):
		Transmog.usar(player, Transmog.espaco(id), id)
	atualizar()
