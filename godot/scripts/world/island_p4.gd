## Parte 4 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p3.gd"


## Teste (--teste-marcial): as 12 invocações (puras e híbridas) têm todos os golpes das suas
## sequências desenhados, lutam sozinhas com vários golpes diferentes e soltam a memória.
func _teste_marcial() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	Settings.auto["ataque"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.immortal_t = 999.0
	var chao := Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.global_position = chao + Vector2(-150, 40)
	var G = Summon.Golpes
	var quais: Array = []
	for el in ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]:
		quais.append([[el], false])
	for c in Spellbook.CLASS_ELEMENTS:
		quais.append([Spellbook.CLASS_ELEMENTS[c], true])
	var ok := true
	var estilos := {}
	for q in quais:
		var sm := Summon.make(player, q[0], q[1], "Híbrida")
		sm.global_position = chao
		entities.add_child(sm)
		var alvo := Monster.new().configure("boneco", chao + Vector2(200, 30))
		alvo.info = alvo.info.duplicate()
		alvo.info.erase("dummy")
		entities.add_child(alvo)
		alvo.set_physics_process(false)
		alvo.max_hp = 1.0e9
		alvo.hp = alvo.max_hp
		await get_tree().create_timer(0.3).timeout
		var falta := []
		var usados := {}
		if sm.estilo != "":
			var e: Dictionary = G.dados().estilos[sm.estilo]
			for s in e.perto + e.longe + [e.contra, ["esquiva"]]:
				for x in s:
					usados[x] = true
					if not sm.visual.corpo_extra.animations.has(x) or G.golpe(x).is_empty():
						falta.append(x)
		sm.foe = alvo
		player.foe = alvo
		var vistos := {}
		for i in 140:
			await get_tree().create_timer(0.1).timeout
			if not sm.golpe.is_empty():
				vistos[sm.golpe.nome] = true
			if i >= 70 and vistos.size() >= 3:
				break
		var dano := int(alvo.max_hp - alvo.hp)
		var p := sm.golpes_path
		var chave := sm.body_path.get_base_dir().get_file()
		sm.queue_free()
		player.foe = null
		alvo.queue_free()
		await get_tree().create_timer(0.3).timeout
		var certo: bool = p != "" and falta.is_empty() and vistos.size() >= 3 and dano > 0 and not Actor._bodies.has(p)
		estilos[str(usados.keys())] = true
		print("MARCIAL ", chave, " golpes=", usados.size(), " faltando=", falta, " usados na luta=", vistos.keys(), " dano=", dano, " ", "OK" if certo else "FALHA")
		ok = ok and certo
	ok = ok and estilos.size() == 12
	print("MARCIAL repertorios diferentes=", estilos.size())
	print("MARCIAL OK" if ok else "MARCIAL FALHOU")


## Arena das invocações (--teste-arena, ou ?teste=arena na página): cada golpe contra um alvo,
## com a área desenhada. O teste confere que o dano sai no contato, só na área, e que a memória
## dos golpes é solta quando a invocação sai.
func _teste_arena() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	Settings.auto["ataque"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.immortal_t = 999.0
	var chao := Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.global_position = chao + Vector2(-150, 40)
	var sm := Summon.make(player, ["raio"], false)
	sm.global_position = chao
	entities.add_child(sm)
	sm.set_meta("arena", true)
	var G = Summon.Golpes
	var foto := "--teste-arena" not in OS.get_cmdline_user_args()
	Summon.mostrar_area = true
	var alvo := Monster.new().configure("boneco", chao + Vector2(70, 12))
	alvo.info = alvo.info.duplicate()
	alvo.info.erase("dummy")
	entities.add_child(alvo)
	alvo.set_physics_process(false)
	alvo.max_hp = 1.0e9
	alvo.hp = alvo.max_hp
	await get_tree().create_timer(0.5).timeout
	var ok: bool = sm.estilo == "raio" and sm.visual.corpo_extra != null
	print("ARENA estilo=", sm.estilo, " folhas=", sm.visual.corpo_extra.animations.size() if sm.visual.corpo_extra else 0)
	sm.set_physics_process(false)
	var passo := func(t: float):
		var n := int(ceil(t / (1.0 / 60.0)))
		for i in n:
			if not sm.golpe.is_empty():
				sm._tick_golpe(1.0 / 60.0)
			sm.move(Vector2.ZERO, false, 1.0 / 60.0)
			sm.queue_redraw()
			await get_tree().process_frame
	if foto:
		# câmera na luta (na praça da cidade, sem bichos em volta) e o mago fora do quadro
		chao = Iso.to_screen(_free_tile(Vector2(28, 104)))
		player.global_position = chao + Vector2(-520, 0)
		player.camera.offset = chao - player.global_position + Vector2(30, -30)
		player.camera.zoom = Vector2(3.0, 3.0)
		Settings.auto["escudo_auto"] = false
		var lista: Array = G.dados().golpes.keys()
		var k := 0
		while true:
			sm.global_position = chao
			alvo.global_position = chao + Vector2(80, 14)
			alvo.hp = alvo.max_hp
			player.global_position = chao + Vector2(-520, 0)
			sm.dar_golpe(lista[k % lista.size()], alvo)
			# para a foto: congela perto do contato
			var g: Dictionary = sm.golpe.g
			await passo.call(G.instante(g, float(g.impacto[0])) - 0.02 if not g.impacto.is_empty() else float(g.dur) * 0.5)
			print("ARENA foto ", sm.golpe.get("nome", ""))
			await get_tree().create_timer(2.5).timeout
			await passo.call(float(g.dur))
			k += 1
	for nome in G.dados().golpes:
		var g: Dictionary = G.golpe(nome)
		sm.golpe = {}
		sm.global_position = chao
		alvo.global_position = chao + Vector2(70, 12)
		alvo.hp = alvo.max_hp
		sm.dar_golpe(nome, alvo)
		var cedo := true
		if not g.impacto.is_empty():
			await passo.call(maxf(0.0, G.instante(g, float(g.impacto[0])) - 0.05))
			cedo = alvo.hp >= alvo.max_hp - 0.5
		var quadro_max := 0
		var trocou := false
		while not sm.golpe.is_empty():
			await passo.call(1.0 / 60.0)
			trocou = trocou or sm.visual.layers[-1].item == sm.visual.corpo_extra
			quadro_max = maxi(quadro_max, sm.visual._frame)
		var dano: float = alvo.max_hp - alvo.hp
		# longe da área: nada
		alvo.global_position = chao + Vector2(420, 0)
		sm.global_position = chao
		alvo.hp = alvo.max_hp
		var gl := g.duplicate()
		gl.erase("avanco")
		sm.golpe = {"nome": nome, "g": gl, "t": 0.0, "feitos": 0, "alvo": null, "frente": Vector2.RIGHT}
		await passo.call(float(g.dur) + 0.05)
		var fora: bool = alvo.hp >= alvo.max_hp - 0.5
		var certo: bool = cedo and fora and trocou and quadro_max >= int(g.quadros) - 2 and (dano > 0.0) == (not g.impacto.is_empty())
		print("ARENA ", nome, " dano=", int(dano), " antes do contato limpo=", cedo, " fora da area=", fora, " quadros=", quadro_max + 1, "/", g.quadros, " ", "OK" if certo else "FALHA")
		ok = ok and certo
	# solta sozinho: sequências completas contra o alvo
	sm.golpe = {}
	sm.set_physics_process(true)
	sm.global_position = chao
	alvo.global_position = chao + Vector2(200, 30)
	alvo.hp = alvo.max_hp
	sm.foe = alvo
	player.foe = alvo
	var vistos := {}
	for i in 90:
		await get_tree().create_timer(0.1).timeout
		if not sm.golpe.is_empty():
			vistos[sm.golpe.nome] = true
	print("ARENA sozinho golpes=", vistos.keys(), " dano=", int(alvo.max_hp - alvo.hp))
	ok = ok and vistos.size() >= 3 and alvo.hp < alvo.max_hp
	# ao sair, a memória dos golpes é solta
	var p := sm.golpes_path
	sm.queue_free()
	await get_tree().create_timer(0.3).timeout
	ok = ok and not Actor._bodies.has(p)
	Summon.mostrar_area = false
	alvo.queue_free()
	print("ARENA memoria solta=", not Actor._bodies.has(p))
	print("ARENA OK" if ok else "ARENA FALHOU")


## Teste (--teste-golpes): cada chefe se apresenta, solta o golpe dele (com avisos), fere quem
## fica parado e cai sem erro. Na foto (?teste=golpes) um chefe repete o golpe perto do jogador.
func _teste_golpes() -> void:
	await get_tree().create_timer(2.0).timeout
	var G = Monster.Golpes
	player.immortal_t = 999.0
	Settings.auto["summon_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.level = maxi(player.level, 150)
	player._recalc()
	var base := Iso.to_screen(_free_tile(Vector2(100, 215)))
	var chefes := Monster.TYPES.keys().filter(func(t): return Monster.TYPES[t].get("chefe", false))
	var semgolpe := chefes.filter(func(t): return G.golpe_de(t).is_empty() and str(Monster.TYPES[t].get("body", "")) != "dragao")
	var ok := semgolpe.is_empty()
	print("GOLPES chefes=", chefes.size(), " com golpe proprio=", G.GOLPES.size(), " sem=", semgolpe)
	if "--teste-golpes" not in OS.get_cmdline_user_args():
		var d := Monster.new().configure("golem_ancestral", base, false, 999)
		entities.add_child(d)
		d.max_hp = 1.0e9
		d.hp = d.max_hp
		var k := 0
		var tipos: Array = G.GOLPES.keys()
		while true:
			player.global_position = base + Vector2(-240, 70)
			player.hp = player.max_hp
			d.foe = player
			if d._busy <= 0.0:
				d.global_position = base
				G.usar(d, G.GOLPES["golem_ancestral"], player)
			await get_tree().create_timer(2.2).timeout
	for t in G.GOLPES:
		var m := Monster.new().configure(t, base, false, 999)
		entities.add_child(m)
		m.max_hp = 1.0e9
		m.hp = m.max_hp
		player.global_position = base + Vector2(-170, 40)
		player.immortal_t = 0.0
		var feriu := false
		var avisos := 0
		m.foe = player
		m.golpe_estado = {"apresentado": true, "cd": 0.0}
		m._busy = 0.0
		await get_tree().create_timer(0.1).timeout
		for i in 36:
			player.invis = false
			player.hp = player.max_hp
			var antes := player.hp
			await get_tree().create_timer(0.1).timeout
			avisos = maxi(avisos, get_tree().get_nodes_in_group("aviso_chefe").size())
			feriu = feriu or player.hp < antes - 0.5
		var livre := not Actor.walkable.is_valid() or bool(Actor.walkable.call(m.global_position))
		player.immortal_t = 999.0
		m._die(player)
		await get_tree().create_timer(0.3).timeout
		var bom := avisos > 0 and livre and m.dead and absf(m.visual.position.y) < 1.0
		print("GOLPES ", t, " avisos=", avisos, " feriu=", feriu, " pos_livre=", livre, " ", "OK" if bom else "FALHA")
		ok = ok and bom
		m.queue_free()
		await get_tree().create_timer(0.2).timeout
	print("GOLPES OK" if ok else "GOLPES FALHOU")


func ui_melhores() -> void:
	var esc: Dictionary = player.melhores_equipamentos()
	for s in esc:
		player.try_equip(esc[s])


## Teste (--teste-melhores): o rank respeita a prioridade e o "Equipar melhores" não deixa
## nada melhor guardado.
func _teste_melhores() -> void:
	await get_tree().create_timer(2.0).timeout
	var R = player.Ranking
	var S = player.Series
	var c: String = player.classe
	var n := func(d: Dictionary) -> Array: return R.notas(d, c)
	var ok: bool = R.comparar(n.call({"magia": 1}), n.call({"defesa": 999, "vida": 999})) > 0
	ok = ok and R.comparar(n.call({"ataque": 4}), n.call({"defesa": 999})) > 0
	ok = ok and R.comparar(n.call({Spellbook.elements_of(c)[0]: 2}), n.call({"defesa": 999})) > 0
	ok = ok and R.comparar(n.call({"defesa": 1}), n.call({"velocidade": 99, "mana": 999})) > 0
	ok = ok and R.comparar(n.call({"velocidade": 1}), n.call({"mana": 999, "vida": 999})) > 0
	ok = ok and R.comparar(n.call({"mana": 1}), n.call({"vida": 999})) > 0
	print("MELHORES prioridade ", "OK" if ok else "FALHA")
	# mochila com de tudo: conjuntos da própria classe e de outra, itens soltos e únicos
	player.level = 250
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag = []
	var outro := "agua" if c != "agua" else "fogo"
	for o in [3, 9, 17, 25]:
		for peca in S.PECAS:
			player.bag.append(S.id_de(o, c, peca))
			player.bag.append(S.id_de(o, outro, peca))
	for id in ItemDB.items.keys():
		if not String(id).begins_with("serie.") and not player.bag.has(String(id)):
			player.bag.append(String(id))
	ui_melhores()
	await get_tree().create_timer(0.5).timeout
	var vestidos: Dictionary = player.equipment.all().duplicate()
	var base: Array = R.notas(R.total(vestidos), c)
	var sobra := []
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		var t := vestidos.duplicate()
		t[it.slot] = it
		if R.comparar(R.notas(R.total(t), c), base) > 0:
			sobra.append(str(id))
	ok = ok and sobra.is_empty() and vestidos.size() >= 9
	for s in vestidos:
		print("MELHORES ", EquipSlot.slot_name(s), ": ", vestidos[s].display_name, " ", vestidos[s].stats)
	print("MELHORES total ", base, " trocas que melhorariam=", sobra)
	# de novo não troca nada
	ok = ok and player.melhores_equipamentos() == vestidos
	# em cada espaço, 10 níveis a mais (ou qualquer nível a mais entre itens comuns) nunca perde
	var todos := []
	for id in ItemDB.items.keys():
		var nome_id := String(id)
		if nome_id.contains("#") or nome_id.begins_with("serie."):
			continue
		todos.append(ItemDB.get_item(nome_id))
		for sufixo in ["#r.1.1", "#r.3.2", "#5.0.1", "#1.4.3"]:
			var u := ItemDB.get_item(nome_id + sufixo)
			if u != null and not nome_id.begins_with("chefe_"):
				todos.append(u)
	for o in range(1, 26):
		for peca in S.PECAS:
			todos.append(ItemDB.get_item(S.id_de(o, c, peca)))
			todos.append(ItemDB.get_item(S.id_de(o, c, peca) + "#r.3.4"))
	var furos := []
	for x: EquipmentItem in todos:
		for y: EquipmentItem in todos:
			if x == null or y == null or x.slot != y.slot or x.stats.is_empty() or y.stats.is_empty() or player.de_outro_elemento(x) or player.de_outro_elemento(y):
				continue
			# itens de nível 1 de arquivo podem empatar; a folga de 10 cobre os especiais
			if x.level_req >= y.level_req + 10 and R.comparar(R.notas(x.stats, c), R.notas(y.stats, c)) < 0:
				furos.append("%s(%d) < %s(%d)" % [x.id, x.level_req, y.id, y.level_req])
	print("MELHORES itens comparados=", todos.size(), " fora de ordem=", furos.size(), " ", furos.slice(0, 8))
	ok = ok and furos.is_empty()
	# sorteios pequenos conferidos contra todas as combinações possíveis
	var erros := 0
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	var poco := []
	for id in ItemDB.items.keys():
		var s := String(id)
		if not s.contains("#") and not s.begins_with("serie."):
			poco.append(ItemDB.get_item(s))
			for k in ItemSets.LISTA:
				for peca in ItemSets.LISTA[k].pecas.size():
					if ItemSets.LISTA[k].pecas[peca][0] == s:
						poco.append(ItemDB.get_item(ItemSets.peca_id(k, peca)))
	for rodada in 14:
		var itens := []
		var baixo := 1 + sorte.randi_range(0, 3)
		for o in [baixo, baixo + 1, baixo + 2]:
			for peca in S.PECAS:
				if sorte.randf() < 0.55:
					itens.append(ItemDB.get_item(S.id_de(o, c if sorte.randf() < 0.8 else outro, peca)))
		for k in 30:
			itens.append(poco[sorte.randi() % poco.size()])
		var por_slot := {}
		for it: EquipmentItem in itens:
			if not por_slot.has(it.slot):
				por_slot[it.slot] = []
			if not por_slot[it.slot].has(it) and por_slot[it.slot].size() < (3 if it.slot < 7 else 2):
				por_slot[it.slot].append(it)
		itens = []
		var combos := [{}]
		for sl in por_slot:
			itens.append_array(por_slot[sl])
			var mais := []
			for base_c: Dictionary in combos:
				for it in por_slot[sl]:
					var d := base_c.duplicate()
					d[sl] = it
					mais.append(d)
			combos = mais
			if combos.size() > 4000:
				combos.shuffle()
				combos.resize(4000)
		var achado: Array = R.notas(R.total(R.escolher(itens, {}, c)), c)
		for d: Dictionary in combos:
			if R.comparar(R.notas(R.total(d), c), achado) > 0:
				erros += 1
				break
	print("MELHORES sorteios com combinacao melhor que a escolhida=", erros)
	ok = ok and erros == 0
	# nada de peça de outra classe quando a própria é igual
	player.bag = []
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	for peca in S.PECAS:
		player.bag.append(S.id_de(25, outro, peca))
		player.bag.append(S.id_de(25, c, peca))
	ui_melhores()
	var alheias := player.equipment.all().values().filter(func(x): return player.de_outro_elemento(x))
	print("MELHORES pecas de outra classe vestidas=", alheias.size())
	ok = ok and alheias.is_empty()
	# tempo do cálculo com a mochila enorme
	player.bag = []
	for o in range(1, 26):
		for peca in S.PECAS:
			player.bag.append(S.id_de(o, c, peca))
	var t0 := Time.get_ticks_msec()
	player.melhores_equipamentos()
	var gasto := Time.get_ticks_msec() - t0
	print("MELHORES tempo com ", player.bag.size(), " itens: ", gasto, " ms")
	ok = ok and gasto < 1500
	# conjunto: quatro peças um pouco piores ganham pelo bônus
	player.bag = []
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	for peca in S.PECAS:
		player.bag.append(S.id_de(25, c, peca))
	ui_melhores()
	ok = ok and S.completos(player.equipment).size() == 1 and player.equipment.all().size() == S.PECAS.size()
	print("MELHORES OK" if ok else "MELHORES FALHOU")


## Teste (--teste-venda): o "vender tudo" leva o que é fraco ou de outro elemento e guarda o
## vestido, o mais forte e o de nível maior; as armas altas usam os modelos novos.
func _teste_venda() -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var meu: String = player.classe
	var outro := "agua" if meu != "agua" else "fogo"
	player.level = 120
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	var vestido: String = S.id_de(8, meu, "peito")
	var fraco: String = S.id_de(3, meu, "peito")
	var forte: String = S.id_de(11, meu, "peito")
	var alheio_alto: String = S.id_de(12, outro, "peito")
	var alheio_fraco: String = S.id_de(2, outro, "cabeca")
	var sem_par: String = S.id_de(2, meu, "livro")
	var alheio_item := "cajado_mare" if outro == "agua" else "cajado_brasa"
	player.bag = [vestido, fraco, forte, alheio_alto, alheio_fraco, sem_par, alheio_item]
	player.try_equip(ItemDB.get_item(vestido))
	var lista := player.equipamentos_para_vender()
	var ok := lista.has(fraco) and lista.has(alheio_alto) and lista.has(alheio_fraco) and lista.has(alheio_item) and not lista.has(vestido) and not lista.has(forte) and not lista.has(sem_par)
	print("VENDA leva=", lista)
	var ouro0: int = player.gold
	var brann: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador":
			brann = n
	var dlg := NpcDialog.inst
	dlg.open(brann, player)
	dlg._confirmando = true
	dlg._sell_all()
	dlg.close()
	print("VENDA sobrou=", player.bag, " ouro +", player.gold - ouro0)
	ok = ok and player.bag.size() == 3 and player.bag.has(vestido) and player.bag.has(forte) and player.bag.has(sem_par) and player.gold > ouro0
	# armas altas com os modelos novos
	for classe in S.CLASSES:
		for ordem in [4, 5, 18, 22, 25]:
			for peca in ["cajado", "livro"]:
				var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
				var c := EquipLayer.camada(it)
				var usa: bool = it.has_meta("modelo") and str(c[0]).contains("/" + str(it.get_meta("modelo")) + "/")
				ok = ok and not c.is_empty() and ItemSlot.icon_tex(str(it.get_meta("icone"))) != null and usa == (ordem >= 5)
	print("VENDA armas 250: ", ItemDB.get_item(S.id_de(25, "fogo", "cajado")).get_meta("modelo"), " / ", ItemDB.get_item(S.id_de(25, "fogo", "livro")).get_meta("modelo"))
	print("VENDA OK" if ok else "VENDA FALHOU")
