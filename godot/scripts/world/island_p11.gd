## Parte 11 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p10.gd"


## Teste (--teste-modelos): todo monstro tem corpo renderizado com as animações em 8 direções.
## --teste-vermodelos (+ --teste-pag=N) põe 15 deles em fila perto do jogador (foto).
func _teste_modelos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var ids: Array = Monster.TYPES.keys().filter(func(k): return not Monster.TYPES[k].get("dummy", false))
	if "--teste-vermodelos" in _test_args():
		var pag := 0
		for a in _test_args():
			if str(a).begins_with("--teste-pag="):
				pag = int(str(a).split("=")[1])
		for m in get_tree().get_nodes_in_group("monsters"):
			m.queue_free()
		var centro := _free_tile(CAMPO_TESTE)
		player.global_position = Iso.to_screen(centro)
		player.camera.reset_smoothing()
		player.set_zoom(0.75)
		DayNight.force = 0.1
		await get_tree().create_timer(2.5).timeout
		for p in entities.get_children():
			if p is Prop and Rules.gdist(p.global_position, player.global_position) < 14.0:
				p.visible = false
		var mostra: Array = []
		var lista: Array = ids.slice(pag * 15, pag * 15 + 15)
		for i in lista.size():
			var onde := player.global_position + Vector2((i % 5 - 2) * 190.0, (i / 5 - 1) * 175.0 + 70.0)
			var m := Monster.new().configure(lista[i], onde)
			entities.add_child(m)
			m.carregar_corpo()
			m.process_mode = Node.PROCESS_MODE_DISABLED
			mostra.append(m)
		for volta in 200:
			await get_tree().create_timer(0.1).timeout
			for m in mostra:
				m.process_mode = Node.PROCESS_MODE_DISABLED
				m.visual.tick(0.1, "SE", "idle", 0.0)
		return
	var falhas: Array = []
	var corpos := {}
	for t in ids:
		var m := Monster.new().configure(t, player.global_position + Vector2(300, 0))
		entities.add_child(m)
		m.carregar_corpo()
		var it = m.visual.body_item
		if it == null:
			falhas.append(t + " sem corpo")
		else:
			corpos[m.body_path] = true
			for anim in ["idle", "walk", "cast", "damage", "death"]:
				for d in Actor.SPRITE_DIRS:
					var nm := "%s_%s" % [anim, d]
					if not it.sprite_frames.has_animation(nm) or it.sprite_frames.get_frame_count(nm) == 0:
						falhas.append(t + " sem " + nm)
		m.visual.tick(0.1, "S", "walk", 50.0)
		m._die(player)
		m.queue_free()
	print("MODELOS monstros=", ids.size(), " corpos diferentes=", corpos.size(), " falhas=", falhas.slice(0, 12))
	print("MODELOS OK" if falhas.is_empty() else "MODELOS FALHOU")


## Teste (--teste-continente-sul): dá para andar da cidade a todas as regiões, os monstros existem e a
## vegetação aparece em volta do jogador. --teste-versul leva até lá (foto).
func _teste_continente_sul() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var y0 := int(continente.get("y0", 0))
	if "--teste-versul" in _test_args():
		var alvo := Vector2(60, 230)
		for a in _test_args():
			if str(a).begins_with("--teste-sulx="):
				alvo.x = float(str(a).split("=")[1])
			if str(a).begins_with("--teste-suly="):
				alvo.y = float(str(a).split("=")[1])
		player.global_position = Iso.to_screen(_free_tile(alvo))
		player.camera.reset_smoothing()
		player.set_zoom(0.9)
		DayNight.force = 0.35
		return
	var livre := {}
	var ini := Vector2i(map.spawn)
	livre[ini] = true
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	var alcanca := {}
	var exemplo := {}
	for q in livre:
		if q.y >= y0:
			var nome := nome_regiao(Iso.to_screen(Vector2(q) + Vector2(0.5, 0.5)))
			if nome != "":
				alcanca[nome] = int(alcanca.get(nome, 0)) + 1
				exemplo[nome] = q
	var so_teleporte: Array = Ilhas.dados().ilhas.map(func(i): return str(i.nome))
	var faltam: Array = continente.zonas.filter(func(n): return n != "Mar" and not alcanca.has(n) and not so_teleporte.has(n))
	print("SUL mapa ", map.w, "x", map.h, " regioes alcançadas=", alcanca.size(), " faltam=", faltam)
	var nasc: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return Iso.to_grid(m.home).y >= y0)
	var presos: Array = nasc.filter(func(m): return not livre.has(Vector2i(Iso.to_grid(m.home))) and not so_teleporte.has(nome_regiao(m.home)))
	var chefes: Array = nasc.filter(func(m): return m.boss)
	var tipos := {}
	for m in nasc:
		tipos[m.mtype] = true
	print("SUL monstros=", nasc.size(), " tipos=", tipos.size(), " chefes=", chefes.map(func(m): return m.mtype), " sem caminho=", presos.size(), presos.slice(0, 8).map(func(m): return str(m.mtype) + str(Vector2i(Iso.to_grid(m.home)))))
	var total := get_tree().get_nodes_in_group("monsters").size()
	var nos0 := entities.get_child_count()
	player.global_position = Iso.to_screen(Vector2(exemplo.get("Floresta dos Goblins", Vector2i(100, 260))) + Vector2(0.5, 0.5))
	await get_tree().create_timer(4.0).timeout
	var montou: int = continente_decor.montados()
	player.global_position = Iso.to_screen(map.spawn)
	await get_tree().create_timer(2.0).timeout
	print("SUL vegetacao montada=", montou, " depois de voltar=", continente_decor.montados(), " monstros no jogo=", total, " nos=", nos0)
	var ok: bool = faltam.is_empty() and nasc.size() >= 120 and presos.size() <= 3 and chefes.size() >= 8 and montou > 50 and continente_decor.montados() < montou
	print("SUL OK" if ok else "SUL FALHOU")


## Teste (--teste-cidade): dá para andar do templo a todos os lugares e ninguém ficou dentro de
## parede. (Os portões são livres: o editor de mapa muda onde ficam.)
func _teste_cidade() -> void:
	await get_tree().create_timer(2.0).timeout
	var livre := {}
	var ini := Vector2i(map.spawn)
	livre[ini] = true
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	var ok := true
	var alvos := {"vila": VILA_CENTRO, "fazendas": Vector2(260.5, 384.5), "pier_a": Vector2(304.5, 279.5), "pier_b": Vector2(310.5, 277.5), "praca": CityData.praca() + Vector2(2, 2), "portao": Vector2(264.5, 374.5)}
	for id in predios:
		if not str(id).begins_with("vila_"):
			alvos[str(id)] = predios[id].npc_spot()
	for nome in alvos:
		if not livre.has(Vector2i(alvos[nome])):
			print("CIDADE sem caminho: ", nome, " ", alvos[nome])
			ok = false
	for n in get_tree().get_nodes_in_group("actors"):
		var gp := Iso.to_grid(n.global_position)
		if n is Npc and CIDADE.has_point(Vector2i(gp)) and not map.walkable_grid(gp):
			print("CIDADE preso: ", n.display_name, " ", gp)
			ok = false
	print("CIDADE casas y=", predios["casa_10"].og.y, " castelo y=", predios["salao"].og.y, " tiles alcançados=", livre.size())
	print("CIDADE OK" if ok else "CIDADE FALHOU")


## Teste (--teste-retorno): volta ao templo depois de 3 s; andar e levar golpe cancelam.
func _teste_retorno(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	var longe := Iso.to_screen(CAMPO_TESTE)
	var casa_antes := player.casa
	player.casa = ""
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = longe
	await get_tree().create_timer(0.3).timeout
	hud.ret_btn.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	var ok := player.ret_t > 0.0 and hud.ret_btn.text != "Voltar"
	print("RETORNO canalizando=", player.ret_t > 0.0, " botao=", hud.ret_btn.text)
	player.take_damage(5, "teste")
	print("RETORNO golpe cancela=", player.ret_t <= 0.0)
	ok = ok and player.ret_t <= 0.0
	player.retornar()
	await get_tree().create_timer(0.5).timeout
	player.target = player.global_position + Vector2(200, 0)
	await get_tree().create_timer(0.5).timeout
	print("RETORNO andar cancela=", player.ret_t <= 0.0)
	ok = ok and player.ret_t <= 0.0
	player.target = null
	await get_tree().create_timer(0.5).timeout
	player.retornar()
	await get_tree().create_timer(4.6).timeout
	var chegou := player.global_position.distance_to(player.spawn_pos) < 20.0
	print("RETORNO chegou ao templo=", chegou, " regiao=", nome_regiao(player.global_position))
	ok = ok and chegou
	player.casa = casa_antes
	print("RETORNO OK" if ok else "RETORNO FALHOU")


func _n_avisos() -> int:
	var n := 0
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			n += 1
	return n


func _txt_combate(pedaco: String) -> int:
	var n := 0
	for it in CombatText.items:
		if str(it.get("text", "")).find(pedaco) >= 0:
			n += 1
	return n


func _ativos_chefe(chefe: Monster) -> int:
	var n := 0
	for h in chefe.reservas:
		if is_instance_valid(h) and h.reserva_ativa and not h.dead and h.visible:
			n += 1
	return n


## Teste (--teste-fases): fases do chefe, círculos de aviso, ajudantes e a volta ao reaparecer.
func _teste_fases() -> void:
	var fases = load("res://scripts/game/boss_phases.gd")
	var erros: Array = []
	var boss: Monster = null
	var boneco: Monster = null
	var lider: Monster = null
	var elite: Monster = null
	var comum: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.boss and boss == null and not c.reservas.is_empty():
			boss = c
		elif c.mtype == "boneco" and boneco == null:
			boneco = c
		elif str(c.name).begins_with("Lider_") and lider == null:
			lider = c
		elif c.elite and elite == null:
			elite = c
		elif not c.boss and not c.reserva and not c.elite and c.mtype != "boneco" and comum == null:
			comum = c
	if boss == null:
		print("FASES FALHOU nao achei chefe")
		return
	player.immortal_t = 99999.0
	var posto := boss.global_position + Vector2(64, 18)
	if Actor.walkable.is_valid() and not Actor.walkable.call(posto):
		posto = boss.global_position + Vector2(-48, 28)
	player.global_position = posto
	player.camera.position_smoothing_enabled = false
	boss.foe = player
	var vida0: float = boss.max_hp
	if boss.fase != 1 or boss.hp < vida0 - 0.5:
		erros.append("nao comecou na fase 1")
	if boss.reservas.size() != 3:
		erros.append("reservas=%d" % boss.reservas.size())
	var tipos := ""
	for h in boss.reservas:
		tipos += str(h.mtype) + "/%d " % h.level
		if h.boss or h.reserva_ativa or h.visible or not h.dead or bool(h.info.get("chefe", false)) or bool(h.info.get("dummy", false)):
			erros.append("reserva ruim " + str(h.display_name))
		if h.level > boss.level + 1:
			erros.append("reserva forte %s nv %d" % [h.display_name, h.level])
	for extra in [boneco, lider, elite, comum]:
		if extra == null:
			continue
		var hp_extra: float = extra.hp
		extra.hp = extra.max_hp * 0.3
		fases.tick(extra, 1.0)
		if extra.boss or extra.fase != 1 or extra._ajudantes_chamados or not extra.reservas.is_empty():
			erros.append("fase em " + str(extra.display_name))
		extra.hp = hp_extra
	if boneco == null:
		erros.append("sem boneco")
	if lider == null:
		erros.append("sem lider")
	if comum == null:
		erros.append("sem comum")
	if float(fases.mult_andar(2)) <= 1.05 or float(fases.mult_golpe(2)) >= 0.95:
		erros.append("ritmo fase 2")
	if float(fases.mult_andar(3)) < float(fases.mult_andar(2)) or float(fases.mult_golpe(3)) > float(fases.mult_golpe(2)):
		erros.append("ritmo fase 3")
	var cor_terra: Color = fases.cor_de("terra")
	if cor_terra != Spellbook.ELEMENTS["terra"].cor:
		erros.append("cor do elemento")
	var avisos0 := _n_avisos()
	boss.hp = boss.max_hp * 0.60
	fases.tick(boss, 0.5)
	var fase2: int = boss.fase
	var avisos2 := _n_avisos() - avisos0
	var furioso := _txt_combate("furioso")
	var perto := 0
	var cor_ok := false
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		var r: float = float(c.raio)
		var d: float = float(c.dur)
		if r < 1.0 or r > 2.2 or d < 1.0 or d > 1.4:
			erros.append("aviso medida")
		if c.global_position.distance_to(player.global_position) < 8.0:
			perto += 1
		if not c.so_visual and c.cor.r > 0.7 and c.cor.g < 0.35:
			cor_ok = true
	if fase2 != 2:
		erros.append("fase2=%d pct=%d" % [fase2, int(fases.pct(boss.hp, boss.max_hp))])
	if avisos2 != 1:
		erros.append("circulos2=%d" % avisos2)
	if perto < 1:
		erros.append("circulo longe do jogador")
	if not cor_ok:
		erros.append("circulo sem cor")
	if furioso < 1:
		erros.append("sem anuncio furioso")
	var big := false
	for it in CombatText.items:
		if str(it.get("text", "")).find("furioso") >= 0 and bool(it.get("big", false)):
			big = true
	if not big:
		erros.append("anuncio pequeno")
	boss.hp = boss.max_hp * 0.30
	fases.tick(boss, 0.5)
	var fase3: int = boss.fase
	var avisos3 := _n_avisos() - avisos0 - avisos2
	var ativos := _ativos_chefe(boss)
	var espera := 2 + (boss.idx % 2)
	if fase3 != 3:
		erros.append("fase3=%d pct=%d" % [fase3, int(fases.pct(boss.hp, boss.max_hp))])
	if avisos3 != 3:
		erros.append("circulos3=%d" % avisos3)
	if ativos != espera:
		erros.append("ajudantes=%d espera=%d" % [ativos, espera])
	if _txt_combate("reforços") < 1:
		erros.append("sem anuncio de reforcos")
	var guardados := 0
	for h in boss.reservas:
		if h.dead or not h.visible:
			guardados += 1
	if guardados != 3 - espera:
		erros.append("reserva parada=%d" % guardados)
	var imune0 := _txt_combate("imune")
	var centro = null
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion() and not c.so_visual and c.global_position.distance_to(player.global_position) < 8.0:
			centro = c
			break
	if centro == null:
		erros.append("sem circulo para estourar")
	else:
		centro._process(2.0)
		if _txt_combate("imune") <= imune0:
			erros.append("estouro nao feriu seguro=%s" % Rules.is_safe(player.global_position))
	var imune1 := _txt_combate("imune")
	fases.avisos_rede(entities, {"x": [player.global_position.x + 30.0], "y": [player.global_position.y], "el": "terra"})
	var visual = null
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion() and c.so_visual:
			visual = c
			break
	if visual == null or visual.cor != Spellbook.ELEMENTS["terra"].cor:
		erros.append("convidado nao viu o aviso")
	else:
		visual._process(2.0)
		if _txt_combate("imune") != imune1:
			erros.append("aviso do convidado deu dano")
	boss.hp = 0.0
	boss._die(player)
	if boss.fase != 1 or _ativos_chefe(boss) != 0:
		erros.append("morte nao zerou fase=%d ativos=%d" % [boss.fase, _ativos_chefe(boss)])
	for h in boss.reservas:
		h._respawn = 0.0
		h._physics_inner(5.0)
		if not h.dead or h.visible or h.reserva_ativa:
			erros.append("ajudante renasceu sozinho " + str(h.display_name))
	boss._respawn = 0.05
	boss._physics_inner(0.1)
	if boss.dead or boss.fase != 1 or boss.hp < boss.max_hp - 0.5 or _ativos_chefe(boss) != 0:
		erros.append("reapareceu fase=%d morto=%s vida=%d ativos=%d" % [boss.fase, boss.dead, int(boss.hp), _ativos_chefe(boss)])
	player.global_position = boss.global_position + Vector2(64, 18)
	boss.foe = player
	CombatText.items.clear()
	boss.hp = boss.max_hp * 0.30
	fases.tick(boss, 0.5)
	if boss.fase != 3 or _ativos_chefe(boss) != espera or _txt_combate("furioso") < 1:
		erros.append("segunda luta fase=%d ativos=%d furioso=%d" % [boss.fase, _ativos_chefe(boss), _txt_combate("furioso")])
	print("FASES chefe=%s nv=%d fase2=%d circulos2=%d fase3=%d ajudantes=%d/%d tipos=%s renasce_fase=%d" % [boss.display_name, boss.level, fase2, avisos2, fase3, ativos, espera, tipos.strip_edges(), 1 if not boss.dead else -1])
	if erros.is_empty():
		print("FASES OK")
	else:
		print("FASES FALHOU ", ", ".join(erros))


## Só para testes automáticos (godot ... -- --teste-combate): leva o jogador até
## monstros, mira e ataca sozinho, e escreve o resultado no console.
func _teste_combate() -> void:
	await get_tree().create_timer(0.3).timeout
	var mons := get_tree().get_nodes_in_group("monsters")
	print("TESTE monstros=", mons.size())
	var m: Monster = null
	for c in mons:
		if c.mtype == "esqueleto" or c.mtype == "carnical":
			m = c
			break
	if m == null:
		return
	player.global_position = m.home + Vector2(120, 40)
	# nível alto só no teste, para lançar todas as magias
	player.level = 12
	player._recalc()
	player.mp = player.max_mp
	for i in 30:
		await get_tree().create_timer(0.25).timeout
		if not player._alive_foe():
			player.target_nearest()
		if i % 4 == 0:
			player.mp = player.max_mp
			player.cast_slot((i / 4) % 8)
	print("TESTE nivel=", player.level, " xp=", player.xp, " ouro=", player.gold, " vida=", int(player.hp), " alvo_vivo=", player._alive_foe())


func _teste_boneco() -> void:
	await get_tree().create_timer(0.3).timeout
	var dm: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "boneco":
			dm = c
			break
	player.global_position = dm.home + Vector2(130, 30)
	player.foe = dm
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if i % 6 == 0:
			player.mp = player.max_mp
			player.cast_slot(0)
	print("TESTE boneco vida=", dm.hp, "/", dm.max_hp, " morto=", dm.dead, " habilidades=", player.skills, " vida_jogador=", int(player.hp))


## Ponto (em tiles) do morador de um prédio da cidade.
func _spot(id: String) -> Vector2:
	var b: Building = predios.get(id)
	return b.npc_spot() if b else map.spawn


## Dá conversa a moradores e guardas (data/falas.json, pelo nome).
func _dar_falas(n: Npc) -> void:
	if _falas_db.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/falas.json"))
		_falas_db = d if d is Dictionary else {"_": []}
	var f = _falas_db.get(n.display_name)
	if f is Array:
		n.falas = f
		n.role = "morador"
		n.add_to_group("npcs")


func _corpo_npc(modelo: String) -> String:
	return "res://assets/npcs/%s/sprites.json" % modelo
