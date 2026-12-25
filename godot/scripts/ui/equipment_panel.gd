## Parte 2 de 2 de equipment_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name EquipmentPanel
extends "res://scripts/ui/equipment_panel_p1.gd"


## O que a mochila tem para este espaço. Varrer o catálogo inteiro (cada joia fabricada fica
## registrada) e a mochila de novo para cada um travava ao equipar anel, colar ou foco.
func _opcoes_do_espaco(slot: int, so_nivel: bool) -> Array:
	var out: Array = []
	var ja := {}
	for id in player.bag:
		var s := str(id)
		if ja.has(s):
			continue
		ja[s] = true
		var it := ItemDB.get_item(s)
		if it == null or not EquipSlot.cabe(it.slot, slot):
			continue
		if not player.serve_na_classe(it):
			continue
		if so_nivel and player.level < it.level_req:
			continue
		out.append(it)
	out.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return out


func _cycle(slot: int) -> void:
	var options := _opcoes_do_espaco(slot, true)
	if options.is_empty():
		# tem o item mas não o nível: avisa em vez de não fazer nada
		var locked := _opcoes_do_espaco(slot, false)
		_sel_loot = ""
		if locked.is_empty():
			info_label.text = "%s: você ainda não tem item para este espaço (compre nas lojas ou cace)." % EquipSlot.slot_name(slot)
		else:
			var parts := PackedStringArray()
			for it in locked:
				parts.append("%s (nível %d)" % [it.display_name, it.level_req])
			info_label.text = "Você é nível %d. Precisa de: %s" % [player.level, ", ".join(parts)]
		_refresh()
		return
	var cur := player.equipment.get_item(slot)
	if slot == EquipSlot.Slot.BACKPACK and cur != null:      # a bolsa não sai das costas
		info_label.text = "%s  ·  %d espaços\n%s" % [cur.display_name, player.espacos(), cur.detalhes]
		return
	# o anel que está no outro dedo não entra na troca
	if slot in ANEIS:
		var outro := player.equipment.get_item(ANEIS[0] if slot == ANEIS[1] else ANEIS[1])
		options.erase(outro)
	var idx := options.find(cur)
	if idx + 1 < options.size():
		player.equipment.equip_to(slot, options[idx + 1])
	else:
		player.equipment.unequip(slot)
	var it := player.equipment.get_item(slot)
	_sel_loot = ""
	if it:
		info_label.text = "%s  ·  nv %d\n%s" % [it.display_name, it.level_req, _texto_item(it)]
	else:
		var n_own := _opcoes_do_espaco(slot, false).size()
		info_label.text = "%s vazio  ·  você tem %d item(ns) para este espaço" % [EquipSlot.slot_name(slot), n_own]
	_refresh()


func _ver_mochila() -> void:
	var Mo = player.Mochilas
	var t := "%s  ·  %d espaços" % [Mo.nome(player.mochila), player.espacos()]
	if player.mochila >= Mo.QUANTAS:
		t += "\nÉ a maior mochila que existe."
	else:
		var o: int = player.mochila + 1
		t += "\nPróxima (+%d): missão da guilda no nível %d, derrotar %s." % [Mo.POR_MOCHILA, int(Mo.missao(o).nivel), Mo.nome_chefe(o)]
	_sel_loot = ""
	info_label.text = t
	_refresh()


func _organizar() -> void:
	player.organizar_mochila()
	_sel_loot = ""
	info_label.text = "Mochila organizada: poções, equipamentos do melhor para o pior e o saque."
	# volta para o começo da lista
	var rolagem := _grade.get_parent() as ScrollContainer
	if rolagem != null:
		rolagem.scroll_vertical = 0
	_refresh()


## Alterna entre a bolsa e a ficha com todos os valores.
func ver_ficha() -> void:
	var abrir := not ficha.visible
	ficha.visible = abrir
	for c in _normais:
		c.visible = not abrir
	_bt_ficha.text = "Voltar à mochila" if abrir else "Ficha completa"
	if abrir:
		ficha.atualizar()
	else:
		_refresh()


## Veste a melhor combinação do rank (dano, defesa, velocidade, mana, vida).
func _equip_best() -> void:
	var trocas := 0
	var antes: Array = player.Ranking.notas(player.Ranking.total(player.equipment.all()), player.classe)
	var escolha := player.melhores_equipamentos()
	for s in escolha:
		if player.equipment.get_item(s) != escolha[s]:
			player.equipment.equip_to(s, escolha[s])
			trocas += 1
	_sel_loot = ""
	info_label.text = ("Equipados os melhores itens (%d troca(s))." % trocas) if trocas > 0 else "Você já está com os melhores itens que tem."
	# o que mudou, na ordem da prioridade
	var agora: Array = player.Ranking.notas(player.Ranking.total(player.equipment.all()), player.classe)
	var partes := PackedStringArray()
	var nomes := ["dano", "defesa", "velocidade", "mana", "vida"]
	for k in nomes.size():
		var d := int(round(agora[k] - antes[k]))
		partes.append(nomes[k] + (" %+d" % d if trocas > 0 else " %d" % int(round(agora[k]))))
	info_label.text += "\n" + " > ".join(partes)
	_refresh()


func _build() -> void:
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.POCO, 0.97), UiKit.FIO, 6, 8))
	add_child(panel)
	Foco.janela(panel, toggle)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var title := UiKit.title("Personagem", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	gold_label = UiKit.label("", 15, UiKit.MOEDA, true)
	top.add_child(gold_label)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(10, 0)
	top.add_child(gap)
	_bt_ficha = UiKit.button("Ficha completa", ver_ficha, 12)
	_bt_ficha.custom_minimum_size = Vector2(112, 30)
	top.add_child(_bt_ficha)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(8, 0)
	top.add_child(gap2)
	var close := UiKit.button("X", toggle, 16)
	_bt_fechar = close
	close.custom_minimum_size = Vector2(38, 30)
	top.add_child(close)

	# vitrine (mago + espaços) e atributos
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	vb.add_child(body)
	_show = Control.new()
	_show.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_show.custom_minimum_size = Vector2(300, 6 * 40 + 4)
	_show.clip_contents = true
	body.add_child(_show)
	var bg := ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SpellTree.BG_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("seed", 5.3)
	m.set_shader_parameter("base", UiKit.NOITE)
	m.set_shader_parameter("glow", Color(0.20, 0.17, 0.42))
	bg.material = m
	_show.add_child(bg)
	var deco := Control.new()
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	deco.draw.connect(_draw_show.bind(deco))
	_show.add_child(deco)
	_portrait = AnimatedSprite2D.new()
	_portrait.centered = true
	_show.add_child(_portrait)
	for slot in LEFT + RIGHT + ANEIS + [EquipSlot.Slot.BACKPACK, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND]:
		var b := ItemSlot.new()
		b.slot = slot
		b.hint = HINTS.get(slot, "")
		b.custom_minimum_size = Vector2(38, 38)
		b.size = Vector2(38, 38)
		b.pressed.connect(_cycle.bind(slot))
		_show.add_child(b)
		buttons[slot] = b
	_bt_mochila = ItemSlot.new()
	_bt_mochila.custom_minimum_size = Vector2(38, 38)
	_bt_mochila.size = Vector2(38, 38)
	_bt_mochila.pressed.connect(_ver_mochila)
	_show.add_child(_bt_mochila)
	_show.resized.connect(_lay_show)

	_stats = Control.new()
	_stats.custom_minimum_size = Vector2(170, 0)
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.draw.connect(_draw_stats)
	body.add_child(_stats)

	# bolsa: uma grade só (poções, equipamentos guardados e saque dividem os espaços)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	vb.add_child(tabs)
	_bag_title = UiKit.label("Bolsa", 14, UiKit.GOLD)
	_bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(_bag_title)
	var org := UiKit.button("Organizar", _organizar, 12)
	org.custom_minimum_size = Vector2(88, 28)
	org.tooltip_text = "Poções, equipamentos do melhor para o pior e por último o saque"
	tabs.add_child(org)
	var off := UiKit.button("Equipar melhores", _equip_best, 12, true)
	off.custom_minimum_size = Vector2(118, 28)
	tabs.add_child(off)
	var filtro := CheckBox.new()
	filtro.text = "Só pegar equipamentos da minha classe, do meu nível para cima"
	filtro.tooltip_text = "Equipamento de outra classe ou abaixo do seu nível que cair de monstro não vai para a bolsa. Itens únicos de chefe vêm sempre."
	filtro.add_theme_font_size_override("font_size", UiKit.fs(12))
	filtro.add_theme_color_override("font_color", UiKit.TEXTO)
	filtro.focus_mode = Control.FOCUS_NONE
	filtro.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Settings.load_all()
	filtro.button_pressed = Settings.auto.get("so_meu_nivel", false)
	filtro.toggled.connect(func(b: bool):
		Settings.auto["so_meu_nivel"] = b
		Settings.save())
	vb.add_child(filtro)
	var pages := PanelContainer.new()
	pages.add_theme_stylebox_override("panel", UiKit.inner(UiKit.NOITE, UiKit.FIO, 4, 4))
	vb.add_child(pages)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(0, 2 * (CELL + 3) + 2)
	pages.add_child(stack)
	_grade = _grid_page(stack).get_child(0)

	info_label = UiKit.label("", 13, UiKit.TEXTO)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(0, 34)
	vb.add_child(info_label)
	_normais = [body, tabs, filtro, pages, info_label]
	ficha = Ficha.new()
	ficha.player = player
	ficha.custom_minimum_size = Vector2(0, 6 * 40 + 4 + 2 * (CELL + 3) + 80)
	ficha.visible = false
	vb.add_child(ficha)
	Ficha.registrar.call_deferred(player)
	panel.visible = false
	_place()


func _registrar_depois() -> void:
	if _vai_registrar:
		return
	_vai_registrar = true
	(func():
		_vai_registrar = false
		player._recalc()
		Ficha.registrar(player)).call_deferred()


func bind(p: Player) -> void:
	player = p
	# por cima dos nomes e números do mundo
	layer = 6
	_build()
	player.equipment.equipment_changed.connect(func(_s, _i): _refresh())
	# a ficha compara com o que havia antes da troca (várias peças de uma vez contam juntas)
	player.equipment.equipment_changed.connect(func(_s, _i): _registrar_depois())
	get_viewport().size_changed.connect(_place)
	_refresh()


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and (k.physical_keycode == KEY_I or k.physical_keycode == KEY_B) and get_viewport().gui_get_focus_owner() == null:
		toggle()


func _unequip_all() -> void:
	for s in EquipSlot.all():
		if s != EquipSlot.Slot.BACKPACK:
			player.equipment.unequip(s)


func _process(_d: float) -> void:
	for sp in _pl:
		(sp as AnimatedSprite2D).frame = _portrait.frame
	# o saque, o ouro e a vida mudam enquanto você caça com a bolsa aberta
	if panel and panel.visible and Engine.get_process_frames() % 20 == 0:
		_refresh()
