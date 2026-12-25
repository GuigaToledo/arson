extends RefCounted
## Teste (--teste-ceifador): Ceifador (game/ceifador.gd) e as regras de todas as invocações: velocidade do dono, alvos,
## almas com 50% a 100% da força e sumiço com ele. Com janela e --saida=<pasta>, fotografa. Imprime "CEIFADOR ok".


## Personagem pronto e campo limpo num lugar aberto, para os testes das invocações. Devolve o mestre do jogo, ou null.
static func preparar(ilha):
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 1.0e9
	while p.dead:                          # morreu ao entrar, antes da proteção: renasce na vila primeiro
		print("TESTE esperando o personagem renascer")
		await tree.create_timer(0.5).timeout
	p.immortal_t = 1.0e9
	p.debuffs.clear()
	p.level = 60
	p._recalc()
	for k in Settings.auto:                # só na memória: o personagem do teste não luta sozinho
		if Settings.auto[k] is bool:
			Settings.auto[k] = k == "summon_agressivo"
	for sm in p.summons.values():
		sm.queue_free()
	p.summons.clear()
	p.invis = true
	var gm = preload("res://scripts/gm/game_master.gd").new() if GameMaster.inst == null else GameMaster.inst
	gm.p = p
	for m in tree.get_nodes_in_group("monsters"):
		m.queue_free()
	# campo de testes, no canto do mapa. Com --solo=x,y (em passos), outro ponto dele
	var onde := WorldMap.CAMPO_MEIO
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--solo="):
			var xy := str(a).split("=")[1].split(",")
			onde = Vector2(float(xy[0]), float(xy[1]))
	p.global_position = Iso.to_screen(onde)
	await tree.create_timer(1.0).timeout
	var ficou: bool = p.global_position.distance_to(Iso.to_screen(onde)) < 60.0
	if not ficou:
		print("TESTE FALHOU: o personagem não ficou no campo de testes")
		tree.quit()
		return null
	return gm


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	var gm = await preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var falhas := []
	var foto := func(nome: String):
		if saida != "":
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)
	p.camera.reset_smoothing()
	if saida != "":
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	await tree.create_timer(1.0).timeout
	gm.invocar_ceifador(1)
	var c = gm.ceifador
	await tree.create_timer(1.0).timeout
	await foto.call("0_chega")
	# velocidade: andando, correndo e lento
	for q in [[false, false], [true, false], [true, true]]:
		p.run_toggle = q[0]
		if q[1]:
			p.debuffs["lento"] = {"t": 9.0}
		c._igualar_velocidade()
		var quer: float = (p.run_speed if q[0] else p.walk_speed) * (0.55 if q[1] else 1.0)
		if absf(c.run_speed - quer) > 0.1:
			falhas.append("velocidade %s: %.1f, dono %.1f" % [q, c.run_speed, quer])
	p.debuffs.erase("lento")
	p.run_toggle = true
	if Monster.level_of(c) != p.level:
		falhas.append("nível %d, dono %d" % [Monster.level_of(c), p.level])
	# colheita: monstros fracos de vida cercam o Ceifador
	var tipos := ["orc", "goblin", "troll_jovem", "esqueleto_guerreiro"]
	var ini := Time.get_ticks_msec()
	var n := 0
	var viu_corte := false
	while c.almas.size() < 9 and Time.get_ticks_msec() - ini < 22000:
		if tree.get_nodes_in_group("monsters").filter(func(m): return not m.dead).size() < 3:
			gm.invocar(tipos[n % 4], 2, 20, 4.0, 0.2, 1.0, "agressiva", 2.0)
			n += 1
		await tree.create_timer(0.1).timeout
		if c._ceifa_t > 0.42 and not viu_corte:
			viu_corte = true
			await foto.call("1_corte")
			await tree.create_timer(0.7).timeout
			await foto.call("2_alma")
	if c.almas.size() < 9:
		var vv: Array = tree.get_nodes_in_group("monsters").filter(func(m): return not m.dead)
		print("CEIFADOR colheu %d; monstros vivos %d %s; alvo %s; tela %s; ele %s dono %s; seguro %s" % [c.almas.size(), vv.size(), vv.map(func(m): return [m.mtype, int(m.hp), snappedf(Rules.gdist(m.global_position, c.global_position), 0.1)]), c.foe, CharacterVisual.view_rect, c.global_position, p.global_position, Rules.is_safe(p.global_position)])
		falhas.append("só %d almas em 22 s" % c.almas.size())
	if c.almas.is_empty():
		print("CEIFADOR FALHOU " + str(falhas))
		tree.quit()
		return
	c.almas = c.almas.slice(0, 9)
	while c.almas.size() < 9:
		c.almas.append(c.almas[0].duplicate())
	c._a_caminho = 0
	c._soltando = true
	c.almas.append(c.almas[0].duplicate())
	for m in tree.get_nodes_in_group("monsters"):
		m.queue_free()
	await tree.create_timer(1.2).timeout
	await foto.call("3_cheia")
	c._soltando = false
	for i in 6:
		await tree.create_timer([0.85, 0.35, 0.5, 0.6, 0.6, 2.2][i]).timeout
		await foto.call("4_solta%d" % i)
	var vivos: Array = c.aliados.filter(func(a): return is_instance_valid(a) and not a.dead)
	if vivos.size() != 10:
		falhas.append("nasceram %d de 10" % vivos.size())
	# força: metade no nível 1, tudo no 12
	var a0 = vivos[-1]
	for nv in [1, 12]:
		c.nivel_magia = nv
		a0._recalc()
		var f := 0.5 if nv == 1 else 1.0
		if absf(a0.max_hp - a0.dados.vida * f) > 0.6 or absf(a0.power() - c.ataque_comum() * a0.dados.jeito * f) > 0.1 or absf(a0.hp - a0.max_hp) > 0.6:
			falhas.append("força no nível %d: vida %.0f de %.0f, ataque %.1f de %.1f" % [nv, a0.max_hp, a0.dados.vida, a0.power(), c.ataque_comum() * a0.dados.jeito])
	print("CEIFADOR ataque: Ceifador %.0f, invocação comum %.0f, almas %s" % [c.power(), Summon.make(p, [p.elem_a()], false).power(), vivos.map(func(a): return int(a.power()))])
	# Gole de Sangue: cura ele e as almas, não o jogador
	c._recalc()
	c.hp = c.max_hp * 0.4
	for q in vivos:
		q.hp = q.max_hp * 0.4
	p.hp = p.max_hp * 0.5
	var hp_p: float = p.hp
	c._gole_t = 0.0
	c._soltando = false
	await tree.create_timer(2.2).timeout
	await foto.call("5_gole")
	var curou: int = vivos.filter(func(q): return is_instance_valid(q) and q.hp > q.max_hp * 0.6).size()
	print("CEIFADOR gole: ele %.2f, almas curadas %d de %d, jogador %+.0f" % [c.hp / c.max_hp, curou, vivos.size(), p.hp - hp_p])
	if c.hp < c.max_hp * 0.6 or curou != vivos.size():
		falhas.append("o gole não curou ele e as almas")
	if p.hp - hp_p > p.max_hp * 0.2:
		falhas.append("o gole curou o jogador")
	# lanterna cheia: alma mais forte entra no lugar da mais fraca
	var guardadas: Array = c.almas
	c.almas = []
	for q in mini(c.LANTERNA, c.cabem()):
		c.almas.append({"nivel": 10 + q})
	c._soltando = true
	c._guardar({"nivel": 99})
	c._guardar({"nivel": 5})
	var ns: Array = c.almas.map(func(d): return d.nivel)
	if ns.has(10) or ns.has(5) or not ns.has(99):
		falhas.append("a lanterna não ficou com as mais fortes: %s" % [ns])
	c.almas = guardadas
	c._soltando = false
	# sem monstros: ficam em volta do Ceifador
	await tree.create_timer(1.0).timeout
	for a in vivos:
		if a.foe != null or Rules.gdist(a.global_position, c.global_position) > 9.0:
			falhas.append("%s longe do Ceifador (%.1f)" % [a.display_name, Rules.gdist(a.global_position, c.global_position)])
	p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN      # luta e desempenho: como o jogador joga
	# duas invocações do jogador ao lado, para a regra delas
	for el in ["fogo", "gelo"]:
		var s := Summon.make(p, [el], false)
		s.position = p.global_position + Vector2(40, 10)
		p.get_parent().add_child(s)
		p.summons[el] = s
	var turma: Array = [c] + p.summons.values()
	# cinco monstros: cada invocação do jogador num diferente; as dez almas, duas em cada
	gm.invocar("orc", 5, 60, 900000.0, 0.01, 1.0, "agressiva", 4.0)
	await tree.create_timer(1.2).timeout
	var bichos: Array = tree.get_nodes_in_group("monsters").filter(func(m): return not m.dead)
	var alvos := {}
	for s in turma:
		alvos[s.foe] = true
	if alvos.size() != 3 or alvos.has(null):
		falhas.append("invocações do jogador em %d alvos de 3" % alvos.size())
	var conta := {}
	for a in vivos:
		conta[a.foe] = int(conta.get(a.foe, 0)) + 1
	if conta.size() != 5 or conta.values().max() > 2:
		falhas.append("almas repartidas %s em %d monstros" % [conta.values(), bichos.size()])
	await foto.call("5_luta")
	# um monstro só: todos nele
	for i in range(1, bichos.size()):
		bichos[i].queue_free()
	await tree.create_timer(1.0).timeout
	for s in turma + vivos:
		if s.foe != bichos[0]:
			falhas.append("%s não ataca o único monstro" % s.display_name)
	await tree.create_timer(1.0).timeout
	await foto.call("6_um")
	var q0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_usec()
	await tree.create_timer(3.0).timeout
	print("CEIFADOR quadros por segundo com 13 aliados: %.0f" % ((Engine.get_frames_drawn() - q0) * 1.0e6 / (Time.get_ticks_usec() - t0)))
	# ele cai: as almas somem
	c.take_damage(99999999, null)
	c.take_damage(99999999, null)
	await tree.create_timer(1.2).timeout
	for a in vivos:
		if is_instance_valid(a) and not a.is_queued_for_deletion():
			falhas.append("alma ficou depois do Ceifador")
			break
	print("CEIFADOR ok" if falhas.is_empty() else "CEIFADOR FALHOU " + str(falhas))
	tree.quit()
