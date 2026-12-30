## Parte 12 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p11.gd"


## Guarda da cidade: parado no portão ou patrulhando entre pontos.
func _guarda_cidade(nome: String, pontos: Array, dir: String) -> void:
	var gd := Npc.new().configure(nome,
		{"skin": Color(0.55, 0.42, 0.33), "under": Color(0.2, 0.18, 0.16), "hair": Color(0.1, 0.08, 0.06), "eyes": Color(0.2, 0.15, 0.1)},
		[], dir)
	gd.body_path = _corpo_npc("guarda")  # a armadura e a espada vêm no próprio desenho
	gd.guarda = true
	gd.run_speed = 150.0
	var ronda := []
	for p in pontos:
		ronda.append(Iso.to_screen(_free_tile(p)))
	if ronda.size() > 1:
		gd.waypoints = ronda
	gd.position = ronda[0]
	entities.add_child(gd)
	_dar_falas(gd)


## Morador da vila: parado (um ponto só) ou passeando entre os pontos.
func _morador(nome: String, modelo: String, pontos: Array, exato := false) -> void:
	var rota := []
	for p in pontos:
		rota.append(Iso.to_screen(p if exato else _free_tile(p)))
	var n := Npc.new().configure(nome, {}, [], "S", rota if rota.size() > 1 else [])
	n.body_path = _corpo_npc(modelo)
	n.walk_speed = 50.0
	n.position = rota[0]
	entities.add_child(n)
	_dar_falas(n)
	var loja: String = Lojas.loja_de(nome)
	if loja != "":
		n.set_meta("loja", loja)
		n.role = "mercador" if loja == "mercador" else "loja"
		n.add_to_group("npcs")
	if nome.begins_with("Dona Berta"):
		n.add_to_group("npcs")
	if loja != "":
		n.waypoints = []  # quem vende fica parado na sua loja
	elif CityData.casa_de(nome) != "" and rotina != null:
		rotina.registrar(n, CityData.casa_de(nome))


func _spawn_characters(classe: String) -> void:
	player = Player.new()
	player.classe = classe
	var corpo := Actor.class_body(classe)
	if FileAccess.file_exists(corpo):
		player.body_path = corpo
	if day_night:
		day_night.player = player
	# skin da classe: peças, olhos e núcleo na cor do elemento
	var ci := MageClass.info(classe)
	player.start_items = Array(Ajustes.secao("classes").get(classe, {}).get("itens", ci.itens)).duplicate()
	player.body_colors["eyes"] = ci.olhos
	player.body_colors["core_col"] = ci.nucleo
	player.name = "Jogador"
	player.position = Iso.to_screen(map.spawn)
	entities.add_child(player)
	# volta onde estava (se o mapa não mudou e o lugar ainda é chão livre)
	# (o mapa da v0.26.95 só ganhou a ilha da vila: as posições dele continuam valendo)
	if (player.saved_map == Player.map_hash or player.saved_map in [531719962, 642894450]) and player.saved_pos.x >= 0 and map.walkable_grid(player.saved_pos):
		player.global_position = Iso.to_screen(player.saved_pos)
	load("res://scripts/world/vila_mundo.gd").chegar(self)

	var pts := []
	for p: Vector2 in CityData.pontos(CityData.lista("viajante")):
		pts.append(g(p.x, p.y))
	# NPCs de conversa (como na versão 3D): mercador de poções e sacerdotisa
	var brann := Npc.new().configure("Brann, o Mercador",
		{"skin": Color(0.6, 0.45, 0.35), "under": Color(0.25, 0.2, 0.15), "hair": Color(0.3, 0.2, 0.1), "eyes": Color(0.2, 0.15, 0.1)},
		["avental_taverna", "calca_tecido", "botas_couro"], "S")
	brann.body_path = _corpo_npc("mercador")
	brann.start_items = []
	brann.role = "mercador"
	brann.position = Iso.to_screen(_spot("loja"))  # atrás do balcão da loja
	brann.add_to_group("npcs")
	entities.add_child(brann)
	var lira := Npc.new().configure("Lira, a Sacerdotisa",
		{"skin": Color(0.78, 0.62, 0.5), "under": Color(0.8, 0.76, 0.66), "hair": Color(0.85, 0.75, 0.45), "eyes": Color(0.3, 0.5, 0.8)},
		["capuz_sacerdotisa", "manto_sacerdotisa", "botas_couro"], "S")
	lira.body_path = _corpo_npc("sacerdotisa")
	lira.start_items = []
	lira.role = "sacerdotisa"
	lira.position = Iso.to_screen(_spot("templo"))  # diante do altar do templo
	lira.add_to_group("npcs")
	entities.add_child(lira)
	# Elyra, recepcionista da Guilda dos Aventureiros: fica no balcão, na porta da guilda
	# (sprites renderizados do modelo 3D em assets/npcs/elfa)
	var elfa := Npc.new().configure("Elyra, a Recepcionista", {}, [], "S")
	elfa.body_path = _corpo_npc("elfa")
	elfa.role = "elfa"
	elfa.walk_speed = 55.0
	elfa.position = Iso.to_screen(_spot("guilda"))  # atrás do balcão da guilda
	elfa.add_to_group("npcs")
	entities.add_child(elfa)
	# guardas da cidade (portão, templo, avenida, castelo) e a Guarda Real no salão do trono
	for gd: Dictionary in CityData.lista("guardas"):
		_guarda_cidade(str(gd.nome), CityData.pontos(gd.rota), str(gd.get("face", "S")))
	var salao: Building = predios.get("salao")
	var trono := salao.og + Vector2(8.0, 1.25) if salao else _spot("salao")
	_guarda_cidade("Galadriel, Capitã da Guarda", [trono + Vector2(-3.2, 1.2)], "S")
	_guarda_cidade("Ethan, General da Guarda", [trono + Vector2(3.2, 1.2)], "S")
	var rei := Npc.new().configure("Lorde Aldric, o Regente", {}, [], "SW")  # de frente para o salão, como o trono
	rei.body_path = _corpo_npc("rei")  # coroa e manto vêm no próprio desenho
	rei.sentado = true
	rei.position = Iso.to_screen(trono + Vector2(0.12, -0.2))  # no assento do trono
	entities.add_child(rei)
	_dar_falas(rei)
	rei.role = "rei"  # promoção a Mago Real (ui/npc_dialog.gd)

	# moradores que vieram da vila: Irmã Cecília ajuda Lira no templo; os demais circulam pelas ruas
	var cec := Npc.new().configure("Irmã Cecília",
		{"skin": Color(0.7, 0.55, 0.45), "under": Color(0.8, 0.76, 0.66), "hair": Color(0.3, 0.2, 0.12), "eyes": Color(0.3, 0.4, 0.6)},
		["capuz_sacerdotisa", "manto_sacerdotisa", "botas_couro"], "S")
	cec.body_path = _corpo_npc("sacerdotisa")
	cec.start_items = []
	cec.role = "sacerdotisa"
	cec.position = Iso.to_screen(_spot("templo") + Vector2(2.6, 0.4))
	cec.add_to_group("npcs")
	entities.add_child(cec)
	var pesc := Npc.new().configure("Marlon, o Pescador", {}, [], "S")
	pesc.body_path = _corpo_npc("barqueiro")
	pesc.pescando = true
	pesc.position = Iso.to_screen(CityData.v(CityData.tudo().get("pescador", [28.0, 147.3])))  # ponta do píer, parado
	entities.add_child(pesc)
	_dar_falas(pesc)
	pesc.add_to_group("npcs")
	pesc.role = "morador"
	load("res://scripts/world/vila_mundo.gd").gente(self)
	rotina = CityLife.new()
	rotina.mapa = self
	add_child(rotina)
	empregados = load("res://scripts/world/empregados_mundo.gd").new()
	empregados.ilha = self
	add_child(empregados)
	var walker := Npc.new().configure("Viajante",
		{"skin": Color(0.5, 0.38, 0.3), "under": Color(0.2, 0.17, 0.14), "hair": Color(0.15, 0.1, 0.07), "eyes": Color(0.2, 0.15, 0.1)},
		["gibao_verde", "calca_tecido", "botas_couro", "capa_viagem"], "S", pts)
	walker.body_path = _corpo_npc("viajante")
	walker.start_items = []
	walker.position = pts[0]
	entities.add_child(walker)
	_dar_falas(walker)
	# moradores (modelos 3D em assets/npcs): com rota na rua, ou dentro de um prédio ("casa")
	for m: Dictionary in CityData.lista("moradores"):
		if m.has("casa"):
			var desvio: Array = m.get("desvio", [0.0, 0.0])
			# "pos": lugar escolhido no editor de mapas dentro da casa; sem ele, o ponto do prédio + desvio
			var lugar: Vector2 = CityData.v(m.pos) if m.get("pos") is Array else _spot(str(m.casa)) + Vector2(float(desvio[0]), float(desvio[1]))
			var andar_por: Array = [lugar]
			var onde_mora: Building = predios.get(str(m.casa))
			if onde_mora != null and not onde_mora.ronda.is_empty() and not m.has("pos"):      # trabalha andando pela casa
				andar_por = onde_mora.ronda.map(func(q): return onde_mora.og + onde_mora.local(Vector2(float(q[0]), float(q[1]))))
			_morador(str(m.nome), str(m.modelo), andar_por, true)
		else:
			_morador(str(m.nome), str(m.modelo), CityData.pontos(m.rota))


func _fotos(dir: String, hud: Node) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	player.photo_mode = true
	var pf: Perf = get_children().filter(func(n): return n is Perf)[0]
	Settings.quality = 6
	pf.apply()
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	# filtros só para inspeção local: --foto-cenas=cidade,castelo  --foto-zoom=0.4  --foto-pos=x,y  --foto-hora=dia
	var so: PackedStringArray = []
	var zoomf := 0.0
	var cenas: Array = FOTO_CENAS.duplicate()
	var horas: Array = [["dia", 0.3], ["noite", 0.86]]
	for a in OS.get_cmdline_user_args():
		var sa := str(a)
		if sa.begins_with("--foto-cenas="):
			so = sa.split("=")[1].split(",")
			cenas = cenas.filter(func(c): return so.has(c[0]))
		elif sa.begins_with("--foto-zoom="):
			zoomf = float(sa.split("=")[1])
		elif sa.begins_with("--foto-pos="):
			cenas = []
			for par in sa.split("=")[1].split(";"):
				var xy := par.split(",")
				cenas.append(["pos_%s_%s" % [xy[0], xy[1]], Vector2(float(xy[0]), float(xy[1]))])
		elif sa == "--foto-hora=dia":
			horas = [["dia", 0.3]]
	for hora in horas:
		DayNight.force = float(hora[1])
		for c in cenas:
			player.global_position = Iso.to_screen(c[1])
			if zoomf > 0.0:
				player.camera.zoom = Vector2.ONE * zoomf
			player.joy = Vector2.ZERO
			for f in 45:
				player.immortal_t = 999.0
				await get_tree().process_frame
			var t_hd := Time.get_ticks_msec()
			while FolhaHD.ocupada() and Time.get_ticks_msec() - t_hd < 25000:      # monstros em alta chegam em segundo plano
				await get_tree().process_frame
			if "--foto-parado" in OS.get_cmdline_user_args():      # monstros da foto quietos, ao lado do personagem
				var postos := [Vector2(-75, -45), Vector2(75, 45), Vector2(75, -45), Vector2(-75, 45)]      # dois de frente, dois de costas
				for fm in entities.get_children():
					if is_instance_valid(fm) and str(fm.name).begins_with("FotoMonstro_") and not postos.is_empty():
						fm.global_position = player.global_position + postos.pop_front()
						for f in 20:
							await get_tree().process_frame      # vira para o personagem
						if is_instance_valid(fm):
							fm.set_physics_process(false)
			print("FOLHAS prontas em %d ms" % (Time.get_ticks_msec() - t_hd))
			for f in (420 if "--foto-parado" in OS.get_cmdline_user_args() else 45):      # parado: espera apagar a magia que o monstro soltou ao nascer
				await get_tree().process_frame
			var nome := "%s/%s_%s" % [dir, c[0], hora[0]]
			get_viewport().get_texture().get_image().save_png(nome + ".png")
			if hora[0] == "dia":
				hud.visible = false
				for f in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(nome + "_limpa.png")
				hud.visible = true
			print("FOTO ", nome)
	# diagnóstico: mesma cena da floresta desligando uma camada por vez
	DayNight.force = 0.3
	hud.visible = false
	player.global_position = Iso.to_screen(Vector2(12, 36))
	for f in 45:
		await get_tree().process_frame
	var base := "%s/_diag_floresta" % dir
	get_viewport().get_texture().get_image().save_png(base + "_0_normal.png")
	var post := get_children().filter(func(n): return n is PostFx)
	for n in post:
		n.visible = false
		n._rect.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_1_sem_pos.png")
	var luzes := find_children("*", "Light2D", true, false)
	for l in luzes:
		if is_instance_valid(l):
			l.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_2_sem_luzes.png")
	for sp in find_children("*", "Sprite2D", true, false):
		if sp.texture == Prop.shadow_tex():
			sp.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_3_sem_sombras.png")
	for pr in find_children("*", "Prop", true, false):
		if pr._fade < 0.99:
			pr.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_35_sem_transparentes.png")
	for pr in find_children("*", "Prop", true, false):
		pr.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_4_sem_pecas.png")
	for pr in find_children("*", "Prop", true, false):
		pr.visible = true
	for l in luzes:
		if is_instance_valid(l):
			l.visible = true
	for sp in find_children("*", "Sprite2D", true, false):
		if sp.texture == Prop.shadow_tex():
			sp.visible = true
	GlowProps.apply_quality()
	# como fica no nível mais leve (começo da qualidade automática)
	Settings.quality = 1
	pf.apply()
	DayNight.force = 0.3
	for c in [["floresta_ilha", Vector2(12, 36)], ["caverna", Vector2(116, 22)]]:
		player.global_position = Iso.to_screen(c[1])
		for f in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/_nivel1_%s.png" % [dir, c[0]])
	print("FOTOS ok")
	get_tree().quit()


## Teste automático do inventário, da loja (venda do saque) e do saque dos chefes.
func _teste_ui(ui: EquipmentPanel, dlg: NpcDialog, gm: GameMenu) -> void:
	for id in ["gosma_verde", "osso", "pele_lobo", "coroa_goblin"]:
		player.add_loot(id, 3)
	ui.toggle()
	ui._pick_loot(0)
	ui._cycle(EquipSlot.Slot.HEAD)
	# colar e anel: compra, sobe o nível e equipa pelo inventário
	var lv0 := player.level
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	print("TESTE colar sem item: ", ui.info_label.text)
	for idq in ["colar_protecao", "anel_energia"]:
		player.give_item(idq)
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	print("TESTE colar nivel baixo: ", ui.info_label.text)
	player.level = 15
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	ui._cycle(EquipSlot.Slot.RING_1)
	var eqa := player.equipment.get_item(EquipSlot.Slot.ACCESSORIES)
	var eqh := player.equipment.get_item(EquipSlot.Slot.RING_1)
	print("TESTE colar/anel equipados: ", eqa.display_name if eqa else "nada", " / ", eqh.display_name if eqh else "nada")
	player.level = lv0
	player.shield_hp = 10.0
	player.shield_max = 20.0
	player.shield_els = [player.elem_a()]
	player._break_shield()
	print("TESTE escudo quebrado: ", player.shield_hp)
	Settings.auto["treino"] = true
	Settings.auto["treino_id"] = "luz:1"
	player._action_time = 0.0
	player.cds.erase("luz:1")
	player.mp = player.max_mp
	player._auto_t = 0.0
	var mpa := player.mp
	player._auto_play(0.2)
	print("TESTE treino gastou=", mpa - player.mp)
	var bon := get_tree().get_nodes_in_group("monsters").filter(func(q): return q.mtype == "boneco")
	print("TESTE bonecos=", bon.size(), " em ", bon.map(func(q): return Iso.to_grid(q.global_position).round()))
	Settings.auto["treino"] = false
	for mq in get_tree().get_nodes_in_group("monsters"):
		if not mq.info.get("dummy", false):
			mq.apply_effect("fogo", 30.0, player, false)
			mq._tint(0.1)
			mq._sfx._process(0.1)
			print("TESTE queimando estado=", mq._sfx._estado())
			break
	player._roll_drop("Slime Rei")
	player._roll_drop("Goblin Elite")
	for n in get_tree().get_nodes_in_group("actors"):
		if n is Npc and n.role == "mercador":
			dlg.open(n, player)
			for t in ["itens", "vender"]:
				dlg._tab = t
				dlg._render("")
			dlg._sell_all()
			dlg.close()
			break
	for n in get_tree().get_nodes_in_group("npcs"):
		if n is Npc and n.role == "elfa":
			dlg.open(n, player)
			dlg._conversar_elfa()
			dlg._render(NpcDialog.SERVICO_ELFA)
			dlg.close()
			print("TESTE elfa ok anims=", n.visual.body_item.animations if n.visual.body_item else "sem corpo")
			break
	ui.toggle()
	gm.toggle()
	gm._show(1)
	# teste da barra: põe uma magia em cada uma das 8 casas tocando na tela de verdade
	# a aba Magias é a espiral (grimorio_espiral.gd, testada em --teste-espiral); a barra antiga só se existir
	var tr: SpellTree = gm._tree as SpellTree
	var res := []
	for j in (8 if tr != null else 0):
		tr._sel_id = "luz:1" if j % 2 == 0 else "%s:1" % player.elem_a()
		var want := tr._sel_id
		for f in 3:
			await get_tree().process_frame
		if tr._slots.size() < 8:
			res.append("sem casas")
			break
		var r: Rect2 = tr._slots[j]
		var ev := InputEventScreenTouch.new()
		ev.pressed = true
		ev.position = tr.get_global_transform_with_canvas() * r.get_center()
		var evl := InputEventScreenTouch.new()
		evl.pressed = true
		evl.position = r.get_center()
		tr._gui_input(evl)
		await get_tree().process_frame
		var okj: bool = j < player.bar.size() and player.bar[j] == want
		if not okj:
			var hits := []
			for c in get_tree().root.find_children("*", "Control", true, false):
				if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(ev.position):
					hits.append("%s(%s)" % [c.name, c.get_class()])
			res.append("%d:FALHOU bar=%s em=%s" % [j + 1, player.bar, hits])
		else:
			res.append("%d:ok" % (j + 1))
	print("TESTE barra ", res, " arvore=", tr.get_global_rect() if tr != null else Rect2(), " tela=", get_viewport().get_visible_rect().size)
	gm.toggle()
	var lv := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		var d := int(Iso.to_grid(m.home).distance_to(map.spawn) / 20.0) * 20
		lv[d] = maxi(int(lv.get(d, 0)), m.level)
	print("niveis por distancia: ", lv)
	print("TESTE UI ok: ouro=%d saque=%s" % [player.gold, player.loot])


func _teste_menu() -> void:
	await get_tree().create_timer(0.3).timeout
	var gm: GameMenu = null
	var pf: Perf = null
	for c in get_children():
		if c is GameMenu: gm = c
		if c is Perf: pf = c
	gm.toggle()
	for i in [0, 1, 3, 4, 5]:
		gm._show(i)
		await get_tree().process_frame
		await get_tree().process_frame
	print("TESTE menu ok forca_max=", Perf.force_full, " habilidades=", player.skills.keys())
	gm.toggle()
	for lv in range(1, 7):
		Settings.quality = lv
		pf.apply()
		await get_tree().process_frame
		print("TESTE resolucao nivel=", lv, " modo=", get_window().content_scale_mode, " desenho=", get_window().content_scale_size, " fator=", snappedf(get_window().content_scale_factor, 0.01), " tela_logica=", get_viewport().get_visible_rect().size)
	Settings.quality = 0
	pf.apply()
	var code := gm._export_code()
	var xp0 := player.xp
	player.xp = 999999
	gm.import_code(code)
	print("TESTE export/import ok=", player.xp == xp0, " tamanho_codigo=", code.length())
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "esqueleto" or c.mtype == "carnical":
			m = c
			break
	player.global_position = m.home + Vector2(150, 50)
	player.level = 12
	player._recalc()
	player.hp = player.max_hp * 0.3
	for k in ["alvo", "ataque", "cura", "pocao_mana", "infinitas"]:
		Settings.auto[k] = true
	var hp0 := player.hp
	await get_tree().create_timer(8.0).timeout
	print("TESTE automacao alvo=", player.foe != null, " xp_ganho=", player.xp - xp0, " curou=", player.hp > hp0, " vida=", int(player.hp), "/", int(player.max_hp))
	for k in ["alvo", "ataque", "cura", "pocao_mana", "infinitas"]:
		Settings.auto[k] = false
	player.set_zoom(2.5)
	print("TESTE zoom=", player.camera.zoom)


func _teste_magias() -> void:
	await get_tree().create_timer(0.3).timeout
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype != "boneco":
			m = c
			break
	for cl in MageClass.ORDER:
		player.classe = cl
		player._reset_skills()
		for k in player.skills:
			player.skills[k] = [40, 0.0]
		player.level = 20
		player._recalc()
		var ids: Array = []
		for e in Spellbook.elements_of(cl):
			for t in range(1, 7):
				ids.append("%s:%d" % [e, t])
		for t in range(1, 9):
			ids.append("luz:%d" % t)
		ids += ["fus:3", "fus:7", "fus:8"]
		var feitos := 0
		for id in ids:
			m.hp = m.max_hp
			m.dead = false
			player.global_position = m.global_position + Vector2(140, 40)
			player.foe = m
			player.mp = player.max_mp
			player.cds.clear()
			player._action_time = 0.0
			var mp0 := player.mp
			player.cast_spell(id)
			await get_tree().create_timer(0.7).timeout
			if player.mp < mp0:
				feitos += 1
		print("TESTE magias classe=", cl, " lancadas=", feitos, "/", ids.size(), " escudo=", int(player.shield_hp), " golem_vida=", int(m.hp), " barra=", player.bar)
	player.invis = false
	player.immortal_t = 0.0
