## Parte 2 de 3 de hud.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/ui/hud_p1.gd"


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	names = NameTags.new()
	names.set_anchors_preset(Control.PRESET_FULL_RECT)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(names)

	bars = StatusBars.new()
	bars.position = Vector2.ZERO
	bars.size = Vector2(280, 84)
	bars.portrait = load("res://assets/ui/retrato_mago.jpg")
	bars_sv = SubViewport.new()
	bars_sv.transparent_bg = true
	bars_sv.disable_3d = true
	bars_sv.gui_disable_input = true
	bars_sv.size = Vector2i(BARS_AREA * 2.0)
	bars_sv.size_2d_override = Vector2i(BARS_AREA)
	bars_sv.size_2d_override_stretch = true
	bars_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	bars_sv.add_child(bars)
	root.add_child(bars_sv)
	bars_view = TextureRect.new()
	bars_view.texture = bars_sv.get_texture()
	bars_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_view.stretch_mode = TextureRect.STRETCH_SCALE
	bars_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bars_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bars_view.position = Vector2(8, 8)
	bars_view.size = BARS_AREA
	bars_view.scale = Vector2(0.75, 0.75)  # pedido: foto do avatar e barras 25% menores
	root.add_child(bars_view)

	# minimapa no canto de cima à direita; Menu e Bolsa pequenos, empilhados à esquerda dele
	minimap_box = Control.new()
	minimap_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap_box.offset_left = -8 - MINIMAP
	minimap_box.offset_right = -8
	minimap_box.offset_top = 8
	minimap_box.offset_bottom = 8 + MINIMAP
	# clicar no minimapa leva até o ponto (computador); tocar nele abre o mapa grande (celular)
	minimap_box.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap_box.gui_input.connect(_clique_minimapa)
	root.add_child(minimap_box)
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.offset_right = -8 - MINIMAP - 6
	menu.offset_top = 8
	menu.add_theme_constant_override("separation", 4)
	root.add_child(menu)
	var mb := _menu_btn("Menu", func(): if game_menu: game_menu.toggle())
	mb.custom_minimum_size = Vector2(62, 30)
	mb.add_theme_font_size_override("font_size", UiKit.fs(12))
	menu.add_child(mb)
	var bb := _menu_btn("Bolsa", _toggle_panel)
	bb.custom_minimum_size = Vector2(62, 30)
	bb.add_theme_font_size_override("font_size", UiKit.fs(12))
	menu.add_child(bb)
	var gb := _menu_btn("Grupo", func(): if grupo_painel: grupo_painel.toggle())
	gb.custom_minimum_size = Vector2(62, 30)
	gb.add_theme_font_size_override("font_size", UiKit.fs(12))
	gb.tooltip_text = "Grupo: convidar jogadores e dividir a experiência (%s)" % Player.Teclas.da("grupo")
	menu.add_child(gb)
	var lb := _menu_btn("Leilão", func(): if leilao_painel: leilao_painel.toggle())
	lb.custom_minimum_size = Vector2(62, 30)
	lb.add_theme_font_size_override("font_size", UiKit.fs(12))
	lb.tooltip_text = "Leilão: comprar e vender itens e materiais (%s)" % Player.Teclas.da("leilao")
	menu.add_child(lb)
	persegue_btn = _menu_btn("Perseguir", func(): player.alternar_perseguir())
	persegue_btn.custom_minimum_size = Vector2(62, 30)
	persegue_btn.add_theme_font_size_override("font_size", UiKit.fs(12))
	persegue_btn.tooltip_text = "Perseguir o alvo: anda até o monstro sempre que você mira em um (%s)" % Player.Teclas.da("perseguir")
	menu.add_child(persegue_btn)
	ret_btn = _menu_btn("Voltar", func(): player.retornar())
	ret_btn.custom_minimum_size = Vector2(62, 30)
	ret_btn.add_theme_font_size_override("font_size", UiKit.fs(12))
	ret_btn.tooltip_text = "Voltar à sua casa ou ao templo (T vai direto ao templo)"
	menu.add_child(ret_btn)
	pausa_aviso = UiKit.label("Grande Sábio\ndesligado\n(%s)" % Player.Teclas.da("pausa"), 12, Color(1.0, 0.72, 0.5), true)
	pausa_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pausa_aviso.visible = false
	menu.add_child(pausa_aviso)

	joystick = Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 10
	joystick.offset_top = -190
	joystick.offset_right = 190
	joystick.offset_bottom = -10
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joystick)


	wheel = SpellWheel.new()
	wheel.player = player
	wheel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wheel.offset_left = -308
	wheel.offset_top = -308
	wheel.offset_right = -8
	wheel.offset_bottom = -8
	root.add_child(wheel)

	fome = FomeMedidor.new()
	fome.player = player
	fome.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fome.tooltip_text = "Fome: come sozinho aos 10% (a comida fica na mochila). Barriga cheia = vida e mana em dobro."
	root.add_child(fome)
	sede = FomeMedidor.new()
	sede.tipo = "sede"
	sede.player = player
	sede.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sede.tooltip_text = "Sede: bebe do cantil sozinho aos 10%. O número é quantos goles restam; encha num poço, numa fonte ou na beira da água."
	root.add_child(sede)
	pot_vida = FomeMedidor.new()
	pot_vida.tipo = "vida"
	pot_vida.tooltip_text = "Poção de vida (%s)" % Player.Teclas.da("vida")
	pot_mana = FomeMedidor.new()
	pot_mana.tipo = "mana"
	pot_mana.tooltip_text = "Poção de mana (%s)" % Player.Teclas.da("mana")
	for pot in [pot_vida, pot_mana]:
		pot.player = player
		pot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		root.add_child(pot)
	_ajustar_fome()

	run_btn = RoundButton.new()
	run_btn.text = "Correr"
	run_btn.color = UiKit.FIO
	run_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	# em cima do joystick
	run_btn.offset_left = 69
	run_btn.offset_top = -262
	run_btn.offset_right = 131
	run_btn.offset_bottom = -200
	root.add_child(run_btn)

	# esquiva: ao lado do joystick (só no celular; no PC é a tecla C)
	esq_btn = RoundButton.new()
	esq_btn.text = "Esquiva"
	esq_btn.color = Color(0.2, 0.34, 0.46)
	esq_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	esq_btn.offset_left = 190
	esq_btn.offset_top = -150
	esq_btn.offset_right = 260
	esq_btn.offset_bottom = -80
	root.add_child(esq_btn)

	rev_btn = _botao_centro("Reanimar", Color(0.2, 0.5, 0.24), -SpellBar.ALTURA - 58.0, 84.0)
	root.add_child(rev_btn)
	desistir_btn = _botao_centro("Desistir", Color(0.45, 0.14, 0.1), -SpellBar.ALTURA - 58.0, 76.0)
	root.add_child(desistir_btn)
	# à esquerda do Reanimar, para o toque não cair no mesmo lugar
	troca_btn = _botao_centro("Trocar", Color(0.22, 0.32, 0.48), -140.0, 50.0)
	troca_btn.fonte = 11
	troca_btn.offset_left -= 150.0
	troca_btn.offset_right -= 150.0
	root.add_child(troca_btn)
	troca_painel = preload("res://scripts/ui/trade_panel.gd").new()
	troca_painel.player = player
	troca_painel.botao = troca_btn
	troca_painel.name = "Troca"
	add_child(troca_painel)
	leilao_painel = preload("res://scripts/ui/leilao_painel.gd").new()
	leilao_painel.player = player
	leilao_painel.name = "Leilao"
	add_child(leilao_painel)
	cidade_painel = preload("res://scripts/ui/cidade_painel.gd").new()
	cidade_painel.player = player
	cidade_painel.name = "Cidade"
	add_child(cidade_painel)
	grupo_painel = preload("res://scripts/ui/grupo_panel.gd").new()
	grupo_painel.player = player
	grupo_painel.name = "Grupo"
	add_child(grupo_painel)

	caido_lbl = _label(22, UiKit.AVISO)
	caido_lbl.set_anchors_preset(Control.PRESET_CENTER)
	caido_lbl.offset_left = -300
	caido_lbl.offset_right = 300
	caido_lbl.offset_top = -150
	caido_lbl.offset_bottom = -90
	caido_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caido_lbl.visible = false
	root.add_child(caido_lbl)

	regiao_lbl = _label(34, UiKit.TITULO)
	regiao_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	regiao_lbl.offset_left = -360
	regiao_lbl.offset_right = 360
	regiao_lbl.offset_top = 70
	regiao_lbl.offset_bottom = 120
	regiao_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	regiao_lbl.modulate.a = 0.0
	root.add_child(regiao_lbl)
	var chefe_barra := preload("res://scripts/ui/barra_chefe.gd").new()
	chefe_barra.player = player
	chefe_barra.regiao = regiao_lbl
	root.add_child(chefe_barra)
	barra_chefe = chefe_barra

	# dia, hora, estação e clima ficam embaixo do minimapa, na largura dele (duas linhas, letra pequena)
	clock_lbl = _label(10, UiKit.TEXTO)
	clock_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock_lbl.offset_left = -8 - MINIMAP
	clock_lbl.offset_right = -8
	clock_lbl.offset_top = 8 + MINIMAP + 2
	clock_lbl.offset_bottom = 8 + MINIMAP + 30
	clock_lbl.clip_text = true
	clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(clock_lbl)
	if player.Vila.ativa(player):
		var guia = load("res://scripts/ui/vila_guia.gd").new()
		guia.player = player
		add_child(guia)
	quests = QuestsHud.new()
	quests.player = player
	quests.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quests.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quests.offset_left = -214
	quests.offset_right = -8
	quests.offset_top = 8 + MINIMAP + 33  # logo abaixo do relógio, sem encostar
	root.add_child(quests)

	skill_panel = SkillPanel.new()
	skill_panel.player = player
	skill_panel.position = Vector2(8, 96)
	skill_panel.size = Vector2(200, 84)
	skill_panel.visible = false  # os níveis ficam só no menu
	root.add_child(skill_panel)

	# barra de magias e poções (números, Alt + números, Ctrl + números, F1 a F10, Q e E; também com o mouse)
	spellbar = SpellBar.new()
	spellbar.player = player
	var sb_tam := Vector2(SpellBar.METADE * 2.0, SpellBar.ALTURA)
	spellbar.position = Vector2.ZERO
	spellbar.size = sb_tam
	spellbar_sv = SubViewport.new()
	spellbar_sv.transparent_bg = true
	spellbar_sv.disable_3d = true
	spellbar_sv.gui_disable_input = true
	spellbar_sv.size = Vector2i(sb_tam * 2.0)
	spellbar_sv.size_2d_override = Vector2i(sb_tam)
	spellbar_sv.size_2d_override_stretch = true
	spellbar_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	spellbar_sv.add_child(spellbar)
	root.add_child(spellbar_sv)
	spellbar_view = TextureRect.new()
	spellbar_view.texture = spellbar_sv.get_texture()
	spellbar_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spellbar_view.stretch_mode = TextureRect.STRETCH_SCALE
	spellbar_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spellbar_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spellbar_view.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	spellbar_view.offset_left = -SpellBar.METADE
	spellbar_view.offset_right = SpellBar.METADE
	spellbar_view.offset_top = -(SpellBar.ALTURA + 10.0)
	spellbar_view.offset_bottom = -10
	spellbar.holder = spellbar_view
	root.add_child(spellbar_view)
	grupos_recarga = preload("res://scripts/ui/grupos_recarga.gd").new()      # ataque, cura e apoio, em cima da barra
	grupos_recarga.player = player
	grupos_recarga.barra = spellbar
	grupos_recarga.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	grupos_recarga.offset_left = -SpellBar.METADE
	grupos_recarga.offset_right = -SpellBar.METADE + grupos_recarga.custom_minimum_size.x
	grupos_recarga.offset_top = -(SpellBar.ALTURA + 10.0 + 25.0)
	grupos_recarga.offset_bottom = -(SpellBar.ALTURA + 14.0)
	root.add_child(grupos_recarga)

	Registro.limpar()
	# diz qual versão está rodando (o app atualiza sozinho e reinicia: assim dá para conferir)
	var versoes = JSON.parse_string(FileAccess.get_file_as_string("res://app/changelog.json" if FileAccess.file_exists("res://app/changelog.json") else "res://web/changelog.json"))
	if versoes is Array and not versoes.is_empty():
		Registro.add("aviso", "Versão %s: %s" % [versoes[0].get("versao", "?"), versoes[0].get("titulo", "")])
	chat = preload("res://scripts/ui/chat_box.gd").new()
	# sem botões: Enter escreve; no celular basta tocar no quadro
	chat.tocado.connect(func():
		if mobile:
			_open_chat())
	root.add_child(chat)
	medidor = preload("res://scripts/ui/medidor_painel.gd").new()
	medidor.alternar.connect(func(aberto: bool):
		Settings.medidor_aberto = aberto
		Settings.save())
	medidor.abrir(Settings.medidor_aberto)
	root.add_child(medidor)

	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Escreva e aperte Enter"
	chat_input.max_length = 120
	chat_input.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	chat_input.offset_left = -220
	chat_input.offset_right = 220
	chat_input.offset_top = -(SpellBar.ALTURA + 52.0)      # logo acima da barra de magias
	chat_input.offset_bottom = -(SpellBar.ALTURA + 14.0)
	chat_input.visible = false
	chat_input.text_submitted.connect(_on_submit)
	root.add_child(chat_input)

	_set_mobile(Settings.is_mobile())
	# o cursor do controle fica acima de todas as telas
	var topo := CanvasLayer.new()
	topo.layer = 50
	add_child(topo)
	controle = preload("res://scripts/ui/controle.gd").new()
	controle.hud = self
	topo.add_child(controle)



func _on_chat(who: String, text: String, tipo := "") -> void:
	if tipo == "srv":
		Registro.add("servidor", "%s: %s" % [who, text])
		return
	# a fala aparece também em cima da cabeça de quem falou, por 15 segundos
	for a in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
		var nm := str(a.display_name).get_slice(" · ", 0)
		if nm == who:
			a.fala = text
			a.fala_ate = Time.get_ticks_msec() + 15000
	if tipo == "gm":
		Registro.add("gm", "‹GM› %s: %s" % [who, text])
	else:
		Registro.add("jogador", "%s: %s" % [who, text])


func bind(p: Player, n: NetSync, eq_panel: EquipmentPanel = null) -> void:
	Medidor.zerar()
	layer = 2  # acima do pós-processamento
	player = p
	net = n
	panel = eq_panel
	_build()
	net.chat_received.connect(_on_chat)


func _posicionar_chat() -> void:
	var vs := get_viewport().get_visible_rect().size
	chat.borda_esquerda = mobile
	var tam := Vector2(minf(Settings.chat.x * (2.0 if mobile else 1.0), vs.x * 0.65), minf(Settings.chat.y, vs.y * 0.65))  # celular: chat com o dobro da largura
	if not mobile:
		# no computador o chat se estica até quase encostar na primeira casa de magia
		tam.x = maxf(Settings.chat.x, vs.x * 0.5 - SpellBar.METADE - 22.0)
	# no computador fica no canto; no celular encosta no leque de magias
	var esq := 8.0
	var baixo := -6.0
	if mobile:
		# no celular o chat fica no meio da tela (na direita ficava feio, em cima do leque de magias)
		esq = (vs.x - tam.x) * 0.5
	elif tam.x > vs.x * 0.5 - SpellBar.METADE - 8.0:
		tam.x = vs.x * 0.5 - SpellBar.METADE - 22.0  # nunca por cima da barra
	chat.anchor_left = 0.0
	chat.anchor_right = 0.0
	chat.anchor_top = 1.0
	chat.anchor_bottom = 1.0
	chat.offset_left = esq
	chat.offset_right = esq + tam.x
	chat.offset_bottom = baixo
	chat.offset_top = baixo - tam.y
	if medidor != null and medidor.has_method("altura"):
		var alt: float = medidor.altura()
		var largura := maxf(tam.x, 170.0) * 0.7
		if medidor.has_method("largura_minima"):
			largura = maxf(largura, float(medidor.largura_minima()))
		largura = minf(largura, vs.x - 12.0)
		var esquerda := clampf(esq + (tam.x - largura) * 0.5, 6.0, maxf(6.0, vs.x - largura - 6.0))
		medidor.anchor_left = 0.0
		medidor.anchor_right = 0.0
		medidor.anchor_top = 1.0
		medidor.anchor_bottom = 1.0
		medidor.offset_left = esquerda
		medidor.offset_right = esquerda + largura
		var base := chat.offset_top - 14.0
		var topo := base - alt
		if topo < -vs.y + 8.0:
			topo = -vs.y + 8.0
			base = topo + alt
		medidor.offset_top = topo
		medidor.offset_bottom = base


## De vez em quando alguém por perto solta uma frase: balão sobre a cabeça e linha no chat.
func _falar_npc() -> void:
	var perto := []
	for n in get_tree().get_nodes_in_group("npcs"):
		if not n.visible or n.conversa_ate > Time.get_ticks_msec() or Rules.gdist(player.global_position, n.global_position) > 12.0:
			continue
		var f: Array = n.falas if not n.falas.is_empty() else FALAS_SOLTAS.get(n.role, [])
		if not f.is_empty():
			perto.append([n, f])
	if perto.is_empty():
		return
	var quem: Array = perto[randi() % perto.size()]
	var n: Npc = quem[0]
	var lista: Array = quem[1]
	var i := (int(_npc_fala_i.get(n.display_name, randi() % lista.size())) + 1) % lista.size()
	_npc_fala_i[n.display_name] = i
	n.fala = str(lista[i])
	n.fala_ate = Time.get_ticks_msec() + 6000
	Registro.add("npc", "%s: %s" % [n.display_name, lista[i]])


## Esquiva, reanimação, aviso de caído e nome da região.
func _tick_extras(delta: float) -> void:
	if run_btn.active != player.run_toggle:
		run_btn.active = player.run_toggle
		run_btn.queue_redraw()
	var rt := "Voltar" if player.ret_t <= 0.0 else "%d s..." % int(ceil(player.ret_t))
	if ret_btn.text != rt:
		ret_btn.text = rt
	var caiu := player.caido_t > 0.0
	desistir_btn.visible = caiu
	caido_lbl.visible = caiu
	if caiu:
		caido_lbl.text = "Você caiu · %d s para ser reanimado%s" % [int(ceil(player.caido_t)), "" if mobile else "  (R desiste)"]
	var pode := player.rev_alvo != null and not player.dead
	rev_btn.visible = pode
	if pode:
		var falta := Player.REVIVER_TEMPO - player.rev_prog
		var txt := "Reanimar" if player.rev_prog <= 0.0 else "Reanimar\n%.1f s" % falta
		if not mobile and player.rev_prog <= 0.0:
			txt = "Reanimar\nsegure F"
		if rev_btn.text != txt:
			rev_btn.text = txt
			rev_btn.queue_redraw()
	else:
		_rev_idx = -99
		player.rev_segura = false
	var livre := player.esq_cd <= 0.0 and not player.dead
	if esq_btn.enabled != livre:
		esq_btn.enabled = livre
		esq_btn.queue_redraw()
	if not regiao_fn.is_valid():
		return
	_regiao_t -= delta
	if _regiao_t > 0.0:
		return
	_regiao_t = 0.6
	var r: String = regiao_fn.call(player.global_position)
	# só anuncia depois de duas leituras iguais (não pisca na divisa)
	if r != "" and r == _regiao_vista and r != _regiao:
		_regiao = r
		regiao_lbl.text = r
		var tw := create_tween()
		tw.tween_property(regiao_lbl, "modulate:a", 1.0, 0.5)
		tw.tween_interval(2.2)
		tw.tween_property(regiao_lbl, "modulate:a", 0.0, 1.0)
	_regiao_vista = r


func _soltar_reanimar() -> void:
	_rev_idx = -99
	player.rev_segura = false


func _over_controls(pos: Vector2) -> bool:
	if chat != null and chat.hit(pos):
		return true
	if (rev_btn.visible and rev_btn.hit(pos)) or (desistir_btn.visible and desistir_btn.hit(pos)):
		return true
	if troca_btn and troca_btn.visible and troca_btn.hit(pos):
		return true
	if mobile and esq_btn.hit(pos):
		return true
	if not mobile:
		return spellbar.slot_at(pos) >= 0
	return joystick.hit(pos) or run_btn.hit(pos) or wheel.slot_at(pos) >= 0


func _move_joy(pos: Vector2) -> void:
	player.joy = joystick.set_point(pos)
	player.target = null
