class_name HouseChest
extends Node2D
## Baú de uma casa à venda: compra a casa, guarda e tira coisas e escolhe onde acordar.
## A janela segue o mesmo estilo das conversas e dos menus.

var id := ""
var predio: Building
## Ponto onde o personagem acorda quando mora aqui (posição no mundo).
var acordar := Vector2.ZERO
var player: Player
var _camada: CanvasLayer
var _col: VBoxContainer
var _aba := "itens"
var _aviso := ""
var _placa: Node2D
var _t := 0.0


func _ready() -> void:
	add_to_group("casas")
	HouseStore.carregar()
	# placa na porta, para a casa ser encontrada da rua
	_placa = Node2D.new()
	_placa.z_index = 20
	_placa.top_level = true
	_placa.global_position = Iso.to_screen(predio.porta(0.1))
	_placa.draw.connect(_desenhar_placa)
	add_child(_placa)


func jogador_dentro() -> bool:
	if player == null:
		return false
	return Rect2(predio.og, predio.rect.size).grow(-0.1).has_point(Iso.to_grid(player.global_position))


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.3
		queue_redraw()
		_placa.queue_redraw()
	if _camada != null and (player == null or player.dead or Rules.gdist(global_position, player.global_position) > 4.5):
		fechar()


func _texto(onde: CanvasItem, y: float, txt: String, cor: Color, tam := 13) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	onde.draw_string_outline(f, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color.BLACK)
	onde.draw_string(f, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	if not jogador_dentro():
		return
	_texto(self, -62.0, "Baú de casa" if HouseStore.tem(id) else "Casa à venda · toque no baú", Color(1, 0.86, 0.5))


func _desenhar_placa() -> void:
	if player == null or jogador_dentro() or Rules.gdist(_placa.global_position, player.global_position) > 9.0:
		return
	var c: Array = HouseStore.dados(id)
	if HouseStore.tem(id):
		_texto(_placa, -118.0, "Sua casa · %s" % c[0], Color(0.65, 1.0, 0.65))
	else:
		_texto(_placa, -118.0, "%s · À venda por %d ouro" % [c[0], int(c[1])], Color(1, 0.86, 0.5))


# ------------------------------------------------------------ janela
func abrir(p: Player) -> void:
	player = p
	_aviso = ""
	if _camada != null:
		_render()
		return
	NpcDialog.talking = true
	_camada = CanvasLayer.new()
	_camada.layer = 5
	add_child(_camada)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(centro)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UiKit.box())
	centro.add_child(caixa)
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(600, 440))
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.custom_minimum_size = Vector2(r.size.x - 28, minf(r.size.y, vp.y - 40.0))
	caixa.add_child(rolagem)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_col)
	_render()


func fechar() -> void:
	if _camada == null:
		return
	NpcDialog.talking = false
	_camada.queue_free()
	_camada = null
	_col = null


func _unhandled_input(ev: InputEvent) -> void:
	if _camada != null and ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func _linha(texto: String, botao: String, acao: Callable, ativo := true) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UiKit.label(texto, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := UiKit.button(botao, acao, 13)
	b.custom_minimum_size = Vector2(96, 36)
	b.disabled = not ativo
	h.add_child(b)
	_col.add_child(h)


func _fazer(msg: String) -> void:
	_aviso = msg
	_render()


func _render() -> void:
	if _col == null:
		return
	for f in _col.get_children():
		f.queue_free()
	var c: Array = HouseStore.dados(id)
	_col.add_child(UiKit.title(str(c[0]), 22))
	if _aviso != "":
		_col.add_child(UiKit.label(_aviso, 13, UiKit.EMBER))
	if not HouseStore.tem(id):
		var t := UiKit.label("À venda por %d de ouro. Baú com %d espaços, dividido entre todos os seus personagens neste aparelho, e você pode acordar aqui.\nVocê tem %d de ouro." % [int(c[1]), int(c[2]), player.gold], 15, UiKit.DIM)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_col.add_child(t)
		if id == HouseStore.CASA_PRESENTE and HouseStore.quest_casa_aceita(player):
			var pr := UiKit.label("Presente do templo: Lira pediu que esta casa fosse sua, sem custo.", 14, Color(0.65, 1.0, 0.65))
			pr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_col.add_child(pr)
			_col.add_child(UiKit.button("Receber a casa (grátis)", func(): _fazer(HouseStore.receber_presente(player, id)), 15, true))
		_col.add_child(UiKit.button("Comprar por %d ouro" % int(c[1]), func(): _fazer(HouseStore.comprar(player, id)), 15, true))
		_col.add_child(UiKit.button("Fechar", fechar, 14))
		return
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 6)
	for a in [["itens", "Itens"], ["saque", "Saque"], ["ouro", "Ouro"]]:
		var chave: String = a[0]
		var b := UiKit.button(a[1], func():
			_aba = chave
			_aviso = ""
			_render(), 14, _aba == chave)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(b)
	var sair := UiKit.button("Fechar", fechar, 14)
	sair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(sair)
	_col.add_child(topo)
	_col.add_child(UiKit.label("Baú sem limite · %d itens e %d pilhas guardados" % [HouseStore.itens.size(), HouseStore._pilhas(HouseStore.saque)] if HouseStore.ilimitado() else "Baú: %d/%d espaços" % [HouseStore.usados(), HouseStore.capacidade()], 13, UiKit.DIM))
	if player.casa == id:
		_col.add_child(UiKit.label("Você acorda aqui.", 13, Color(0.65, 1.0, 0.65)))
	else:
		_col.add_child(UiKit.button("Morar aqui (acordar nesta casa)", func():
			player.casa = id
			player.save()
			_fazer("Pronto: você passa a acordar aqui."), 13))
	match _aba:
		"itens":
			_col.add_child(UiKit.title("No baú", 16))
			if HouseStore.itens.is_empty():
				_col.add_child(UiKit.label("Nada guardado.", 13, UiKit.DIM))
			for iid in HouseStore.itens:
				var s := str(iid)
				_linha(_nome(s), "Pegar", func(): _fazer(HouseStore.pegar_item(player, s)))
			_col.add_child(UiKit.title("Na sua bolsa", 16))
			var vestidos: Array = player.equipment.to_ids().values()
			var algum := false
			for iid in player.bag:
				if vestidos.has(str(iid)):
					continue
				algum = true
				var s := str(iid)
				_linha(_nome(s), "Guardar", func(): _fazer(HouseStore.guardar_item(player, s)))
			if not algum:
				_col.add_child(UiKit.label("Só os itens vestidos (tire-os para guardar).", 13, UiKit.DIM))
		"saque":
			_col.add_child(UiKit.title("No baú", 16))
			if HouseStore.saque.is_empty():
				_col.add_child(UiKit.label("Nada guardado.", 13, UiKit.DIM))
			for k in HouseStore.saque:
				var s := str(k)
				_linha("%s ×%d" % [Loot.nome(s), int(HouseStore.saque[k])], "Pegar", func(): _fazer(HouseStore.pegar_saque(player, s)))
			_col.add_child(UiKit.title("Na sua bolsa", 16))
			if player.loot.is_empty():
				_col.add_child(UiKit.label("Sem saque.", 13, UiKit.DIM))
			for k in player.loot:
				var s := str(k)
				_linha("%s ×%d" % [Loot.nome(s), int(player.loot[k])], "Guardar", func(): _fazer(HouseStore.guardar_saque(player, s)))
		"ouro":
			_col.add_child(UiKit.label("No baú: %d ouro   ·   com você: %d ouro" % [HouseStore.ouro, player.gold], 15))
			for q in [100, 1000]:
				var v: int = q
				_linha("Guardar %d" % v, "Guardar", func():
					HouseStore.mover_ouro(player, v)
					_fazer(""), player.gold > 0)
				_linha("Tirar %d" % v, "Tirar", func():
					HouseStore.mover_ouro(player, -v)
					_fazer(""), HouseStore.ouro > 0)
			_linha("Guardar todo o ouro", "Guardar", func():
				HouseStore.mover_ouro(player, player.gold)
				_fazer(""), player.gold > 0)
			_linha("Tirar todo o ouro", "Tirar", func():
				HouseStore.mover_ouro(player, -HouseStore.ouro)
				_fazer(""), HouseStore.ouro > 0)


func _nome(iid: String) -> String:
	var it := ItemDB.get_item(iid)
	if it == null:
		return iid
	var s := "%s (nv %d)" % [it.display_name, it.level_req]
	return s if it.detalhes == "" else s + "\n" + it.detalhes
