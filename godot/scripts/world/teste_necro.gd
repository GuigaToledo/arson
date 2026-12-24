extends RefCounted
## Teste (--teste-necro): o Necromancer criado do zero, no campo de testes, com o zoom mais longe. Confere o que abre em
## cada nível, o Chamado do Abismo completo, Levantar os Mortos (limite e vagas de chefe), dispensar e o automático.
## Com janela e --saida=<pasta>, fotografa e mede o desempenho. Imprime "NECRO ok" ou o que falhou.

const N := preload("res://scripts/game/necromante.gd")


static func _corpo(ilha, tipo: String, onde: Vector2) -> Monster:
	var m: Monster = GameMaster.inst.invocar(tipo, 1, 1, 0.0, 1.0, 1.0, "Padrão", 2.0)[0]
	m.global_position = onde
	m._die(null)
	m.nocaute_t = 0.0
	m.visible = true
	return m


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	Chars.create(4, str(Pilares.VOCACOES.necromancer.kit), "Teste Necro", "necromancer")
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.photo_mode = true
	p.mago_real = true
	p.immortal_t = 1.0e9
	while p.dead:
		await tree.create_timer(0.5).timeout
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	var falhas := []
	print("NECRO classe=", p.vocacao, " barra=", p.bar.filter(func(x): return x != ""), " saque=", p.conjuntos_da_classe())
	if p.vocacao != "necromancer" or not p.bar.has(N.CHAMADO):
		falhas.append("não nasceu Necromancer")
	for par in [[1, 0, 0], [4, 1, 0], [10, 1, 1], [29, 1, 1], [30, 1, 2], [190, 4, 10], [230, 5, 12], [400, 5, 12]]:
		p.level = par[0]
		if p.spell_up(N.MORTOS) != par[1] or p.spell_up(N.CHAMADO) != par[2]:
			falhas.append("nível %d: mortos %d chamado %d" % [par[0], p.spell_up(N.MORTOS), p.spell_up(N.CHAMADO)])
	if p.spell_unlocked("fogo:3") or p.spell_unlocked("natureza:5") or p.spell_unlocked("fogo:1") or p.spell_unlocked("luz:1") or not p.spell_unlocked(N.OSSO) or not p.spell_unlocked(N.GOLE):
		falhas.append("magias de outra classe")
	p.vocacao = "arcanista"
	if p.spell_unlocked(N.CHAMADO):
		falhas.append("Arcanista com o Chamado")
	p.vocacao = ""
	if p.spell_unlocked(N.MORTOS):
		falhas.append("Mago antigo com Levantar")
	p.vocacao = "necromancer"
	falhas.append_array(_barra(p))
	if "--so-barra" in OS.get_cmdline_user_args():
		print("NECRO ok" if falhas.is_empty() else "NECRO FALHOU " + str(falhas))
		tree.quit()
		return
	if "--so-magias" in OS.get_cmdline_user_args():
		await _magias(ilha, p, saida)
		return
	p.level = 400
	# espiral: 4 magias, 12 invocações, 29 em breve, nenhuma emprestada, 2 primordiais e o Cataclismo; nada "em breve" abre
	var ge := GrimorioEspiral.new()
	ge.player = p
	ge.size = Vector2(1200, 700)
	ge._layout()
	for q in ["n:4", "i:12", "b:29", "e:0", "p:2", "k:1"]:
		var tem: int = ge._nos.filter(func(x): return str(x.k) == q.get_slice(":", 0)).size()
		if tem != int(q.get_slice(":", 1)):
			falhas.append("espiral: %d de %s" % [tem, q])
	if ge._nos.any(func(x): return bool(x.ok) != (str(x.k) != "b")) and p.level == 400 and p.mago_real:
		falhas.append("espiral: runa aberta errada")
	ge.free()
	if "--so-espiral" in OS.get_cmdline_user_args():
		await _telas(ilha, p, saida)
		print("NECRO ok" if falhas.is_empty() else "NECRO FALHOU " + str(falhas))
		tree.quit()
		return
	p.level = 230
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	if p.camera:
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
		p.camera.reset_smoothing()
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 30.0:
			m.queue_free()
	await tree.create_timer(1.0).timeout
	var foto := func(nome: String) -> void:
		if saida != "":
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)
	p.mp = 1.0e6
	p.max_mp = 1.0e6
	p.cast_spell(N.CHAMADO)
	for i in 5:
		await tree.create_timer(1.0).timeout
		foto.call("chamado%d" % i)
	print("NECRO de pé: ", p.summons.keys(), " rede=", p.summons_state().size())
	if p.summons.size() != 10 or not N._faltam(p).is_empty():
		falhas.append("chamado trouxe %d de 10" % p.summons.size())
	if p.summons.has("rei") and p.summons.rei.nivel_magia != 12:
		falhas.append("Rei no nível %d" % p.summons.rei.nivel_magia)
	var fraca: Array = p.summons.values().filter(func(s): return s.max_hp < 50.0 or s.power() <= 1.0)
	if not fraca.is_empty():
		falhas.append("invocação sem força")
	# mortos: 12 corpos comuns e 3 chefes, para 10 vagas comuns e 2 de chefe
	var tipos: Array = Monster.TYPES.keys().filter(func(t): return str(Monster.TYPES[t].get("sprite", "")).ends_with(".json") and not Monster.TYPES[t].get("dummy", false))
	var chefes: Array = tipos.filter(func(t): return bool(Monster.TYPES[t].get("chefe", false))).slice(0, 3)
	var comuns: Array = tipos.filter(func(t): return not bool(Monster.TYPES[t].get("chefe", false)))
	for i in 12:
		_corpo(ilha, comuns[i % comuns.size()], p.global_position + Vector2.from_angle(TAU * i / 12.0) * Vector2(260, 140))
	for i in 3:
		_corpo(ilha, chefes[i], p.global_position + Vector2(-200 + 200 * i, -100))
	await tree.create_timer(0.6).timeout
	foto.call("corpos")
	p.cds.clear()
	p.cast_spell(N.MORTOS)
	print("NECRO subindo: ", p._subindo)
	for i in 6:
		await tree.create_timer(1.2).timeout
		foto.call("mortos%d" % i)
		if i == 0:            # cada uso ergue até 10 corpos: o segundo completa os comuns
			p.cds.clear()
			p.cast_spell(N.MORTOS)
	var v: Array = N._de_pe(p)
	var bs := v.filter(func(a): return a.boss).size()
	print("NECRO mortos de pé: comuns=", v.size() - bs, " chefes=", bs, " subindo=", p._subindo)
	if v.size() - bs + N._almas(p) != 10 or bs > 2 or bs < 1:
		falhas.append("mortos: %d comuns e %d chefes" % [v.size() - bs, bs])
	# todos juntos em combate
	for i in 8:
		var m: Monster = GameMaster.inst.invocar(comuns[i], 1, 200, 5.0e7, 0.0, 1.0, "Padrão", 3.0)[0]
		m.global_position = p.global_position + Vector2.from_angle(TAU * i / 8.0) * Vector2(330, 170)
	await tree.create_timer(2.0).timeout
	var q0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_usec()
	var pior := 0.0
	while Time.get_ticks_usec() - t0 < 8000000:
		var a := Time.get_ticks_usec()
		await tree.process_frame
		pior = maxf(pior, (Time.get_ticks_usec() - a) / 1000.0)
	print("NECRO fps com %d aliados em combate: %.0f, pior quadro %.0f ms" % [tree.get_nodes_in_group("summons").size(), (Engine.get_frames_drawn() - q0) / 8.0, pior])
	foto.call("combate")
	# automático repõe quem caiu; de novo com todos de pé, dispensa
	p.summons.agua._die()
	await tree.create_timer(0.2).timeout
	p.cds.clear()
	p._auto_summon()
	await tree.create_timer(1.0).timeout
	if not N._vivo(p.summons.get("agua")):
		falhas.append("o automático não repôs a Água")
	p.cds.clear()
	p.cast_spell(N.CHAMADO)
	await tree.create_timer(0.5).timeout
	if not p.summons.is_empty():
		falhas.append("não dispensou")
	if saida != "":
		await _telas(ilha, p, saida)
	print("NECRO ok" if falhas.is_empty() else "NECRO FALHOU " + str(falhas))
	tree.quit()


## Fotos da espiral do Necromancer e da escolha de classe.
static func _telas(ilha, p: Player, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	var foto := func(nome: String) -> void:
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)
	p.level = 130
	var g := GrimorioEspiral.new()
	g.player = p
	var cl := CanvasLayer.new()
	cl.layer = 100
	ilha.add_child(cl)
	cl.add_child(g)
	g.size = Vector2(1200, 700)
	await tree.create_timer(0.4).timeout
	for k in g._nos.size():
		if str(g._nos[k].id) == N.CHAMADO:
			g._sel = k
			g._sel_id = N.CHAMADO
	await tree.create_timer(0.4).timeout
	foto.call("grimorio")
	for k in g._nos.size():
		if str(g._nos[k].id) == "necro:inv12":
			g._sel = k
	await tree.create_timer(0.3).timeout
	foto.call("grimorio2")
	cl.queue_free()
	var ts := TitleScreen.new()
	ilha.add_child(ts)
	ts.setup()
	ts._show_create(4)
	ts._select("necromancer")
	await tree.create_timer(3.0).timeout
	foto.call("criar")


## Toda magia que abre entra no primeiro espaço vazio, uma vez só; barras antigas trocam Fogo e Luz pelas magias dele.
static func _barra(p: Player) -> Array:
	var falhas := []
	var guarda := [p.vocacao, p.classe, p.level, p.bar.duplicate(), p.barra_vistas.duplicate(), p.mago_real]
	for voc in ["arcanista", "druida", "necromancer"]:
		p.vocacao = voc
		p.classe = str(Pilares.VOCACOES[voc].kit)
		p.bar = []
		p.barra_vistas = {}
		p.level = 1
		p.mago_real = false
		p.novas_na_barra()
		if p.bar.filter(func(x): return x != "").size() != 2 or p.bar.size() != Player.BARRA:
			falhas.append("%s nível 1: %s" % [voc, p.bar])
		p.bar[2] = "x"                   # casa ocupada: a nova vai para a seguinte
		p.level = 4
		p.novas_na_barra()
		var nova := str(p.Progressao.ORDEM[voc][2])
		if str(p.bar[3]) != nova:
			falhas.append("%s nível 4: %s" % [voc, p.bar])
		p.bar[3] = ""                    # tirada pelo jogador: não volta
		p.novas_na_barra()
		if p.bar.has(nova):
			falhas.append("%s: a magia tirada voltou" % voc)
		p.level = 248
		p.novas_na_barra()
		print("NECRO barra ", voc, " no 248: ", p.bar)
		var repetidas: Array = p.bar.filter(func(x): return x != "" and p.bar.count(x) > 1)
		if not repetidas.is_empty() or (voc != "necromancer" and p.bar.has("")):
			falhas.append("%s nível 248: %s" % [voc, p.bar])
		p.bar[5] = ""
		p.level = 250
		p.mago_real = true
		p.novas_na_barra()
		if str(p.bar[5]) != str(p.Progressao.PRIMS[voc][0]) and voc != "necromancer":
			falhas.append("%s promoção: %s" % [voc, p.bar])
	p.vocacao = guarda[0]
	p.classe = guarda[1]
	p.level = guarda[2]
	p.bar = guarda[3]
	p.barra_vistas = guarda[4]
	p.mago_real = guarda[5]
	# personagem salvo na versão anterior
	p.bar = ["necro:mortos", "fogo:1", "", "luz:1"]
	while p.bar.size() < Player.BARRA:
		p.bar.append("")
	p.save()
	p.reload()
	print("NECRO barra antiga vira ", p.bar.slice(0, 5))
	if p.bar.slice(0, 5) != ["necro:mortos", N.OSSO, "", N.GOLE, ""]:
		falhas.append("barra antiga: %s" % str(p.bar))
	p.bar = guarda[3]
	p.photo_mode = true
	p.immortal_t = 1.0e9
	p.mago_real = true
	return falhas


## Lança de Osso nas 8 direções, golpe básico e Gole de Sangue com e sem inimigo, no zoom mais longe.
static func _magias(ilha, p: Player, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	p.level = 30
	p._recalc()
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	p.camera.position_smoothing_enabled = false
	p.camera.reset_smoothing()
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 30.0:
			m.queue_free()
	p.immortal_t = 0.0                # a luz da Ascensão esconderia o personagem
	p.max_mp = 1.0e6
	p.mp = 1.0e6
	p._atk_cd = 1.0e9
	await tree.create_timer(1.0).timeout
	var tira := func(nome: String, t0: int, tempos: Array) -> void:
		var z: float = p.camera.zoom.x
		for i in tempos.size():
			while Time.get_ticks_msec() - t0 < int(tempos[i]):
				await tree.process_frame
			await RenderingServer.frame_post_draw
			var img: Image = tree.root.get_texture().get_image()
			var c := Vector2(img.get_size()) * 0.5
			img.get_region(Rect2i(Vector2i(c - Vector2(330, 230)), Vector2i(660, 420))).save_png("%s/%s_%d.png" % [saida, nome, i])
	for i in 9:
		var d := Vector2.from_angle(TAU * i / 8.0) * Vector2(1.0, 0.5) * 300.0
		var m: Monster = GameMaster.inst.invocar("esqueleto" if Monster.TYPES.has("esqueleto") else str(Monster.TYPES.keys()[0]), 1, 30, 5.0e4, 0.0, 1.0, "Padrão", 1.0)[0]
		m.global_position = p.global_position + d
		m.set_physics_process(false)
		p.foe = m
		p.cds.clear()
		await tree.create_timer(0.7).timeout
		var hp0: float = m.hp
		var t0 := Time.get_ticks_msec()
		if i < 8:
			p.cast_spell(N.OSSO)
			await tira.call("osso%d" % i, t0, [90, 260, 520, 720])
		else:
			p._atk_cd = 0.0
			p._action_time = 0.0
			p._auto_attack(0.0)
			p._atk_cd = 1.0e9
			await tira.call("basico", t0, [90, 220, 450, 600])
		await tree.create_timer(0.3).timeout
		print("NECRO golpe ", i, " tirou ", hp0 - m.hp, " virado ", p.facing)
		if i == 8:
			for vez in 2:
				p.hp = p.max_hp * 0.3
				var h0: float = p.hp
				p.cds.clear()
				t0 = Time.get_ticks_msec()
				p.cast_spell(N.GOLE)
				await tira.call("gole%d" % vez, t0, [200, 450, 800, 1250])
				print("NECRO gole curou ", p.hp - h0)
				if vez == 0:
					m.global_position += Vector2(5000, 0)
				p.foe = null
				await tree.create_timer(1.2).timeout
		m.queue_free()
	print("NECRO magias fim")
	tree.quit()
