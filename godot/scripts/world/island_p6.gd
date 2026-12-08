## Parte 6 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p5.gd"


## Medição de desempenho (--teste-fps, também no navegador com ?teste=fps): tempo de cada quadro
## em pontos do mapa e, na cidade, desligando uma parte de cada vez para achar o que pesa.
func _teste_fps() -> void:
	await get_tree().create_timer(6.0).timeout
	player.immortal_t = 900.0
	Settings.quality = 3
	Settings.level_now = 5
	var rua := Vector2(27.5, 79)
	for p in [["vila", VILA_CENTRO], ["rua", rua], ["praca_mercado", Vector2(27.5, 96)], ["castelo", Vector2(28, 127)], ["campo", Vector2(120, 215)], ["ilha_ecos", Ilhas.ponto("chegada") + Vector2(20, 0)]]:
		player.global_position = Iso.to_screen(p[1])
		player.camera.reset_smoothing()
		await get_tree().create_timer(3.0).timeout
		await _medir(str(p[0]))
	player.global_position = Iso.to_screen(rua)
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var perf: Node = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Perf:
			perf = n
	# sem luzes
	if perf:
		perf.process_mode = Node.PROCESS_MODE_DISABLED
	var luzes := get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(l): return l.enabled)
	for l in luzes:
		l.enabled = false
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_luzes")
	for l in luzes:
		l.enabled = true
	var npcs := get_tree().get_nodes_in_group("npcs")
	for n in npcs:
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.visible = false
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_moradores")
	for n in npcs:
		n.process_mode = Node.PROCESS_MODE_INHERIT
		n.visible = true
	var mons := get_tree().get_nodes_in_group("monsters")
	for m in mons:
		m.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_monstros")
	for m in mons:
		m.process_mode = Node.PROCESS_MODE_INHERIT
	var hud_n := get_tree().root.find_children("*", "", true, false).filter(func(n): return n is Hud)
	for h in hud_n:
		h.visible = false
		h.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_tela")
	for h in hud_n:
		h.visible = true
		h.process_mode = Node.PROCESS_MODE_INHERIT
	for b in predios.values():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_predios_proc")
	var t0 := Time.get_ticks_usec()
	player.save()
	print("FPS salvar=", (Time.get_ticks_usec() - t0) / 1000.0, "ms")
	print("FPS fim")


## Teste (--teste-premios): 4ª missão oferece 3 itens, a oferta fica salva e vale uma vez.
func _teste_premios(dlg: NpcDialog) -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	var nivel_antes := player.level
	var xp_antes := player.xp
	player.xp = Rules.xp_to_reach(25)  # o nível é recalculado pela experiência: os dois juntos
	player.level = 25
	var bolsa: Array = player.bag.duplicate()
	var feitas := player.quests_done
	var tarefa: Dictionary = player.task
	var premios_antes: Array = player.premios
	var elyra: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa":
			elyra = n
	var ok := elyra != null
	player.premios = []
	player.quests_done = 3
	player.task = {"kind": "matar", "type": "rato", "item": "", "need": 1, "count": 1, "xp": 5, "ouro": 1, "titulo": "teste"}
	dlg.open(elyra, player)
	dlg._task()
	await get_tree().create_timer(0.5).timeout
	var slots := {}
	for x in player.premios:
		var it := ItemDB.get_item(x)
		ok = ok and it != null and it.level_req <= 28 and ItemSlot.icon_tex(String(it.get_meta("icone", it.id))) != null
		if it:
			slots[it.slot] = true
			print("PREMIOS ", it.display_name, " nv", it.level_req, " ", it.stats)
	ok = ok and player.premios.size() == 3 and slots.size() == 3
	var salvos: Array = player.premios.duplicate()
	player.save()
	player.premios = []
	player.reload()
	print("PREMIOS oferta salva=", player.premios == salvos)
	ok = ok and player.premios == salvos
	dlg._task()
	ok = ok and player.task.is_empty()
	var escolhido := str(salvos[1])
	var a := player.escolher_premio(escolhido)
	var b := player.escolher_premio(str(salvos[0]))
	print("PREMIOS escolheu=", a, " segunda=", b, " na bolsa=", player.bag.has(escolhido))
	ok = ok and a and not b and player.bag.has(escolhido)
	for r in [1, 2, 3]:
		var it2 := ItemDB.get_item("manto_arquimago#r.%d.7" % r)
		print("PREMIOS ", it2.display_name, " ", it2.stats, " | ", it2.detalhes)
	dlg.close()
	player.bag = bolsa
	player.quests_done = feitas
	player.task = tarefa
	player.premios = premios_antes
	player.xp = xp_antes
	player.level = nivel_antes
	player.save()
	print("PREMIOS OK" if ok else "PREMIOS FALHOU")


## Teste (--teste-conjuntos): peças, bônus de 2 e o efeito de cada conjunto completo.
func _teste_conjuntos(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.level = 60
	player.skills.magia = [70, 0.0]
	var bolsa_antes: Array = player.bag.duplicate()
	var eq_antes: Dictionary = player.equipment.to_ids()
	var var_antes: Dictionary = player.variantes
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.camera.reset_smoothing()
	var alvos := []
	for k in 3:
		var a := Monster.new().configure("rato", player.global_position + Vector2(110 + 20 * k, -50 + 55 * k), false, 5)
		entities.add_child(a)
		a.max_hp = 1.0e9
		a.hp = 1.0e9
		a.set_physics_process(false)
		alvos.append(a)
	await get_tree().create_timer(1.0).timeout
	var ok := true
	var vestir := func(chave: String, n: int):
		for s in EquipSlot.all():
			player.equipment.unequip(s)
		for i in n:
			var id := ItemSets.peca_id(chave, i)
			if not player.bag.has(id):
				player.bag.append(id)
			player.try_equip(ItemDB.get_item(id))
	for k in ItemSets.LISTA:
		for i in 4:
			var it := ItemDB.get_item(ItemSets.peca_id(k, i))
			if it == null or ItemSlot.icon_tex(String(it.id)) == null:
				print("CONJUNTOS peca ruim ", k, " ", i)
				ok = false
		vestir.call(k, 2)
		var dois := player.gear()
		var base := player.equipment.total_stats()
		vestir.call(k, 4)
		var slots := player.equipment.all().size()
		print("CONJUNTOS ", k, " vestidas=", slots, " completo=", player.conjunto(k), " bonus2=", dois != base)
		ok = ok and slots == 4 and player.conjunto(k) and dois != base
	var ea: String = player.elem_a()
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.combo_t = 0.0
		player.foe = alvos[0]
		player.cast_spell("%s:%d" % [ea, t])
	var feridos := func(antes: Array) -> int:
		var n := 0
		for i in 3:
			if alvos[i].hp < float(antes[i]):
				n += 1
		return n
	var vidas := func() -> Array:
		return alvos.map(func(a): return a.hp)
	vestir.call("arcanista", 4)
	var v0: Array = vidas.call()
	lancar.call(1)
	await get_tree().create_timer(2.5).timeout
	print("CONJUNTOS arcanista feridos=", feridos.call(v0))
	ok = ok and feridos.call(v0) == 3
	vestir.call("guardiao", 4)
	v0 = vidas.call()
	lancar.call(3)
	await get_tree().create_timer(1.0).timeout
	print("CONJUNTOS guardiao feridos=", feridos.call(v0))
	ok = ok and feridos.call(v0) >= 1
	vestir.call("andarilho", 4)
	v0 = vidas.call()
	player.esq_cd = 0.0
	player.esquivar()
	print("CONJUNTOS andarilho recarga=", player.esq_cd, " feridos=", feridos.call(v0))
	ok = ok and player.esq_cd < 0.7 and feridos.call(v0) >= 1
	await get_tree().create_timer(1.0).timeout
	vestir.call("cataclismo", 4)
	player.global_position = Iso.to_screen(VILA_CENTRO)
	lancar.call(6)
	await get_tree().create_timer(0.8).timeout
	var v1: Array = vidas.call()
	await get_tree().create_timer(2.2).timeout
	print("CONJUNTOS cataclismo eco feridos=", feridos.call(v1))
	ok = ok and feridos.call(v1) >= 1
	var sorteada := ItemSets.sortear(player)
	print("CONJUNTOS sorteio=", sorteada)
	hud.panel.toggle()
	await get_tree().create_timer(0.5).timeout
	hud.panel.toggle()
	player.variantes = var_antes
	player.bag = bolsa_antes
	for s in EquipSlot.all():
		player.equipment.unequip(s)
	player.equipment.load_ids(eq_antes)
	player.save()
	print("CONJUNTOS OK" if ok else "CONJUNTOS FALHOU")


## Teste (--teste-variantes): cada variante muda números e comportamento; fica salva.
func _teste_variantes() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [70, 0.0]
	var antes: Dictionary = player.variantes.duplicate()
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.camera.reset_smoothing()
	var ea: String = player.elem_a()
	var alvos := []
	for k in 2:
		var a := Monster.new().configure("rato", player.global_position + Vector2(130, -30 + 80 * k), false, 5)
		entities.add_child(a)
		a.max_hp = 1.0e9
		a.hp = 1.0e9
		a.set_physics_process(false)
		alvos.append(a)
	await get_tree().create_timer(1.0).timeout
	var poderes := []
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.combo_t = 0.0
		player.buff_t = 0.0  # bônus temporários do perfil mudariam a conta
		player.foe = alvos[0]
		player.cast_spell("%s:%d" % [ea, t])
		poderes.append(player.ultimo_poder)
	lancar.call(1)
	var normal: float = poderes[-1]
	var vida := [alvos[0].hp, alvos[1].hp]
	await get_tree().create_timer(1.5).timeout
	player.escolher_variante("%s:1" % ea, "dupla")
	var h0: float = alvos[0].hp
	var h1: float = alvos[1].hp
	lancar.call(1)
	var dupla: float = poderes[-1]
	await get_tree().create_timer(1.5).timeout
	print("VARIANTES dupla razao=", snappedf(dupla / normal, 0.001), " feriu=", alvos[0].hp < h0, ",", alvos[1].hp < h1)
	var ok: bool = alvos[0].hp < h0 and alvos[1].hp < h1 and absf(dupla / normal - 0.75) < 0.01
	print("VARIANTES dupla acertou dois=", ok, " antes=", vida, " depois=", [alvos[0].hp, alvos[1].hp])
	player.escolher_variante("%s:1" % ea, "concentrada")
	var s := player.magia_variada("%s:1" % ea)
	var base := Spells.get_spell("%s:1" % ea, player.classe)
	print("VARIANTES concentrada mana=", base.mana, "->", s.mana, " cd=", base.cd, "->", s.cd)
	ok = ok and int(s.mana) > int(base.mana) and float(s.cd) > float(base.cd)
	for v in [["tripla", 6], ["colossal", 6], ["ampla", 2], ["pesada", 2], ["focada", 4]]:
		player.escolher_variante("%s:%d" % [ea, v[1]], v[0])
		lancar.call(v[1])
		print("VARIANTES ", v[0], " poder=", int(player.ultimo_poder), " dados=", player.magia_variada("%s:%d" % [ea, v[1]]).get("var", "?"))
		ok = ok and player.magia_variada("%s:%d" % [ea, v[1]]).get("var", "") == v[0]
		await get_tree().create_timer(1.2).timeout
	player.escolher_variante("%s:3" % ea, "reforcado")
	lancar.call(3)
	print("VARIANTES escudo reforcado=", snappedf(player.shield_hp / player.max_hp, 0.01))
	ok = ok and absf(player.shield_hp - player.max_hp * player.fracao_escudo(player.shield_els) * 1.2) < 1.0
	var ea2: String = player.elem_a()
	var eb2: String = player.elem_b()
	var fr := [player.fracao_escudo([ea2]), player.fracao_escudo([eb2]), player.fracao_escudo([ea2, eb2])]
	print("VARIANTES fracoes do escudo=", fr)
	ok = ok and fr == [0.3, 0.6, 1.0]
	player.escolher_variante("%s:3" % ea, "explosivo")
	lancar.call(3)
	var perto: Monster = alvos[0]
	perto.global_position = player.global_position + Vector2(70, 10)
	await get_tree().create_timer(0.3).timeout
	var hp0 := perto.hp
	player._break_shield()
	print("VARIANTES explosivo feriu=", perto.hp < hp0)
	ok = ok and perto.hp < hp0
	player.save()
	player.reload()
	print("VARIANTES salvas=", player.variantes.size())
	ok = ok and player.variantes.size() >= 5
	player.variantes = antes
	player.save()
	print("VARIANTES OK" if ok else "VARIANTES FALHOU")


## Teste (--teste-combos): quem prepara o quê, bônus aplicado e gasto.
func _teste_combos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [70, 0.0]
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	var ea: String = player.elem_a()
	var alvo := Monster.new().configure("boneco", player.global_position + Vector2(120, 20), false, 5)
	entities.add_child(alvo)
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.foe = alvo
		player.cast_spell("%s:%d" % [ea, t])
	player.camera.reset_smoothing()
	await get_tree().create_timer(1.0).timeout
	player.combo_t = 0.0
	lancar.call(1)
	var normal := player.ultimo_poder
	lancar.call(3)
	var ok := player.combo_vale("%s:1" % ea) and not player.combo_vale("%s:6" % ea)
	print("COMBOS escudo preparou=", ok)
	lancar.call(1)
	print("COMBOS dobrado=", snappedf(player.ultimo_poder / normal, 0.01), " gasto=", player.combo_t <= 0.0)
	ok = ok and absf(player.ultimo_poder / normal - 2.0) < 0.01 and player.combo_t <= 0.0
	lancar.call(2)
	print("COMBOS controle->linha/cone=", player.combo_vale("%s:4" % ea))
	ok = ok and player.combo_vale("%s:4" % ea)
	lancar.call(4)
	print("COMBOS cone->area=", player.combo_vale("%s:6" % ea))
	ok = ok and player.combo_vale("%s:6" % ea)
	lancar.call(6)
	ok = ok and player.combo_t <= 0.0
	player.esq_cd = 0.0
	player.esquivar()
	print("COMBOS esquiva=", player.combo.get("nome", ""))
	ok = ok and player.combo_vale("%s:1" % ea)
	await get_tree().create_timer(Combos.JANELA + 0.5).timeout
	print("COMBOS expira=", player.combo_t <= 0.0)
	ok = ok and player.combo_t <= 0.0
	print("COMBOS OK" if ok else "COMBOS FALHOU")


## Teste (--teste-bonecos): dá para atacar os bonecos dentro da cidade, e só eles.
## --teste-verbonecos para ao lado deles (foto).
func _teste_bonecos() -> void:
	await get_tree().create_timer(2.0).timeout
	var bonecos: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.info.get("dummy", false))
	print("BONECOS ", bonecos.size(), " em ", bonecos.map(func(m): return Iso.to_grid(m.global_position)), " cidade=", bonecos.map(func(m): return Rules.is_safe(m.global_position)))
	var alvo: Monster = bonecos[1] if bonecos.size() > 1 else null
	if alvo == null:
		print("BONECOS FALHOU")
		return
	player.global_position = alvo.global_position + Vector2(-70, 80)
	player.camera.reset_smoothing()
	if "--teste-verbonecos" in _test_args():
		player.foe = alvo
		return
	await get_tree().create_timer(1.0).timeout
	var ok := bonecos.size() == 3 and Rules.is_safe(player.global_position)
	# têm de estar desenhados (já ficaram invisíveis por "dormirem" na cidade)
	for b in bonecos.filter(func(x): return Rules.gdist(x.global_position, player.global_position) < 6.0):
		var desenhado: bool = b.visual.visible and not b.visual.layers[-1]._pose.is_empty()
		if not desenhado:
			print("BONECOS invisivel em ", Iso.to_grid(b.global_position))
		ok = ok and desenhado
	var numeros := func() -> int: return CombatText.items.filter(func(x): return str(x.get("text", "")).is_valid_int()).size()
	# ataque automático ligado: o boneco à vista vira alvo sozinho
	var auto_antes: bool = Settings.auto.ataque
	Settings.auto.ataque = true
	player.foe = null
	await get_tree().create_timer(0.8).timeout
	var alvo_auto: bool = player.foe != null and bool(player.foe.info.get("dummy", false))
	print("BONECOS auto-alvo no boneco=", alvo_auto)
	ok = ok and alvo_auto
	Settings.auto.ataque = auto_antes
	CombatText.items.clear()
	player.foe = alvo
	var basico := 0
	for i in 20:
		await get_tree().create_timer(0.15).timeout
		basico = maxi(basico, numeros.call())
	CombatText.items.clear()
	player.mp = player.max_mp
	player.cds.clear()
	player.foe = alvo
	var mana := player.mp
	player.cast_spell("%s:1" % player.elem_a())
	await get_tree().create_timer(1.5).timeout
	var magia: int = numeros.call()
	print("BONECOS golpe basico=", basico, " magia=", magia, " gastou mana=", player.mp < mana)
	ok = ok and basico > 0 and magia > 0
	# um monstro comum não leva dano de quem está dentro da cidade
	var rato := Monster.new().configure("rato", player.global_position + Vector2(60, 0), false, 3)
	entities.add_child(rato)
	var h0 := rato.hp
	rato.take_damage(5, player)
	print("BONECOS rato protegido=", rato.hp == h0)
	ok = ok and rato.hp == h0
	rato.queue_free()
	print("BONECOS OK" if ok else "BONECOS FALHOU")


## Teste (--teste-sentados): quem senta levanta para andar, volta a sentar em casa; quem tem rota anda em pé.
func _teste_sentados() -> void:
	DayNight.force = 0.3  # de dia, para a rotina deixar cada um em casa
	await get_tree().create_timer(2.0).timeout
	var achar := func(nome: String) -> Npc:
		for m in rotina.moradores:
			if str(m.npc.display_name).begins_with(nome):
				return m.npc
		return null
	var corvin: Npc = achar.call("Corvin")
	var rufus: Npc = achar.call("Rufus")
	# Borin fica o dia todo na forja (é loja): não está na rotina
	var borin: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Borin"):
			borin = n
	var corpo := func(n: Npc) -> EquipmentItem: return n.visual.body_item
	var ok := corvin != null and rufus != null and borin != null
	rotina.set_process(false)
	await get_tree().create_timer(1.0).timeout
	var sentado: bool = corpo.call(corvin) == corvin._corpo_sentado and corvin._corpo_sentado != null
	print("SENTADOS corvin sentado em casa=", sentado, " rufus em pe=", corpo.call(rufus) == rufus._corpo_pe and rufus._corpo_pe != null)
	ok = ok and sentado and corpo.call(rufus) == rufus._corpo_pe
	var casa := corvin.global_position
	corvin.ir_por([casa + Vector2(60, 30)])
	await get_tree().create_timer(0.25).timeout
	var andando_pe: bool = corpo.call(corvin) == corvin._corpo_pe and corvin.visual.body_item.animations.has("walk")
	await get_tree().create_timer(2.5).timeout
	corvin.ir_por([casa])
	await get_tree().create_timer(3.5).timeout
	var voltou: bool = corpo.call(corvin) == corvin._corpo_sentado
	print("SENTADOS andando em pe=", andando_pe, " voltou a sentar=", voltou, " ferreiro anda=", borin.visual.body_item.animations.has("walk"))
	ok = ok and andando_pe and voltou and borin.visual.body_item.animations.has("walk")
	rotina.set_process(true)
	print("SENTADOS OK" if ok else "SENTADOS FALHOU")
