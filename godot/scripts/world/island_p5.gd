## Parte 5 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p4.gd"


## Teste (--teste-balanco): todo monstro aparece no mapa, o continente vai até o 250 e, em cada
## faixa de nível, um mago com o equipamento daquela faixa mata e aguenta num ritmo parecido.
func _teste_balanco() -> void:
	await get_tree().create_timer(2.0).timeout
	var ok := true
	var vistos := {}
	var maior := 0
	var por_area := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		vistos[m.mtype] = true
		maior = maxi(maior, m.level)
		var r := nome_regiao(m.home)
		if _faixas.has(r):
			var a: Array = por_area.get(r, [999, 0, 0])
			por_area[r] = [mini(a[0], m.level), maxi(a[1], m.level), a[2] + 1]
	var faltam := Monster.TYPES.keys().filter(func(t): return not vistos.has(t))
	print("BALANCO tipos no mapa=", vistos.size(), "/", Monster.TYPES.size(), " fora=", faltam, " maior nivel=", maior)
	for r in _faixas:
		print("BALANCO area ", r, " faixa=", _faixas[r], " real=", por_area.get(r, "sem monstros"))
		ok = ok and por_area.has(r)
	ok = ok and faltam.is_empty() and maior == 250
	var S = player.Series
	for l in [10, 20, 40, 60, 90, 120, 150, 180, 210, 250]:
		player.level = l
		for sl in EquipSlot.all():
			player.equipment.unequip(sl)
		var ordem := clampi(l / 10, 1, 25)
		for peca in S.PECAS:
			player.equipment.equip(ItemDB.get_item(S.id_de(ordem, player.classe, peca)))
		player.skills.magia = [int(l * 0.5) + 5, 0.0]
		player.skills.defesa = [int(l * 0.12) + 1, 0.0]
		player._recalc()
		var alvo := Monster.em_nivel(Monster.TYPES["demonio_menor"], l)
		var golpe := float(player.spell_power(Spells.get_spell(player.elem_a() + ":1", player.classe))) * 0.875 - float(alvo.def)
		var lancar := float(alvo.hp) / maxf(1.0, golpe)
		var g := player.gear()
		var dano := float(Rules.mitigar(float(alvo.atk) * 0.875 * Rules.nivel_dano_recebido(l, l), l, float(g.get("defesa", 0)), int(player.skills.defesa[0]), false, Ajustes.classe(player.classe, "defesa")))
		var aguenta := float(player.max_hp) / dano
		var mortes := float(Rules.xp_to_reach(l + 1) - Rules.xp_to_reach(l)) / float(alvo.xp)
		print("BALANCO nv ", l, ": monstro vida=", int(alvo.hp), " atk=", int(alvo.atk), " | magia 1 tira ", int(golpe), " -> ", snappedf(lancar, 0.1), " lancamentos | mago vida=", int(player.max_hp), " leva ", int(dano), " -> aguenta ", snappedf(aguenta, 0.1), " golpes | ", int(mortes), " mortes por nivel")
	print("BALANCO OK" if ok else "BALANCO FALHOU")


## Teste (--teste-series): os 900 itens montam, têm camada e ícone, crescem com o nível, dá
## para vestir, o bônus entra e eles aparecem no saque. Na foto (?teste=series) oito magos
## vestem conjuntos de níveis diferentes.
func _teste_series() -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var ok := true
	var total := 0
	var sem := []
	var antes := {}
	var nomes := {}
	for classe in S.CLASSES:
		for ordem in range(1, S.QUANTOS + 1):
			for peca in S.PECAS:
				var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
				if it == null:
					sem.append([classe, ordem, peca])
					continue
				total += 1
				nomes[it.display_name] = true
				if EquipLayer.camada(it).is_empty() or ItemSlot.icon_tex(str(it.get_meta("icone"))) == null:
					sem.append([it.id, it.placeholder_style, it.get_meta("icone")])
				var soma := 0
				for k in it.stats:
					soma += int(it.stats[k])
				var chave: String = classe + peca
				ok = ok and soma > int(antes.get(chave, 0))
				antes[chave] = soma
	print("SERIES itens=", total, " nomes diferentes=", nomes.size(), " sem camada ou icone=", sem.slice(0, 4), " crescem=", ok)
	ok = ok and total == S.CLASSES.size() * S.QUANTOS * S.PECAS.size() and sem.is_empty()
	player.level = 250
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)  # o perfil de teste pode ter ficado vestido
	player._recalc()
	var vida0: float = player.max_hp
	for peca in S.PECAS:
		var id: String = S.id_de(25, player.classe, peca)
		player.give_item(id)
		var vestiu: bool = player.try_equip(ItemDB.get_item(id))
		ok = ok and vestiu
	player._recalc()
	var g := player.gear()
	print("SERIES nivel 250 vestido: vida ", int(vida0), " -> ", int(player.max_hp), " atributos=", g, " completos=", S.completos(player.equipment))
	ok = ok and player.max_hp > vida0 and S.completos(player.equipment).size() == 1 and player.visual._aura_serie != null
	var variante := ItemVariants.sortear(S.id_de(3, "fogo", "cajado"))
	ok = ok and ItemDB.get_item(variante) != null
	player.bag.clear()
	for i in 4000:
		player._roll_drop(str(Monster.TYPES["dragao_vendaval"].name))
	var caiu := player.bag.filter(func(b): return String(b).begins_with("serie."))
	print("SERIES variante=", variante, " saque do dragao: ", caiu.size(), " pecas, ex ", caiu.slice(0, 2))
	ok = ok and caiu.size() >= 9
	if "--teste-series" in OS.get_cmdline_user_args():
		print("SERIES OK" if ok else "SERIES FALHOU")
		return
	var base := Iso.to_screen(CAMPO_TESTE + Vector2(0, 3))
	var k := 0
	for ordem in [1, 5, 9, 13, 16, 19, 23, 25]:
		var classe: String = S.CLASSES[k % 4]
		var eq := {}
		for peca in S.PECAS:
			var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
			eq[it.slot] = String(it.id)
		var rp := RemotePlayer.new()
		rp.position = base + Vector2(-210 + (k % 4) * 140, -40 + (k / 4) * 130)
		entities.add_child(rp)
		rp.apply_state({"x": rp.position.x, "y": rp.position.y, "c": classe, "n": "nivel %d" % (ordem * 10), "f": "S" if k % 2 == 0 else "SE", "a": "idle", "eq": eq})
		k += 1
	player.camera.position_smoothing_enabled = false
	while true:
		player.global_position = base + Vector2(-900, 0)
		player.camera.offset = Vector2(900, -30)
		await get_tree().create_timer(0.1).timeout


## Teste (--teste-voo): o dragão dorme, acorda quando o jogador chega, voa em rasante ferindo
## e pousa em chão livre. Na foto da web (?teste=voo) ele repete os voos perto do jogador.
func _teste_voo() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 999.0
	Settings.auto["summon_auto"] = false  # invocação por perto também acorda o dragão
	player.level = maxi(player.level, 150)  # um novato morreria no meio do teste
	player._recalc()
	player.hp = player.max_hp
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var base := Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.global_position = base + Vector2(-700, 0)
	var d := Monster.new().configure("dragao_rubro", base, false, 999)
	entities.add_child(d)
	d.max_hp = 1.0e9  # o perfil de teste pode ser forte o bastante para matar o dragão
	d.hp = d.max_hp
	await get_tree().create_timer(1.0).timeout
	var ok: bool = d.drag != null and d.drag.estado == "sono" and d.anim == "sleep"
	print("VOO longe: estado=", d.drag.estado, " anim=", d.anim)
	player.global_position = base + Vector2(-230, 40)
	await get_tree().create_timer(0.5).timeout
	print("VOO chegou perto: estado=", d.drag.estado, " anim=", d.anim)
	ok = ok and d.drag.estado != "sono"
	await get_tree().create_timer(1.2).timeout
	d.drag._voo = 0.0
	d._busy = 0.0
	var vistos := {}
	var alto := 0.0
	var vida := float(player.hp)
	var rajadas := 0
	player.immortal_t = 0.0
	for k in 70:
		player.hp = player.max_hp
		player.invis = false  # o autoteste conjura o véu, que faz o dragão perder o alvo
		if d.drag.estado in ["sobe", "ida"]:
			d.foe = player
		await get_tree().create_timer(0.1).timeout
		vistos[d.drag.estado] = true
		alto = maxf(alto, d.drag.altura)
		rajadas = maxi(rajadas, d.drag._atingidos.size())
		if vistos.has("volta") and d.drag.estado == "chao":
			break
	player.immortal_t = 999.0
	var livre := not Actor.walkable.is_valid() or bool(Actor.walkable.call(d.global_position))
	print("VOO fases=", vistos.keys(), " altura=", int(alto), " atingidos=", rajadas, " pousou_livre=", livre, " altura_final=", int(d.drag.altura))
	ok = ok and vistos.has("rasante") and vistos.has("volta") and d.drag.estado == "chao" and livre and d.drag.altura < 1.0
	if "--teste-voo" in OS.get_cmdline_user_args():
		player.global_position = base + Vector2(-2200, 0)
		for sm in player.summons.values():
			sm.queue_free()
		player.summons.clear()
		await get_tree().create_timer(0.3).timeout
		d.foe = null
		d._clear_status()  # queimadura ou chão em chamas de antes também acordariam
		for z in get_tree().get_nodes_in_group("zonas"):
			z.queue_free()
		d.drag._quieto = 100.0
		d.global_position = d.home
		d._busy = 0.0
		await get_tree().create_timer(2.5).timeout
		var pp = d._player()
		print("VOO sozinho de novo: estado=", d.drag.estado, " foe=", d.foe, " perto=", pp, " a ", -1.0 if pp == null else Rules.gdist(pp.global_position, d.global_position), " longe=", d._far, " casa=", Rules.gdist(d.global_position, d.home), " quieto=", d.drag._quieto, " ocupado=", d._busy, " ferido=", d.hurt_t, " st=", d._st_t, " morto=", d.dead)
		ok = ok and d.drag.estado == "sono"
		d.take_damage(5, player, true)
		await get_tree().create_timer(0.2).timeout
		d._die(player)
		await get_tree().create_timer(0.5).timeout
		ok = ok and d.dead and d.drag.altura < 1.0
		print("VOO OK" if ok else "VOO FALHOU")
		return
	while true:
		player.global_position = base + Vector2(-260, 60)
		player.immortal_t = 999.0
		if d.drag.estado == "chao":
			d.drag._voo = 0.0
			d._busy = 0.0
		await get_tree().create_timer(0.5).timeout


## Teste (--teste-arvores): fogo e raio acendem árvores, água não; a invocação empurra menos.
## Na foto da web (?teste=arvores) o fogo é renovado perto do jogador.
func _teste_arvores() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	var arvores: Array = []
	for n in entities.get_children():
		if n is Prop and n.trunk_solid and n.tex != null:
			arvores.append(n)
	var meio := Iso.to_screen(CAMPO_TESTE)
	arvores.sort_custom(func(a, b): return a.global_position.distance_to(meio) < b.global_position.distance_to(meio))
	var ok := arvores.size() > 3
	var a: Prop = arvores[0]
	var b: Prop = null
	for q in arvores:
		if Rules.gdist(q.global_position, a.global_position) > 6.0:
			b = q
			break
	player.global_position = a.global_position + Vector2(-150, 90)
	var pai := player.get_parent()
	ElemZone.atingir(pai, a.global_position, 1.0, ["agua"], 1.0, null)
	ok = ok and not a.has_meta("fogo")
	ElemZone.atingir(pai, a.global_position, 1.0, ["fogo"], 1.0, null)
	ElemZone.atingir(pai, b.global_position, 1.0, ["raio"], 1.0, null)
	print("ARVORES total=", arvores.size(), " fogo=", a.has_meta("fogo"), " raio=", b.has_meta("fogo"))
	ok = ok and a.has_meta("fogo") and b.has_meta("fogo")
	await get_tree().create_timer(2.0).timeout
	print("ARVORES tostando=", a.self_modulate.r < 0.95, " em chamas=", get_tree().get_nodes_in_group("arvores_em_chamas").size())
	ok = ok and a.self_modulate.r < 0.95
	var m: Monster = null
	for q in get_tree().get_nodes_in_group("monsters"):
		if not q.dead and not q.boss and not q.info.get("dummy", false) and str(q.info.get("el", "")) != "vento":
			m = q
			break
	m.apply_effect("vento", 1.0, player, false)
	var cheio: float = m._knock_v.length()
	m.apply_effect("vento", 1.0, player, false, false, Summon.EMPURRAO)
	print("ARVORES empurrao ", int(cheio), " -> invocacao ", int(m._knock_v.length()))
	ok = ok and absf(m._knock_v.length() - cheio * 0.3) < 1.0
	if "--teste-arvores" in OS.get_cmdline_user_args():
		print("ARVORES OK" if ok else "ARVORES FALHOU")
		return
	player.camera.position_smoothing_enabled = false
	var n := 0
	while true:
		player.foe = null
		player.target = null
		player.global_position = a.global_position + Vector2(-190, -70)
		if n % 12 == 0:
			ElemZone.atingir(pai, a.global_position, 2.5, ["fogo"], 1.0, null)
		n += 1
		await get_tree().create_timer(0.25).timeout


## Teste (--teste-elementos): marcas no chão, reações e efeito nos monstros. Na foto da web
## (?teste=elementos) as marcas aparecem lado a lado perto do jogador.
func _teste_elementos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.global_position = Iso.to_screen(CAMPO_TESTE)
	var pai := player.get_parent()
	var ok := true
	var casos := [["fogo", "", "chamas"], ["agua", "", "poca"], ["gelo", "", "gelo"], ["fogo", "agua", "vapor"],
		["agua", "raio", "choque"], ["agua", "terra", "lama"], ["fogo", "vento", "incendio"]]
	var i := 0
	for c in casos:
		var pos := Iso.to_screen(CAMPO_TESTE + Vector2(-6.0 + (i % 4) * 4.0, -2.0 + (i / 4) * 5.0) + Vector2(1.0, -1.0))
		ElemZone.atingir(pai, pos, 1.4, [c[0]], 100.0, player)
		if c[1] != "":
			ElemZone.atingir(pai, pos, 1.4, [c[1]], 100.0, player)
		var achou := ""
		for z in get_tree().get_nodes_in_group("zonas"):
			if Rules.gdist(z.global_position, pos) < 0.5:
				achou += z.tipo
		print("ELEM ", c[0], " + ", c[1], " = ", achou)
		ok = ok and achou == c[2]
		i += 1
	# um monstro em cima de chamas perde vida; molhado, o raio dói mais
	var m: Monster = null
	for q in get_tree().get_nodes_in_group("monsters"):
		if not q.dead and not q.boss:
			m = q
			break
	var mp := Iso.to_screen(CAMPO_TESTE + Vector2(0, 6))
	m.global_position = mp
	m.home = mp
	m.hp = m.max_hp
	ElemZone.atingir(pai, mp, 2.0, ["fogo"], 60.0, player)
	await get_tree().create_timer(1.3).timeout
	print("ELEM monstro nas chamas: ", int(m.max_hp), " -> ", int(m.hp), " morto=", m.dead)
	ok = ok and (m.hp < m.max_hp or m.dead)
	if "--teste-elementos" in OS.get_cmdline_user_args():
		print("ELEMENTOS OK" if ok else "ELEMENTOS FALHOU")
		return
	# foto: renova as marcas
	while true:
		await get_tree().create_timer(2.5).timeout
		var k := 0
		for c in casos:
			var pos := Iso.to_screen(CAMPO_TESTE + Vector2(-6.0 + (k % 4) * 4.0, -2.0 + (k / 4) * 5.0) + Vector2(1.0, -1.0))
			ElemZone.atingir(pai, pos, 1.4, [c[0]], 1.0, null)
			if c[1] != "":
				ElemZone.atingir(pai, pos, 1.4, [c[1]], 1.0, null)
			k += 1


## Teste (--teste-casa): compra, guarda e tira coisas, troca de personagem e acorda em casa.
## Usa um arquivo separado para não mexer na casa de verdade.
func _teste_casa() -> void:
	await get_tree().create_timer(2.0).timeout
	HouseStore.arquivo = "user://teste_casa.cfg"
	DirAccess.remove_absolute(HouseStore.arquivo)
	HouseStore._lido = ""
	HouseStore.carregar()
	var h: HouseChest = null
	for q in get_tree().get_nodes_in_group("casas"):
		if q.id == "casa_10":
			h = q
	var ok := h != null and get_tree().get_nodes_in_group("casas").size() == 3
	player.global_position = h.acordar
	await get_tree().create_timer(0.5).timeout
	print("CASA dentro=", h.jogador_dentro(), " livre=", map.walkable(h.acordar), " distancia do bau=", snappedf(Rules.gdist(h.global_position, h.acordar), 0.1))
	ok = ok and h.jogador_dentro()
	player.gold = 100
	print("CASA sem ouro: ", HouseStore.comprar(player, "casa_10"))
	player.gold = 2000
	var r := HouseStore.comprar(player, "casa_10")
	print("CASA compra: '", r, "' ouro=", player.gold, " espacos=", HouseStore.capacidade())
	ok = ok and r == "" and player.gold == 500
	h.abrir(player)
	player.bag.clear()
	player.loot = {}
	var id := ItemVariants.sortear("cajado_brasa")
	player.give_item(id)
	player.loot = {"teste_x": 7}
	var a := HouseStore.guardar_item(player, id)
	var b := HouseStore.guardar_saque(player, "teste_x")
	HouseStore.mover_ouro(player, 400)
	h._render()
	print("CASA guardou: '", a, "' '", b, "' bolsa tem=", player.bag.has(id), " bau=", HouseStore.itens.size(), "+", HouseStore.saque, " ouro bau=", HouseStore.ouro)
	ok = ok and a == "" and b == "" and not player.bag.has(id) and HouseStore.ouro == 400
	HouseStore._lido = ""
	HouseStore.carregar()
	var c := HouseStore.pegar_item(player, id)
	var d := HouseStore.pegar_saque(player, "teste_x")
	HouseStore.mover_ouro(player, -99999)
	print("CASA tirou (relido do arquivo): '", c, "' '", d, "' bolsa tem=", player.bag.has(id), " saque=", player.loot, " ouro=", player.gold)
	ok = ok and c == "" and d == "" and player.bag.has(id) and player.gold == 500
	h.fechar()
	player.casa = "casa_10"
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	player.global_position = Iso.to_screen(CAMPO_TESTE)
	player.take_damage(9999999, "teste")
	await get_tree().create_timer(4.0).timeout
	print("CASA acordou em casa=", player.global_position.distance_to(h.acordar) < 20.0)
	ok = ok and player.global_position.distance_to(h.acordar) < 20.0
	player.casa = ""
	player.save()
	DirAccess.remove_absolute(HouseStore.arquivo)
	print("CASA OK" if ok else "CASA FALHOU")


## Teste (--teste-rotina): praça no fim de tarde, casa de madrugada, volta de dia.
func _teste_rotina() -> void:
	DayNight.force = 0.3
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	var ok := rotina.moradores.size() >= 14
	var p := CityData.praca()
	for dy in range(-4, 6):
		var linha := ""
		for dx in range(-5, 6):
			linha += "." if map.walkable_grid(p + Vector2(dx, dy)) else "#"
		print("ROTINA praca ", linha)
	Engine.time_scale = 4.0
	for passo in [[0.64, "praca"], [0.9, "casa"], [0.3, "dia"]]:
		DayNight.force = passo[0]
		await get_tree().create_timer(120.0).timeout
		var chegou := 0
		var longe := []
		for i in rotina.moradores.size():
			var m: Dictionary = rotina.moradores[i]
			var n: Npc = m.npc
			var g := Iso.to_grid(n.global_position)
			var certo := false
			if passo[1] == "praca":
				certo = g.distance_to(CityData.praca()) < 4.6
			elif passo[1] == "casa":
				var b: Building = predios.get(str(m.casa))
				certo = Rect2(b.og, b.rect.size).has_point(g)
			else:
				certo = not n.andando() and (not n.waypoints.is_empty() or n.global_position.distance_to(m.pos) < 40.0)
			if certo:
				chegou += 1
			else:
				longe.append("%s %s" % [n.display_name.get_slice(",", 0), str(Vector2i(g))])
		print("ROTINA ", passo[1], ": ", chegou, "/", rotina.moradores.size(), " bardo=", rotina.bardo != null, " faltam=", longe)
		ok = ok and chegou >= rotina.moradores.size() - 1
	Engine.time_scale = 1.0
	DayNight.force = -1.0
	print("ROTINA OK" if ok else "ROTINA FALHOU")


func _medir(nome: String, dur := 6.0) -> void:
	var quadros: Array[float] = []
	var antes := Time.get_ticks_usec()
	var proc := 0.0
	var fis := 0.0
	var fim := antes + int(dur * 1000000.0)
	while Time.get_ticks_usec() < fim:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		quadros.append((agora - antes) / 1000.0)
		antes = agora
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var n := quadros.size()
	var total := 0.0
	var longos := 0
	for q in quadros:
		total += q
		if q > 50.0:
			longos += 1
	quadros.sort()
	var luzes := get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(l): return l.visible and l.enabled).size()
	print("FPS %s: fps=%.1f p95=%.0fms pior=%.0fms longos=%d proc=%.1fms fis=%.1fms desenhos=%d objs=%d luzes=%d nos=%d" % [nome, n * 1000.0 / total,
		quadros[int(n * 0.95)], quadros[n - 1], longos, proc / n, fis / n,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), luzes,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
