## Parte 3 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p2.gd"


## Teste (--teste-mimico): com o escudo mímico o corpo e as luvas usam a mão fechada; com um
## livro voltam ao normal.
func _teste_escudo(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var v: CharacterVisual = player.visual
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.equipment.equip(ItemDB.get_item("classe.1.druida.maos"))
	player.equipment.equip(ItemDB.get_item("classe.1.arcanista.secundaria"))
	await get_tree().create_timer(2.0).timeout
	var base := Actor.sprite_body(Actor.CORPO_BASE)
	var camada_luva := func() -> EquipmentItem: return v.layers[EquipSlot.Slot.HANDS]._lay
	var ok: bool = not v.com_escudo() and v.layers[-1].item == base and camada_luva.call() != null
	var luva_livro: EquipmentItem = camada_luva.call()
	player.equipment.equip(ItemDB.get_item("classe.1.druida.secundaria"))
	await get_tree().create_timer(2.0).timeout
	var corpo: EquipmentItem = v.layers[-1].item
	ok = ok and v.com_escudo() and corpo != base and corpo == Actor.sprite_body(EquipLayer.CORPO_ESCUDO) and camada_luva.call() != luva_livro
	# as mesmas animações, com os mesmos quadros
	for nome in base.sprite_frames.get_animation_names():
		if corpo.sprite_frames.has_animation(nome):      # as de coleta e montaria usam o corpo comum
			ok = ok and corpo.sprite_frames.get_frame_count(nome) == base.sprite_frames.get_frame_count(nome)
	print("ESCUDO partes: escudo=", v.com_escudo(), " corpo=", corpo == Actor.sprite_body(EquipLayer.CORPO_ESCUDO), " luva=", camada_luva.call() != luva_livro, " livro=", luva_livro != null)
	print("ESCUDO animacoes=", corpo.sprite_frames.get_animation_names().size(), " ", "OK" if ok else "FALHA")
	if "--teste-mimico" not in OS.get_cmdline_user_args():
		ui.toggle()
		return
	for u in ["classe.1.druida.secundaria#r.3.1", "classe.10.arcanista.secundaria"]:
		var it := ItemDB.get_item(u)
		print("ESCUDO ", u, " estilo=", it.placeholder_style, " escudo=", EquipLayer.eh_escudo(it))
	player.equipment.unequip(EquipSlot.Slot.OFF_HAND)
	await get_tree().create_timer(0.2).timeout
	print("ESCUDO volta: ", v.layers[-1].item == base, camada_luva.call() == luva_livro)
	ok = ok and v.layers[-1].item == base and camada_luva.call() == luva_livro
	print("ESCUDO OK" if ok else "ESCUDO FALHOU")


## Teste (--teste-controle): o controle troca o visual, anda, lança magias e navega nas telas;
## o teclado volta ao visual de PC. E o ataque automático faz combo antes de tudo.
func _teste_controle(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var hud: Hud = null
	for n in find_children("*", "", true, false):
		if n is Hud:
			hud = n
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	player.immortal_t = 999.0
	var botao := func(b: int, apertado: bool):
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = apertado
		Input.parse_input_event(e)
	var eixo := func(a: int, v: float):
		var e := InputEventJoypadMotion.new()
		e.axis = a
		e.axis_value = v
		Input.parse_input_event(e)
	var tecla := func():
		var e := InputEventKey.new()
		e.keycode = KEY_F12
		e.physical_keycode = KEY_F12
		e.pressed = true
		Input.parse_input_event(e)
	var pc: bool = not hud.mobile
	var de := player.global_position
	eixo.call(JOY_AXIS_LEFT_X, 1.0)
	await get_tree().create_timer(0.8).timeout
	var andou := player.global_position.distance_to(de)
	var ok: bool = pc and hud.mobile and hud.wheel.visible and not hud.spellbar_view.visible and andou > 20.0
	eixo.call(JOY_AXIS_LEFT_X, 0.0)
	await get_tree().create_timer(0.3).timeout
	ok = ok and player.joy == Vector2.ZERO
	print("CONTROLE visual=", hud.mobile, " andou=", int(andou), " ", "OK" if ok else "FALHA")
	if "--teste-controle" not in OS.get_cmdline_user_args():
		return
	# A lança a primeira magia
	player.mp = player.max_mp
	player.cds.clear()
	player.foe = null
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	var primeira := str(player.bar[0])
	# a câmera precisa alcançar o jogador antes de haver alvo na tela
	await get_tree().create_timer(2.5).timeout
	var bicho := Monster.new().configure("boneco", player.global_position + Vector2(70, 10))
	entities.add_child(bicho)
	await get_tree().create_timer(0.3).timeout
	player.foe = bicho
	botao.call(JOY_BUTTON_A, true)
	await get_tree().create_timer(0.15).timeout
	botao.call(JOY_BUTTON_A, false)
	var lancou := float(player.cds.get(primeira, 0.0)) > 0.0
	print("CONTROLE alvo na tela=", player.on_screen(bicho))
	player.foe = null
	bicho.queue_free()
	# bolsa: Back abre, o direcional põe o foco num item dela e B fecha
	await get_tree().create_timer(1.0).timeout
	botao.call(JOY_BUTTON_BACK, true)
	botao.call(JOY_BUTTON_BACK, false)
	await get_tree().create_timer(0.4).timeout
	var abriu: bool = ui.panel.visible
	botao.call(JOY_BUTTON_DPAD_DOWN, true)
	botao.call(JOY_BUTTON_DPAD_DOWN, false)
	await get_tree().create_timer(0.2).timeout
	var clicou: bool = Foco.atual() != null and ui.panel.is_ancestor_of(Foco.atual())
	botao.call(JOY_BUTTON_B, true)
	botao.call(JOY_BUTTON_B, false)
	await get_tree().create_timer(0.3).timeout
	clicou = clicou and not ui.panel.visible
	# menu: Start abre, B fecha
	botao.call(JOY_BUTTON_START, true)
	await get_tree().create_timer(0.3).timeout
	var menu: bool = hud.game_menu.visible
	botao.call(JOY_BUTTON_B, true)
	await get_tree().create_timer(0.3).timeout
	menu = menu and not hud.game_menu.visible
	var ainda := hud.mobile
	tecla.call()
	await get_tree().create_timer(0.3).timeout
	ok = ok and lancou and abriu and clicou and menu and ainda and not hud.mobile and hud.spellbar_view.visible
	print("CONTROLE magia=", lancou, " bolsa=", abriu, " foco=", clicou, " menu=", menu, " volta ao pc=", not hud.mobile)
	# ataque automático
	player.level = 400
	player.skills.magia = [120, 0.0]
	player._recalc()
	var el := player.elem_a()
	player.bar = [el + ":1", el + ":2", el + ":4", el + ":6", "luz:1", "luz:2", "luz:3", "luz:4"]
	player.cds.clear()
	player.combo_t = 0.0
	player.mp = player.max_mp
	var passos := []
	for i in 3:
		var x := player.escolher_ataque(3.0)
		passos.append(x)
		var s := player.magia_variada(x)
		player.cds[x] = float(s.cd)
		player.mp -= float(s.mana)
		if player.combo_vale(x):
			player.combo_t = 0.0
		player.preparar_combo(str(s.type))
	var t0: String = player.magia_variada(passos[0]).type
	var t1: String = player.magia_variada(passos[1]).type
	var combo_certo: bool = Combos.LISTA.has(t0) and (Combos.dados(t0).alvo as Array).has(t1)
	# pouca mana: nada de combo, só a mais forte que ela paga
	player.cds.clear()
	player.combo_t = 0.0
	player.mp = 35.0
	var pouca := player.escolher_ataque(3.0)
	var esperada := ""
	var forca := 0.0
	for casa in player.bar:
		var s := player.magia_variada(str(casa))
		if Spells.is_attack(s) and float(s.mana) <= 35.0 and player.spell_unlocked(str(casa)) and player.spell_power(s) > forca:
			forca = player.spell_power(s)
			esperada = str(casa)
	player.mp = 5.0
	var nada := player.escolher_ataque(3.0)
	ok = ok and combo_certo and pouca == esperada and nada == ""
	print("CONTROLE combo=", passos, " tipos=", t0, " > ", t1, " pouca mana=", pouca, " (esperada ", esperada, ") sem mana='", nada, "'")
	print("CONTROLE OK" if ok else "CONTROLE FALHOU")


## Teste (--teste-organizar): o botão põe poções, equipamentos (melhor para pior) e saque, a
## ordem fica salva e um item novo entra no fim dos equipamentos.
func _teste_organizar(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var c: String = player.classe
	var outro := "agua" if c != "agua" else "fogo"
	player.mochila = 2
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag = [S.id_de(2, c, "peito"), S.id_de(20, outro, "capa"), "capuz_aprendiz", S.id_de(9, c, "pernas"), S.id_de(5, c, "cajado")]
	player.loot = {"osso": 4, "gosma_verde": 2}
	player.hp_pot = 3
	player.mp_pot = 2
	ui.toggle()
	await get_tree().create_timer(0.5).timeout
	var botao: Button = null
	for n in ui.panel.find_children("*", "Button", true, false):
		if (n as Button).text == "Organizar":
			botao = n
	botao.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var certo := [S.id_de(9, c, "pernas"), S.id_de(5, c, "cajado"), S.id_de(2, c, "peito"), "capuz_aprendiz", S.id_de(20, outro, "capa")]
	var tipos: Array = ui._bag.map(func(e): return e[0])
	var ok: bool = player.bag == certo and tipos == ["pocao", "pocao", "item", "item", "item", "item", "item", "saque", "saque"]
	var precos: Array = ui._bag.filter(func(e): return e[0] == "saque").map(func(e): return Loot.preco(str(e[1])))
	ok = ok and precos[0] >= precos[1]
	print("ORGANIZAR ordem=", player.bag)
	if "--teste-organizar" not in OS.get_cmdline_user_args():
		return
	player.reload()
	ok = ok and player.bag == certo
	player.give_item(S.id_de(25, c, "peito"), true)
	await get_tree().create_timer(0.8).timeout
	ok = ok and str(ui._bag[7][1]) == S.id_de(25, c, "peito")
	ui._organizar()
	ok = ok and str(player.bag[0]) == S.id_de(25, c, "peito")
	print("ORGANIZAR OK" if ok else "ORGANIZAR FALHOU")


## Teste (--teste-ficha): a ficha mostra os valores do jogo e o que mudou ao equipar e subir.
func _teste_ficha(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var F = ui.Ficha
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.level = 100
	player.buff_t = 0.0
	player._recalc()
	await get_tree().create_timer(0.3).timeout
	ui.toggle()
	ui.ver_ficha()
	await get_tree().create_timer(0.8).timeout
	var vida0 := player.max_hp
	player.try_equip(ItemDB.get_item(player.Series.id_de(10, player.classe, "peito")))
	player.try_equip(ItemDB.get_item(player.Series.id_de(10, player.classe, "cajado")))
	await get_tree().create_timer(0.8).timeout
	var linhas: Array = F.dados(player)
	var valor := func(secao: String, nome: String) -> String:
		for r in linhas:
			if r.s == secao and r.n == nome:
				return str(r.v)
		return ""
	var secoes := {}
	for r in linhas:
		secoes[r.s] = true
	var dv: float = F.variacao("Vida e mana", "Vida máxima")
	var dm: float = F.variacao("Dano", "Bônus de magia")
	var ok: bool = ui.ficha.visible and secoes.size() >= 8 and valor.call("Vida e mana", "Vida máxima") == str(int(player.max_hp)) and absf(dv - (player.max_hp - vida0)) < 0.5 and dv > 0.0 and dm > 0.0
	# a conta de dano recebido bate com a do jogo
	var previsto: int = F.sofre(player, 500)
	# fora da cidade, onde se leva dano
	var casa := player.global_position
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.shield_hp = 0.0
	player.immortal_t = 0.0
	player.hp = player.max_hp
	player.take_damage(500, "teste")
	var perdeu := int(round(player.max_hp - player.hp))
	player.global_position = casa
	ok = ok and perdeu == previsto
	print("FICHA perdeu=", perdeu, " parcial=", ok)
	player.immortal_t = 999.0
	print("FICHA linhas=", linhas.size(), " secoes=", secoes.keys(), " vida +", dv, " magia +", dm, " dano previsto=", previsto)
	if "--teste-ficha" not in OS.get_cmdline_user_args():
		return
	player.level = 101
	player._recalc()
	await get_tree().create_timer(0.8).timeout
	ok = ok and F.variacao("Personagem", "Nível") == 1.0
	ui.ver_ficha()
	ui.toggle()
	var menu: GameMenu = null
	for n in find_children("*", "", true, false):
		if n is GameMenu:
			menu = n
	menu.toggle()
	menu._show(0)
	await get_tree().create_timer(0.8).timeout
	ok = ok and menu._char_box.find_children("*", "Label", true, false).size() > 60
	menu.toggle()
	print("FICHA OK" if ok else "FICHA FALHOU")


## Teste (--teste-chat): o chat recebe jogadores, falas de NPC, itens, saque e experiência; os
## botões de magia ficam menores e o chat não cobre nenhum deles.
func _teste_chat() -> void:
	await get_tree().create_timer(2.0).timeout
	var hud: Hud = null
	for n in find_children("*", "", true, false):
		if n is Hud:
			hud = n
	var Rg = hud.Registro
	player.mochila = 3
	hud._on_chat("Amigo", "oi [b]teste")
	player.add_loot("osso", 2)
	player.give_item("capuz_aprendiz", true)
	player.gain_xp(40, 5, "Goblin")
	var npc: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador":
			npc = n
	player.global_position = npc.global_position + Vector2(40, 30)
	await get_tree().create_timer(0.5).timeout
	hud._falar_npc()
	await get_tree().create_timer(0.5).timeout
	var tudo: String = hud.chat.texto.get_parsed_text()
	var ok: bool = tudo.contains("Amigo: oi [b]teste") and tudo.contains("Saque: +2") and tudo.contains("Item: ") and tudo.contains("Goblin: +40 xp, +5 ouro")
	var falou: bool = Rg.linhas.any(func(l): return str(l).contains("f2d9a0"))
	var livre := true
	for movel in [false, true]:
		hud._set_mobile(movel)
		await get_tree().create_timer(0.6).timeout
		var r: Rect2 = hud.chat.get_global_rect()
		if movel:
			for i in 8:
				if not Hud.slot_ready(player, i):
					continue
				var b: Array = hud.wheel._btn(i)
				var q: Vector2 = hud.wheel.get_global_rect().position + b[0]
				livre = livre and not r.grow(float(b[1])).has_point(q)
			livre = livre and not r.intersects(hud.joystick.get_global_rect()) and not r.intersects(hud.esq_btn.get_global_rect())
		else:
			livre = livre and not r.intersects(hud.spellbar_view.get_global_rect())
		print("CHAT movel=", movel, " quadro=", r, " livre=", livre)
	ok = ok and falou and livre and float(hud.wheel._btn(0)[1]) < 40.0
	print("CHAT falou=", falou, " linhas=", Rg.linhas.size())
	if "--teste-chat" not in OS.get_cmdline_user_args():
		if "chat-pc" in str(_test_args()):
			hud._set_mobile(false)
		return
	# arrastar as bordas muda o tamanho (computador e celular) e fica salvo; sem botões
	ok = ok and hud.chat.find_children("*", "Button", true, false).is_empty()
	var mouse := func(pos: Vector2, apertado: bool):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
	var mover := func(pos: Vector2):
		var e := InputEventMouseMotion.new()
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
	for movel in [false, true]:
		hud._set_mobile(movel)
		Settings.chat = Vector2(190, 66)
		await get_tree().create_timer(0.3).timeout
		var r: Rect2 = hud.chat.get_global_rect()
		var canto := Vector2(r.position.x if movel else r.end.x, r.position.y)
		var para := canto + Vector2(-90 if movel else 90, -70)
		player.target = null
		mouse.call(canto, true)
		mover.call(para)
		mouse.call(para, false)
		await get_tree().create_timer(0.3).timeout
		var n: Vector2 = hud.chat.size
		print("CHAT arrasto movel=", movel, " de ", r.size, " para ", n, " andou=", player.target != null)
		ok = ok and absf(n.x - 280.0) < 3.0 and absf(n.y - 136.0) < 3.0 and player.target == null
	Settings.chat = Vector2.ZERO
	Settings._loaded = false
	Settings.load_all()
	ok = ok and Settings.chat.distance_to(Vector2(280, 136)) < 4.0
	# Enter abre o campo; Enter de novo envia e fecha
	hud._set_mobile(false)
	await get_tree().create_timer(0.3).timeout
	var enter := func():
		for ap in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = ap
			Input.parse_input_event(e)
	enter.call()
	await get_tree().create_timer(0.3).timeout
	var abriu: bool = hud.chat_input.visible and hud.chat_input.has_focus()
	hud.chat_input.text = "mensagem de teste"
	enter.call()
	await get_tree().create_timer(0.5).timeout
	var fechou: bool = not hud.chat_input.visible
	var enviou: bool = hud.chat.texto.get_parsed_text().contains("mensagem de teste")
	print("CHAT enter abriu=", abriu, " fechou=", fechou, " enviou=", enviou)
	ok = ok and abriu and fechou and enviou
	Settings.chat = Vector2(190, 66)
	Settings.save()
	print("CHAT OK" if ok else "CHAT FALHOU")


## Teste (--teste-empurrao): monstro grande empurra a cada terceiro golpe; pequeno e atirador
## não; esquivando ninguém sai do lugar.
func _teste_empurrao() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var base := Iso.to_screen(_free_tile(CAMPO_TESTE))
	var medir := func(tipo: String, golpes: int, esquiva: bool) -> float:
		var m := Monster.new().configure(tipo, base + Vector2(-60, 0), false, 999)
		entities.add_child(m)
		m.set_physics_process(false)
		player.global_position = base
		player.immortal_t = 0.0
		player._esq_imune = 5.0 if esquiva else 0.0
		for i in golpes:
			player.hp = player.max_hp
			m._contar_empurrao(player)
		await get_tree().create_timer(0.6).timeout
		var d := player.global_position.distance_to(base)
		player.immortal_t = 999.0
		m.queue_free()
		return d
	var dois: float = await medir.call("troll_das_pedras", 2, false)
	var tres: float = await medir.call("troll_das_pedras", 3, false)
	var enorme: float = await medir.call("brontar_gigante", 3, false)
	var pequeno: float = await medir.call("rato", 6, false)
	var esquivando: float = await medir.call("troll_das_pedras", 3, true)
	var ok: bool = dois < 2.0 and tres > 12.0 and enorme > tres and enorme < 60.0 and pequeno < 2.0 and esquivando < 2.0
	print("EMPURRAO 2 golpes=", int(dois), " 3 golpes=", int(tres), " gigante=", int(enorme), " pequeno=", int(pequeno), " esquivando=", int(esquivando))
	print("EMPURRAO OK" if ok else "EMPURRAO FALHOU")
