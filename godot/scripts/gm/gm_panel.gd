class_name GmPanel
extends CanvasLayer
## Painel do Game Master (F2). Etapa 1: cabeçalho, aba Jogadores (dados reais dos jogadores online que
## este jogo conhece) e aba Sistema (desativar). As outras abas chegam nas próximas etapas, sem botões vazios.

var gm: GameMaster
var _paginas: Array = []


var _botoes: Array = []


func _mostrar(i: int) -> void:
	for k in _paginas.size():
		(_paginas[k] as Control).visible = k == i
		if k < _botoes.size():
			(_botoes[k] as Button).set_pressed_no_signal(k == i)


func abas_total() -> int:
	return _paginas.size()
var _caixa: PanelContainer
var _lista: VBoxContainer
var _busca: LineEdit
var _t := 0.0
const ROXO := Color(0.62, 0.4, 1.0)
const OURO := Color(1.0, 0.85, 0.4)


func _ready() -> void:
	layer = 30
	_caixa = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.045, 0.03, 0.075, 0.96)
	sb.border_color = ROXO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	_caixa.add_theme_stylebox_override("panel", sb)
	_caixa.set_anchors_preset(Control.PRESET_CENTER)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_caixa)
	# letra 25% menor em todo o painel (o tema vale para tudo que não define o próprio tamanho)
	var th := Theme.new()
	th.default_font_size = 12
	_caixa.theme = th
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_caixa.add_child(v)
	v.add_child(_txt("GAME MASTER", 24, OURO, true))
	v.add_child(_txt("GM — DEUS SUPREMO DA DESTRUIÇÃO", 14, ROXO.lightened(0.3), true))
	v.add_child(_txt("LEVEL %d | MAGIC LEVEL %d     STATUS: GOD MODE" % [GameMaster.NIVEL, GameMaster.NIVEL], 13, Color(0.7, 1.0, 0.75), true))
	# menu lateral com as abas (com 11 abas a barra de cima não cabia) e a página ao lado
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 8)
	v.add_child(corpo)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(112, 0)
	menu.add_theme_constant_override("separation", 3)
	corpo.add_child(menu)
	var pagina := Control.new()
	pagina.custom_minimum_size = Vector2(640, 380)
	pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(pagina)
	var abas := [["Jogadores", _aba_jogadores()], ["Poderes", _aba_poderes()], ["Itens", _aba_itens()], ["Criaturas", _aba_criaturas()],
		["NPCs", _aba_npcs()], ["Mundo", _aba_mundo()], ["Laboratório", _aba_lab()], ["Teleporte", _aba_teleporte()],
		["Sandbox", _aba_sandbox()], ["Moderação", _aba_moderacao()], ["Sistema", _aba_sistema()]]
	var grupo := ButtonGroup.new()
	_paginas.clear()
	for i in abas.size():
		var pg: Control = abas[i][1]
		var sc: ScrollContainer
		if pg is ScrollContainer:
			sc = pg
		else:
			sc = ScrollContainer.new()
			sc.add_child(pg)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		var conteudo := sc.get_child(0) as Control
		conteudo.custom_minimum_size.x = 600
		conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.visible = i == 0
		pagina.add_child(sc)
		_paginas.append(sc)
		var b := Button.new()
		b.text = str(abas[i][0])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = i == 0
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		b.pressed.connect(func(): _mostrar(idx))
		menu.add_child(b)
		_botoes.append(b)
	v.add_child(_txt("F2 fecha este painel", 11, Color(0.6, 0.55, 0.7), true))
	_atualizar()


func _txt(t: String, fs: int, c: Color, centro := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", maxi(8, int(round(fs * 0.75))))  # letra 25% menor
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if t.length() > 70 else TextServer.AUTOWRAP_OFF  # texto curto nunca quebra
	if not centro and t.length() > 70:
		l.custom_minimum_size = Vector2(540, 0)  # textos longos: sem isto ficavam numa coluna estreita
	if centro:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _aba_jogadores() -> Control:
	var v := VBoxContainer.new()
	_busca = LineEdit.new()
	_busca.placeholder_text = "Pesquisar personagem..."
	_busca.text_changed.connect(func(_t): _atualizar())
	v.add_child(_busca)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(0, 200)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_lista)
	v.add_child(sc)
	v.add_child(_txt("IP e identificador da instalação só existirão quando o servidor registrar os jogadores (etapas 8 e 9).", 11, Color(0.7, 0.62, 0.8)))
	return v


func _interruptor(v: VBoxContainer, nome: String, inicial: bool, ao_mudar: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = nome
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # o interruptor fica colado ao texto
	c.button_pressed = inicial
	c.toggled.connect(ao_mudar)
	v.add_child(c)
	return c


## Aba Itens: cria qualquer item do catálogo (ItemDB) e materiais (Loot) na mochila do GM, no catálogo real.
func _aba_itens() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var topo := HBoxContainer.new()
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar item ou material..."
	busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(busca)
	var raro := OptionButton.new()
	for r in ["Normal", "Comum", "Raro", "Épico"]:
		raro.add_item(r)
	topo.add_child(raro)
	var qtd := SpinBox.new()
	qtd.min_value = 1
	qtd.max_value = 9999
	qtd.value = 10
	qtd.tooltip_text = "Quantidade (materiais)"
	topo.add_child(qtd)
	var equipar := CheckBox.new()
	equipar.text = "Equipar"
	topo.add_child(equipar)
	v.add_child(topo)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 150)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	v.add_child(msg)
	var ouro := HBoxContainer.new()
	var sg := SpinBox.new()
	sg.min_value = 1
	sg.max_value = 100000000
	sg.value = 10000
	ouro.add_child(_txt("Ouro: ", 13, OURO))
	ouro.add_child(sg)
	var bg := Button.new()
	bg.text = "Dar ouro a mim"
	bg.pressed.connect(func():
		gm.p.gold += int(sg.value)
		msg.text = "+%d ouro" % int(sg.value))
	ouro.add_child(bg)
	var bl := Button.new()
	bl.text = "Esvaziar a mochila"
	bl.pressed.connect(func():
		gm.p.bag.clear()
		gm.p.loot.clear()
		msg.text = "Mochila esvaziada")
	ouro.add_child(bl)
	v.add_child(ouro)
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var achados: Array = []
		for id in ItemDB.items:
			var s := String(id)
			if s.contains("#"):
				continue
			var it: EquipmentItem = ItemDB.items[id]
			if f == "" or it.display_name.to_lower().contains(f) or s.to_lower().contains(f):
				achados.append(it)
		achados.sort_custom(func(a, b): return a.level_req < b.level_req)
		var n := 0
		for it in achados:
			if n >= 40:
				break
			n += 1
			var b := Button.new()
			b.text = "%s  (nv %d)" % [it.display_name, it.level_req]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var iid := String(it.id)
			b.pressed.connect(func():
				var id2 := iid if raro.selected == 0 else "%s#r.%d.%d" % [iid, raro.selected, randi() % 900 + 100]
				if gm.criar_item(id2, equipar.button_pressed):
					msg.text = "Criado: %s" % ItemDB.get_item(id2).display_name
				else:
					msg.text = "Não foi possível criar (já existe na mochila?)")
			lista.add_child(b)
		n = 0
		for mid in Loot.DATA:
			if n >= 15:
				break
			if f != "" and not Loot.nome(String(mid)).to_lower().contains(f) and not String(mid).contains(f):
				continue
			n += 1
			var bm := Button.new()
			bm.text = "[material] %s" % Loot.nome(String(mid))
			bm.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var m2 := String(mid)
			bm.pressed.connect(func():
				gm.p.add_loot(m2, int(qtd.value))
				msg.text = "+%d %s" % [int(qtd.value), Loot.nome(m2)])
			lista.add_child(bm)
	busca.text_changed.connect(func(_t): atualizar.call())
	atualizar.call()
	return v


func _aba_criaturas() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar criatura..."
	v.add_child(busca)
	var sel := _txt("Selecionada: (nenhuma)", 13, OURO)
	v.add_child(sel)
	var escolhida := [""]
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 90)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	var gr := GridContainer.new()
	gr.columns = 4
	var campos := {}
	for par in [["Quantidade", 1.0, 1.0, 50.0], ["Nível (0 = padrão)", 0.0, 0.0, 250.0], ["Vida (0 = padrão)", 0.0, 0.0, 99999999.0], ["Dano x", 1.0, 0.0, 1000.0], ["Velocidade x", 1.0, 0.1, 5.0], ["Distância (tiles)", 4.0, 1.5, 30.0]]:
		gr.add_child(_txt(str(par[0]), 11, Color(0.85, 0.82, 0.95)))
		var sb := SpinBox.new()
		sb.min_value = float(par[2])
		sb.max_value = float(par[3])
		sb.value = float(par[1])
		sb.step = 0.1 if float(par[3]) <= 1000.0 and float(par[2]) < 1.0 else 1.0
		gr.add_child(sb)
		campos[str(par[0])] = sb
	v.add_child(gr)
	var comp := OptionButton.new()
	for c in ["Agressiva", "Neutra (só reage se atacada)", "Passiva (nunca ataca)"]:
		comp.add_item(c)
	v.add_child(comp)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var h := HBoxContainer.new()
	var bi := Button.new()
	bi.text = "Invocar"
	bi.pressed.connect(func():
		if escolhida[0] == "":
			msg.text = "Escolha uma criatura na lista."
			return
		var modo: String = ["agressiva", "neutra", "passiva"][comp.selected]
		var feitas: Array = gm.invocar(escolhida[0], int(campos["Quantidade"].value), int(campos["Nível (0 = padrão)"].value), float(campos["Vida (0 = padrão)"].value),
			float(campos["Dano x"].value), float(campos["Velocidade x"].value), modo, float(campos["Distância (tiles)"].value))
		msg.text = "%d invocada(s): %s" % [feitas.size(), Monster.TYPES[escolhida[0]].name])
	h.add_child(bi)
	var br := Button.new()
	br.text = "Remover a mais próxima"
	br.pressed.connect(func(): msg.text = "%d removida(s)" % gm.remover_criaturas(false))
	h.add_child(br)
	var bt := Button.new()
	bt.text = "Remover todas do GM"
	bt.pressed.connect(func(): msg.text = "%d removida(s)" % gm.remover_criaturas(true))
	h.add_child(bt)
	v.add_child(h)
	v.add_child(msg)
	v.add_child(_txt("As criaturas do GM existem só neste jogo (os monstros do mundo pertencem a quem hospeda). Aliadas não estão disponíveis: nenhuma criatura do jogo luta ao lado do jogador.", 11, Color(0.85, 0.7, 0.55)))
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var n := 0
		var ids: Array = Monster.TYPES.keys()
		ids.sort_custom(func(a, b): return int(Monster.TYPES[a].get("nivel", 1)) < int(Monster.TYPES[b].get("nivel", 1)))
		for id in ids:
			var t: Dictionary = Monster.TYPES[id]
			if t.get("dummy", false) and f == "":
				continue
			if f != "" and not str(t.name).to_lower().contains(f) and not str(id).contains(f):
				continue
			if n >= 60:
				break
			n += 1
			var b := Button.new()
			b.text = "%s%s  (nv %d)" % [str(t.name), " [CHEFE]" if t.get("chefe", false) else "", int(t.get("nivel", 1))]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var tid := str(id)
			b.pressed.connect(func():
				escolhida[0] = tid
				sel.text = "Selecionada: %s" % str(Monster.TYPES[tid].name))
			lista.add_child(b)
	busca.text_changed.connect(func(_t): atualizar.call())
	atualizar.call()
	return v


func _aba_npcs() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(_txt("Todo NPC que vê o GM (raio de 11 tiles; um aviso por NPC a cada 45 s) para, se curva e fala; outros NPCs são chamados para ver; criaturas hostis fogem.", 12, Color(0.85, 0.82, 0.95)))
	var busca := LineEdit.new()
	busca.placeholder_text = "Pesquisar NPC..."
	v.add_child(busca)
	var sel := _txt("Selecionado: (nenhum)", 13, OURO)
	v.add_child(sel)
	var escolhido := [null]
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 100)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lista)
	v.add_child(sc)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var h := HBoxContainer.new()
	var acoes := [["Ir até", func(n): gm.teleportar(Iso.to_grid(n.global_position) + Vector2(1, 1))], ["Trazer", func(n): gm.npc_trazer(n)],
		["Congelar", func(n): gm.npc_congelar(n, true)], ["Descongelar", func(n): gm.npc_congelar(n, false)],
		["Forçar fala", func(n): gm.npc_falar(n, GameMaster.FALAS[randi() % GameMaster.FALAS.size()])], ["Remover", func(n): n.queue_free()]]
	for a in acoes:
		var b := Button.new()
		b.text = str(a[0])
		var fn: Callable = a[1]
		b.pressed.connect(func():
			var n = escolhido[0]
			if n == null or not is_instance_valid(n):
				msg.text = "Escolha um NPC na lista."
				return
			fn.call(n)
			msg.text = "%s: %s" % [str(b.text), str(n.display_name)])
		h.add_child(b)
	v.add_child(h)
	v.add_child(msg)
	var atualizar := func() -> void:
		for c in lista.get_children():
			c.queue_free()
		var f := busca.text.strip_edges().to_lower()
		var alvos: Array = []
		for n in get_tree().get_nodes_in_group("npc_corpos"):
			if is_instance_valid(n) and str(n.display_name) != "" and (f == "" or str(n.display_name).to_lower().contains(f)):
				alvos.append(n)
		alvos.sort_custom(func(a, b): return str(a.display_name) < str(b.display_name))
		for n in alvos.slice(0, 60):
			var b := Button.new()
			b.text = str(n.display_name)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var ref = n
			b.pressed.connect(func():
				escolhido[0] = ref
				sel.text = "Selecionado: %s" % str(ref.display_name))
			lista.add_child(b)
	busca.text_changed.connect(func(_t): atualizar.call())
	atualizar.call()
	return v


func _aba_mundo() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(_txt("Só aparecem controles que o jogo já suporta. Clima e estações ainda não existem no jogo (o sistema está em desenvolvimento); mudar a dificuldade global exige o servidor.", 12, Color(0.85, 0.7, 0.55)))
	var h := HBoxContainer.new()
	h.add_child(_txt("Hora do dia (0 = nascer do sol): ", 13, Color(0.9, 0.88, 1.0)))
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 0.99
	sl.step = 0.01
	sl.value = DayNight.now_phase()
	sl.custom_minimum_size = Vector2(240, 20)
	var rot := _txt(DayNight.clock_text(), 13, OURO)
	sl.value_changed.connect(func(x):
		gm.hora_fase(x)
		rot.text = DayNight.clock_text())
	h.add_child(sl)
	h.add_child(rot)
	v.add_child(h)
	var ht := HBoxContainer.new()
	for par in [["Dia", "dia"], ["Noite", "noite"], ["Relógio normal", "normal"]]:
		var b := Button.new()
		b.text = par[0]
		var modo: String = par[1]
		b.pressed.connect(func():
			gm.tempo(modo)
			sl.value = DayNight.now_phase()
			rot.text = DayNight.clock_text())
		ht.add_child(b)
	v.add_child(ht)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var raio := SpinBox.new()
	raio.min_value = 3
	raio.max_value = 60
	raio.value = 15
	var hr := HBoxContainer.new()
	hr.add_child(_txt("Raio (tiles): ", 13, Color(0.9, 0.88, 1.0)))
	hr.add_child(raio)
	v.add_child(hr)
	var h2 := HBoxContainer.new()
	var acoes := [["Forçar respawn (todas as mortas)", func(): return gm.forcar_respawn()], ["Limpar criaturas da região", func(): return gm.limpar_raio(float(raio.value))],
		["Reiniciar região", func(): return gm.reiniciar_regiao(float(raio.value))]]
	for a in acoes:
		var b := Button.new()
		b.text = str(a[0])
		var fn: Callable = a[1]
		b.pressed.connect(func(): msg.text = "%d criatura(s) afetada(s)" % int(fn.call()))
		h2.add_child(b)
	v.add_child(h2)
	var h3 := HBoxContainer.new()
	var cg := Button.new()
	cg.text = "Congelar o mundo (criaturas e NPCs)"
	cg.pressed.connect(func():
		gm.definir_paralisar(true, true)
		msg.text = "Mundo congelado")
	h3.add_child(cg)
	var dg := Button.new()
	dg.text = "Descongelar"
	dg.pressed.connect(func():
		gm.definir_paralisar(false, false)
		msg.text = "Mundo descongelado")
	h3.add_child(dg)
	v.add_child(h3)
	v.add_child(msg)
	return v


func _aba_lab() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Diagnóstico", 13, OURO))
	_interruptor(v, "Mostrar FPS, nós e criaturas", gm.diag_fps, func(b):
		gm.diag_fps = b
		gm.definir_diag())
	_interruptor(v, "Mostrar coordenadas e região", gm.diag_coords, func(b):
		gm.diag_coords = b
		gm.definir_diag())
	_interruptor(v, "Mostrar hitboxes (criaturas e jogador)", gm.diag_hitboxes, func(b): gm.diag_hitboxes = b)
	v.add_child(_txt("Magias (ignoram mana e recarga; a magia sai na direção do mouse)", 13, OURO))
	var h := HBoxContainer.new()
	var op := OptionButton.new()
	var ids: Array = gm.ids_magias()
	for id in ids:
		op.add_item("%s — %s" % [str(id), str(Spells.get_spell(str(id), gm.p.classe).get("nome", id))])
	h.add_child(op)
	var bm := Button.new()
	bm.text = "Executar"
	bm.pressed.connect(func():
		if op.selected >= 0 and op.selected < ids.size():
			_fechar_e(func(): gm.executar_magia(str(ids[op.selected]))))
	h.add_child(bm)
	v.add_child(h)
	v.add_child(_txt("Medidor de DPS", 13, OURO))
	var msg := _txt("Cria um boneco de treino e mede o dano por 10 s.", 12, Color(0.6, 1, 0.7))
	var hd := HBoxContainer.new()
	var bd := Button.new()
	bd.text = "Criar boneco e medir 10 s"
	bd.pressed.connect(func():
		msg.text = "Medindo... ataque o boneco" if gm.iniciar_dps() else "Não foi possível criar o boneco")
	hd.add_child(bd)
	v.add_child(hd)
	v.add_child(msg)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func():
		if not gm.dps.is_empty() and float(gm.dps.resultado) >= 0.0:
			msg.text = "DPS medido: %d por segundo" % int(gm.dps.resultado))
	v.add_child(timer)
	return sc


func _fechar_e(acao: Callable) -> void:
	# a magia precisa do mouse sobre o mundo: fecha o painel, executa e deixa F2 para reabrir
	var gm_ref := gm
	queue_free()
	gm_ref._painel = null
	acao.call()


func _aba_sandbox() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Pontos de restauração guardam posição, mochila, saque, ouro, equipamento e hora do dia. Restaurar também remove as criaturas do GM. Limites: não desfaz criaturas mortas (elas renascem sozinhas), NPCs removidos (voltam ao reabrir o jogo) nem nada que dependa do servidor. O personagem real nunca é alterado pelo GM.", 12, Color(0.85, 0.7, 0.55)))
	var h := HBoxContainer.new()
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome do ponto"
	nome.custom_minimum_size = Vector2(200, 0)
	h.add_child(nome)
	var criar := Button.new()
	criar.text = "Criar ponto de restauração"
	h.add_child(criar)
	v.add_child(h)
	var pts := VBoxContainer.new()
	v.add_child(pts)
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	v.add_child(msg)
	var montar := func() -> void:
		for c in pts.get_children():
			c.queue_free()
		for k in gm.pontos:
			var b := Button.new()
			b.text = "Restaurar: %s" % str(k)
			var kk: String = str(k)
			b.pressed.connect(func(): msg.text = "Restaurado: %s" % kk if gm.restaurar_ponto(kk) else "Ponto não existe")
			pts.add_child(b)
	criar.pressed.connect(func():
		gm.criar_ponto(nome.text.strip_edges() if nome.text.strip_edges() != "" else "Ponto %d" % (gm.pontos.size() + 1))
		nome.text = ""
		montar.call())
	montar.call()
	var lim := Button.new()
	lim.text = "Limpar entidades criadas pelo GM"
	lim.pressed.connect(func(): msg.text = "%d criatura(s) removida(s)" % gm.remover_criaturas(true))
	v.add_child(lim)
	v.add_child(_txt("Registro das alterações do GM", 13, OURO))
	var reg := _txt("", 11, Color(0.9, 0.88, 1.0))
	v.add_child(reg)
	var timer := Timer.new()
	timer.wait_time = 0.7
	timer.autostart = true
	timer.timeout.connect(func():
		var ult: Array = gm.historico.slice(maxi(0, gm.historico.size() - 25))
		ult.reverse()
		reg.text = "
".join(ult) if not ult.is_empty() else "(nada registrado ainda)")
	v.add_child(timer)
	return sc


func _aba_moderacao() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	if GameMaster.token == "":
		v.add_child(_txt("Banimentos e doações são decididos pelo servidor e exigem o token de administrador (ele não fica gravado no jogo). Cole o token abaixo ou digite no chat: /gm token <valor>. Depois feche e reabra este painel.", 12, Color(0.9, 0.85, 1.0)))
		var le := LineEdit.new()
		le.secret = true
		le.placeholder_text = "Token de administrador"
		v.add_child(le)
		var bt := Button.new()
		bt.text = "Usar token nesta sessão"
		bt.pressed.connect(func():
			GameMaster.token = le.text.strip_edges()
			le.text = ""
			Registro.add("aviso", "Token guardado. Reabra o painel (F2)."))
		v.add_child(bt)
		return sc
	var msg := _txt("", 12, Color(0.6, 1, 0.7))
	var sel := _txt("Jogador: (nenhum)", 13, OURO)
	var escolhido := [{}]
	v.add_child(sel)
	var lista := VBoxContainer.new()
	v.add_child(lista)
	var atualizar := func() -> void:
		gm.api("/admin/jogadores", HTTPClient.METHOD_GET, {}, func(codigo: int, j):
			for c in lista.get_children():
				c.queue_free()
			if codigo != 200 or not j is Array:
				msg.text = "Não foi possível listar (código %d)" % codigo
				return
			for jg in j:
				var b := Button.new()
				b.text = "%s · instalação %s · IP %s" % [str(jg.get("nome", "?")), str(jg.get("inst", "")).substr(0, 8), str(jg.get("ip", "?"))]
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var ref: Dictionary = jg
				b.pressed.connect(func():
					escolhido[0] = ref
					sel.text = "Jogador: %s (instalação %s, IP %s)" % [str(ref.get("nome", "?")), str(ref.get("inst", "")), str(ref.get("ip", "?"))])
				lista.add_child(b))
	var ha := Button.new()
	ha.text = "Atualizar lista de jogadores online"
	ha.pressed.connect(func(): atualizar.call())
	v.add_child(ha)
	var cks := HBoxContainer.new()
	var c1 := CheckBox.new()
	c1.text = "Personagem"
	c1.button_pressed = true
	var c2 := CheckBox.new()
	c2.text = "Instalação/dispositivo"
	var c3 := CheckBox.new()
	c3.text = "IP"
	cks.add_child(c1)
	cks.add_child(c2)
	cks.add_child(c3)
	v.add_child(cks)
	var dur := OptionButton.new()
	for d in ["5 minutos", "15 minutos", "30 minutos", "60 minutos", "Permanente"]:
		dur.add_item(d)
	v.add_child(dur)
	var motivo := LineEdit.new()
	motivo.placeholder_text = "Motivo (opcional)"
	v.add_child(motivo)
	var hb := HBoxContainer.new()
	var banir := Button.new()
	banir.text = "BANIR"
	var desb := Button.new()
	desb.text = "DESBANIR"
	hb.add_child(banir)
	hb.add_child(desb)
	v.add_child(hb)
	var conf := ConfirmationDialog.new()
	add_child(conf)
	var pendente := [null]
	conf.confirmed.connect(func():
		var d: Dictionary = pendente[0]
		gm.banir(str(d.nome), d.tipos, int(d.minutos), str(d.motivo), func(codigo: int, j):
			msg.text = "Banimento aplicado" if codigo == 200 else "Falhou (%d): %s" % [codigo, str(j.get("erro", "")) if j is Dictionary else ""]))
	banir.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista."
			return
		var tipos: Array = []
		if c1.button_pressed:
			tipos.append("personagem")
		if c2.button_pressed:
			tipos.append("instalacao")
		if c3.button_pressed:
			tipos.append("ip")
		if tipos.is_empty():
			msg.text = "Marque pelo menos um tipo de banimento."
			return
		var minutos: int = [5, 15, 30, 60, 0][dur.selected]
		pendente[0] = {"nome": str(jg.get("nome", "")), "tipos": tipos, "minutos": minutos, "motivo": motivo.text.strip_edges()}
		conf.dialog_text = "Banir %s\nTipo: %s\nDuração: %s\nMotivo: %s\nIdentificadores afetados: %s" % [str(jg.get("nome", "")), ", ".join(tipos), dur.get_item_text(dur.selected),
			motivo.text.strip_edges() if motivo.text.strip_edges() != "" else "(sem motivo)", ", ".join(tipos.map(func(t): return {"personagem": "nome do personagem", "instalacao": "instalação " + str(jg.get("inst", "")).substr(0, 8), "ip": "IP"}[t]))]
		conf.popup_centered())
	desb.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista (ou use /gm unban <nome>)."
			return
		gm.desbanir(str(jg.get("nome", "")), func(codigo: int, _j): msg.text = "Banimento removido" if codigo == 200 else "Falhou (%d)" % codigo))
	v.add_child(msg)
	v.add_child(_txt("Doação (entregue quando o jogador estiver online; o servidor guarda o pedido)", 13, OURO))
	var hd := HBoxContainer.new()
	var sg := SpinBox.new()
	sg.min_value = 1
	sg.max_value = 100000000
	sg.value = 10000
	hd.add_child(sg)
	var bo := Button.new()
	bo.text = "Doar ouro"
	bo.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty():
			msg.text = "Escolha um jogador na lista."
			return
		gm.api("/admin/doar", HTTPClient.METHOD_POST, {"inst": str(jg.get("inst", "")), "tipo": "ouro", "valor": int(sg.value), "admin": "GM"}, func(codigo: int, _j): msg.text = "Ouro enviado" if codigo == 200 else "Falhou (%d)" % codigo))
	hd.add_child(bo)
	var li := LineEdit.new()
	li.placeholder_text = "id do item"
	li.custom_minimum_size = Vector2(170, 0)
	hd.add_child(li)
	var bi := Button.new()
	bi.text = "Doar item"
	bi.pressed.connect(func():
		var jg: Dictionary = escolhido[0]
		if jg.is_empty() or li.text.strip_edges() == "":
			msg.text = "Escolha um jogador e digite o id do item."
			return
		gm.api("/admin/doar", HTTPClient.METHOD_POST, {"inst": str(jg.get("inst", "")), "tipo": "item", "item": li.text.strip_edges(), "admin": "GM"}, func(codigo: int, _j): msg.text = "Item enviado" if codigo == 200 else "Falhou (%d)" % codigo))
	hd.add_child(bi)
	v.add_child(hd)
	v.add_child(_txt("Histórico de moderação", 13, OURO))
	var hh := HBoxContainer.new()
	var ftipo := OptionButton.new()
	for t in ["todos", "ban", "unban", "doacao"]:
		ftipo.add_item(t)
	var fest := OptionButton.new()
	for t in ["todos", "permanente", "temporário", "removido", "pendente"]:
		fest.add_item(t)
	var bh := Button.new()
	bh.text = "Carregar"
	hh.add_child(ftipo)
	hh.add_child(fest)
	hh.add_child(bh)
	v.add_child(hh)
	var hist := _txt("", 11, Color(0.92, 0.9, 1.0))
	v.add_child(hist)
	bh.pressed.connect(func():
		gm.api("/admin/historico", HTTPClient.METHOD_GET, {}, func(codigo: int, j):
			if codigo != 200 or not j is Array:
				hist.text = "Falhou (%d)" % codigo
				return
			var linhas: Array = []
			for e in j:
				if ftipo.selected > 0 and str(e.get("acao", "")) != ftipo.get_item_text(ftipo.selected):
					continue
				if fest.selected > 0 and str(e.get("estado", "")) != fest.get_item_text(fest.selected):
					continue
				linhas.append("%s · %s · %s · %s · motivo: %s · por %s" % [Time.get_datetime_string_from_unix_time(int(float(e.get("t", 0)) / 1000.0)), str(e.get("acao", "")),
					str(e.get("nome", e.get("inst", ""))), str(e.get("estado", "")), str(e.get("motivo", "")), str(e.get("admin", ""))])
			hist.text = "\n".join(linhas) if not linhas.is_empty() else "(nada)"))
	atualizar.call()
	return sc


func _aba_poderes() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_txt("Imortalidade, vida e mana infinitas já estão sempre ligadas no modo GM. Cada poder abaixo liga e desliga; ao desativar o GM todos são desfeitos.", 12, Color(0.8, 0.75, 0.95)))
	_interruptor(v, "Invisibilidade (criaturas não te veem)", gm.invisivel, func(b): gm.definir_invisivel(b))
	_interruptor(v, "Voo", gm.voo, func(b): gm.definir_voo(b))
	_interruptor(v, "No Clip (atravessar paredes; as colisões do mapa não mudam)", gm.noclip, func(b): gm.definir_noclip(b))
	_interruptor(v, "Dano infinito (suas magias e ataques matam tudo)", gm.dano_infinito, func(b): gm.definir_dano_infinito(b))
	_interruptor(v, "Visão de GM (marca criaturas e NPCs num raio de 40 tiles)", gm.visao, func(b): gm.visao = b)
	_interruptor(v, "Paralisar criaturas", gm.paralisar_criaturas, func(b): gm.definir_paralisar(b, gm.paralisar_npcs))
	_interruptor(v, "Paralisar NPCs", gm.paralisar_npcs, func(b): gm.definir_paralisar(gm.paralisar_criaturas, b))
	var h := HBoxContainer.new()
	h.add_child(_txt("Velocidade: ", 13, Color(0.9, 0.88, 1.0)))
	var sl := HSlider.new()
	sl.min_value = 1.0
	sl.max_value = 10.0
	sl.step = 0.5
	sl.value = gm.vel_mult
	sl.custom_minimum_size = Vector2(220, 20)
	var rot := _txt("x%.1f" % gm.vel_mult, 13, OURO)
	sl.value_changed.connect(func(x):
		gm.definir_velocidade(x)
		rot.text = "x%.1f" % x)
	h.add_child(sl)
	h.add_child(rot)
	v.add_child(h)
	var ht := HBoxContainer.new()
	ht.add_child(_txt("Hora do mundo: ", 13, Color(0.9, 0.88, 1.0)))
	for par in [["Dia", "dia"], ["Noite", "noite"], ["Relógio normal", "normal"]]:
		var b := Button.new()
		b.text = par[0]
		var modo: String = par[1]
		b.pressed.connect(func(): gm.tempo(modo))
		ht.add_child(b)
	v.add_child(ht)
	return sc


func _aba_teleporte() -> Control:
	var sc := ScrollContainer.new()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(_txt("X: ", 13, Color(0.9, 0.88, 1.0)))
	var sx := SpinBox.new()
	sx.min_value = 0
	sx.max_value = 400
	sx.value = int(Iso.to_grid(gm.p.global_position).x)
	h.add_child(sx)
	h.add_child(_txt("  Y: ", 13, Color(0.9, 0.88, 1.0)))
	var sy := SpinBox.new()
	sy.min_value = 0
	sy.max_value = 400
	sy.value = int(Iso.to_grid(gm.p.global_position).y)
	h.add_child(sy)
	var go := Button.new()
	go.text = "Teleportar"
	go.pressed.connect(func(): gm.teleportar(Vector2(sx.value, sy.value)))
	h.add_child(go)
	var volta := Button.new()
	volta.text = "Voltar à posição anterior"
	volta.pressed.connect(func(): gm.voltar_posicao())
	h.add_child(volta)
	v.add_child(h)
	v.add_child(_txt("Lugares do mapa", 13, OURO))
	var gr := GridContainer.new()
	gr.columns = 3
	for l in GameMaster.LOCAIS:
		var b := Button.new()
		b.text = str(l[0])
		var tile: Vector2 = l[1]
		b.pressed.connect(func(): gm.teleportar(tile))
		gr.add_child(b)
	v.add_child(gr)
	v.add_child(_txt("NPCs e criaturas", 13, OURO))
	var ho := HBoxContainer.new()
	var on := OptionButton.new()
	var alvos: Array = []
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if is_instance_valid(n) and str(n.display_name) != "":
			alvos.append(n)
	alvos.sort_custom(func(a, b): return str(a.display_name) < str(b.display_name))
	for n in alvos:
		on.add_item(str(n.display_name))
	ho.add_child(on)
	var bn := Button.new()
	bn.text = "Ir até o NPC"
	bn.pressed.connect(func():
		if on.selected >= 0 and on.selected < alvos.size() and is_instance_valid(alvos[on.selected]):
			gm.teleportar(Iso.to_grid(alvos[on.selected].global_position) + Vector2(1, 1)))
	ho.add_child(bn)
	v.add_child(ho)
	var hc := HBoxContainer.new()
	var oc := OptionButton.new()
	var mons: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return is_instance_valid(m) and not m.dead and not m.info.get("dummy", false))
	mons.sort_custom(func(a, b): return Rules.gdist(gm.p.global_position, a.global_position) < Rules.gdist(gm.p.global_position, b.global_position))
	mons = mons.slice(0, 15)
	for m in mons:
		oc.add_item("%s Nv%d" % [str(m.display_name), int(m.level)])
	hc.add_child(oc)
	var bc := Button.new()
	bc.text = "Ir até a criatura"
	bc.pressed.connect(func():
		if oc.selected >= 0 and oc.selected < mons.size() and is_instance_valid(mons[oc.selected]):
			gm.teleportar(Iso.to_grid(mons[oc.selected].global_position) + Vector2(1, 1)))
	hc.add_child(bc)
	v.add_child(hc)
	v.add_child(_txt("Posições favoritas", 13, OURO))
	var hf := HBoxContainer.new()
	var nome := LineEdit.new()
	nome.placeholder_text = "Nome do ponto"
	nome.custom_minimum_size = Vector2(200, 0)
	hf.add_child(nome)
	var salvar := Button.new()
	salvar.text = "Salvar aqui"
	var lista_fav := VBoxContainer.new()
	var montar := func() -> void:
		for c in lista_fav.get_children():
			c.queue_free()
		for f in gm.favoritos():
			var b := Button.new()
			b.text = "%s (%d, %d)" % [str(f.get("nome", "?")), int(f.get("x", 0)), int(f.get("y", 0))]
			var t := Vector2(float(f.get("x", 0)), float(f.get("y", 0)))
			b.pressed.connect(func(): gm.teleportar(t))
			lista_fav.add_child(b)
	salvar.pressed.connect(func():
		gm.salvar_favorito(nome.text.strip_edges())
		nome.text = ""
		montar.call())
	hf.add_child(salvar)
	v.add_child(hf)
	v.add_child(lista_fav)
	montar.call()
	return sc


func _aba_sistema() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(_txt("Poderes ativos: vida e mana infinitas, imunidade a dano, morte e efeitos negativos, nível e nível mágico 1000. Nada disso é salvo no personagem.", 13, Color(0.9, 0.88, 1.0)))
	var b := Button.new()
	b.text = "Desativar Game Master e restaurar o personagem"
	b.pressed.connect(func():
		if gm != null and is_instance_valid(gm):
			gm.desativar())
	v.add_child(b)
	v.add_child(_txt("Limite conhecido: o jogo ainda não tem contas nem servidor com autoridade, então o acesso ao GM é apenas o comando secreto neste aparelho. Permissões e banimentos de verdade dependem do servidor.", 12, Color(0.85, 0.7, 0.55)))
	return v


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.6:
		_t = 0.0
		_atualizar()


func _atualizar() -> void:
	if _lista == null or gm == null or not is_instance_valid(gm):
		return
	for c in _lista.get_children():
		c.queue_free()
	var filtro := _busca.text.strip_edges().to_lower() if _busca != null else ""
	var linhas: Array = []
	var p: Player = gm.p
	linhas.append("[você] GM · Nv %d · vida 100%% · mana 100%% · posição (%d, %d)" % [GameMaster.NIVEL, int(Iso.to_grid(p.global_position).x), int(Iso.to_grid(p.global_position).y)])
	for r in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(r):
			continue
		var gp := Iso.to_grid(r.global_position)
		linhas.append("%s · Nv %d · vida %d%% · mana %d%% · posição (%d, %d) · id %s%s" % [str(r.display_name).get_slice(" · caído", 0), int(r.level),
			int(r.hp_pct), int(r.mp_pct), int(gp.x), int(gp.y), str(r.uid), " · caído" if int(r.caido) > 0 else ""])
	for l in linhas:
		if filtro != "" and not str(l).to_lower().contains(filtro):
			continue
		_lista.add_child(_txt(str(l), 12, Color(0.92, 0.9, 1.0)))
	if _lista.get_child_count() == 0:
		_lista.add_child(_txt("Nenhum jogador encontrado.", 12, Color(0.7, 0.65, 0.8)))

const Registro := preload("res://scripts/game/registro.gd")
