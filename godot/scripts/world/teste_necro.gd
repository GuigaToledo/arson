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
	if "--so-novas" in OS.get_cmdline_user_args():
		await _novas(ilha, p, saida, falhas)
		return
	p.level = 400
	# espiral: 34 magias (com a montaria), 12 invocações, nada em breve, nenhuma emprestada, 7 primordiais e o Cataclismo; nada "em breve" abre
	var ge := GrimorioEspiral.new()
	ge.player = p
	ge.size = Vector2(1200, 700)
	ge._layout()
	for q in ["n:34", "i:12", "b:0", "e:0", "p:11", "k:1"]:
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
	print("NECRO de pé: ", p.summons.keys(), " rede=", load("res://scripts/net/aliados_rede.gd").meus(p).size())
	if p.summons.size() != 2 or not N._faltam(p).is_empty():
		falhas.append("chamado trouxe %d de 2" % p.summons.size())
	if p.summons.has("rei") and p.summons.rei.nivel_magia != 12:
		falhas.append("Rei no nível %d" % p.summons.rei.nivel_magia)
	var fraca: Array = p.summons.values().filter(func(s): return s.max_hp < 50.0 or s.power() <= 1.0)
	if not fraca.is_empty():
		falhas.append("invocação sem força")
	# mortos: 24 corpos comuns e 3 chefes, para 18 vagas comuns e 2 de chefe
	var tipos: Array = Monster.TYPES.keys().filter(func(t): return str(Monster.TYPES[t].get("sprite", "")).ends_with(".json") and not Monster.TYPES[t].get("dummy", false))
	var chefes: Array = tipos.filter(func(t): return bool(Monster.TYPES[t].get("chefe", false))).slice(0, 3)
	var comuns: Array = tipos.filter(func(t): return not bool(Monster.TYPES[t].get("chefe", false)))
	for i in 24:
		_corpo(ilha, comuns[i % comuns.size()], p.global_position + Vector2.from_angle(TAU * i / 24.0) * Vector2(260, 140))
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
	if v.size() - bs + N._almas(p).size() != N.comuns(p) or N.comuns(p) != 18 or bs > 2 or bs < 1:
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
	p.summons.rei._die()
	await tree.create_timer(0.2).timeout
	p.cds.clear()
	p._auto_summon()
	await tree.create_timer(1.0).timeout
	if N._vivo(p.summons.get("rei")):
		falhas.append("o Rei voltou antes dos 10 segundos")
	await tree.create_timer(9.6).timeout
	p.cds.clear()
	p._auto_summon()
	await tree.create_timer(1.0).timeout
	if not N._vivo(p.summons.get("rei")):
		falhas.append("o automático não repôs o Rei")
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


static func _morto(ilha, p: Player, tipo: String, nivel: int, i: int) -> Monster:
	var m: Monster = GameMaster.inst.invocar(tipo, 1, nivel, 0.0, 1.0, 1.0, "Padrão", 2.0)[0]
	m.global_position = p.global_position + Vector2.from_angle(TAU * i / 12.0) * Vector2(230, 120)
	m.gm_unico = false      # o corpo do painel do mestre some em 4 s; este espera
	m._die(null)
	m.nocaute_t = 0.0
	m.visible = true
	return m


## O grupo fica com os de maior nível: mortos levantados, almas do Ceifador, chefes e o possuído do Rei.
static func _grupo(ilha, p: Player, confere: Callable, limpa: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	p.level = 230
	p.immortal_t = 1.0e9
	var niveis := func(l: Array) -> Array:
		var r: Array = l.filter(N._vivo).map(func(a): return a.nivel)
		r.sort()
		return r
	var erguer := func() -> void:
		for i in 4:
			p.cds.clear()
			p._action_time = 0.0
			N._levantar(p)
			while not p._subindo[0].is_empty() or not p._subindo[1].is_empty():
				await tree.create_timer(0.2).timeout
			await tree.create_timer(0.2).timeout
			if N._corpos(p).filter(func(m): return N.cabe(p, m.level, int(m.boss))).is_empty():
				break
	for i in 18:
		_morto(ilha, p, "goblin", 20 + i, i)
	await erguer.call()
	confere.call(niveis.call(p.sombras) == range(20, 38), "dezoito goblins de pé: %s" % [niveis.call(p.sombras)])
	var fraco: Monster = _morto(ilha, p, "goblin", 10, 0)
	for i in 3:
		_morto(ilha, p, "goblin", 100 + i, i + 1)
	await erguer.call()
	confere.call(niveis.call(p.sombras) == range(23, 38) + [100, 101, 102], "os três fortes tomam o lugar dos três fracos: %s" % [niveis.call(p.sombras)])
	confere.call(not fraco.has_meta("levantado") and not N._levantar(p), "corpo mais fraco fica no chão")
	# cova que sumiu no meio (troca de mapa): a vaga presa solta sozinha
	p._subindo[0] = range(18).map(func(_i): return 500)
	p._subiu_ms = Time.get_ticks_msec()
	var presa: bool = N.cabe(p, 150, 0)
	p._subiu_ms = Time.get_ticks_msec() - 13000
	confere.call(not presa and N.cabe(p, 150, 0) and p._subindo[0].is_empty(), "vaga presa por uma cova perdida solta em 12 s")
	var MV = load("res://scripts/game/morto_vivo.gd")
	var acima: Monster = _morto(ilha, p, "goblin", 238, 5)
	var longe: Monster = _morto(ilha, p, "goblin", 245, 6)
	confere.call(MV.pode(p, acima, 8.0) and not MV.pode(p, longe, 8.0), "corpo até 10 níveis acima do dono sobe; mais que isso não")
	acima.queue_free()
	longe.queue_free()
	var forte = p.sombras.filter(func(a): return a.nivel == 102)[0]
	var mole = p.sombras.filter(func(a): return a.nivel == 23)[0]
	confere.call(forte.power() > mole.power() * 2.0 and forte.max_hp > mole.max_hp * 2.0, "força do nível capturado: 102 bate %d e tem %d de vida; 23 bate %d e tem %d" % [forte.power(), forte.max_hp, mole.power(), mole.max_hp])
	limpa.call()
	# Ceifador: alma mais fraca que o grupo não entra; as fortes tomam o lugar
	var c = load("res://scripts/game/ceifador.gd").criar(p, 12)
	c.position = p.global_position
	p.get_parent().add_child(c)
	p.summons = {"ceifador": c}
	await tree.create_timer(0.5).timeout
	var ruim: Monster = _morto(ilha, p, "goblin", 15, 0)
	c._colher(ruim)
	confere.call(not ruim.has_meta("levantado"), "o Ceifador recusa alma mais fraca que o grupo")
	for i in 10:
		c._colher(_morto(ilha, p, "goblin", 60 + i, i))
	for i in 24:
		await tree.create_timer(0.5).timeout
	confere.call(niveis.call(p.sombras + c.aliados) == range(33, 38) + range(60, 70) + [100, 101, 102], "almas e mortos juntos, os dezoito maiores: %s" % [niveis.call(p.sombras + c.aliados)])
	# um golpe marca; a alma só sai no fim do corpo, e quem o dono levanta antes não vai para ele
	var vivo := Monster.new().configure("goblin", c.global_position + Vector2(60, 20), false, 999, 150)
	ilha.entities.add_child(vivo)
	c._marcados[vivo] = Time.get_ticks_msec() + c.MARCA_MS
	vivo._die(null)
	await tree.create_timer(2.5).timeout
	confere.call(not vivo.has_meta("levantado") and MV.pode(p, vivo, 20.0), "2,5 s depois o corpo ainda é do dono")
	await tree.create_timer(2.2).timeout
	confere.call(vivo.has_meta("levantado") and vivo.visible, "no fim a alma vai para o Ceifador, com o corpo ainda no chão")
	c.almas.clear()
	await tree.create_timer(3.2).timeout
	c.almas.clear()
	c._a_caminho = 0
	# três caem: a lanterna completa o grupo sem esperar as dez almas
	for a in c.aliados.slice(0, 3):
		a._die()
	for i in 3:
		c._colher(_morto(ilha, p, "goblin", 66, i))
	for i in 16:
		await tree.create_timer(0.5).timeout
	confere.call(N._de_pe(p).size() + N._almas(p).size() == 18 and c.almas.is_empty(), "três caíram e três almas completam o grupo: %s, na lanterna %d" % [niveis.call(p.sombras + c.aliados), c.almas.size()])
	limpa.call()
	# chefes: duas vagas
	var chefes: Array = Monster.TYPES.keys().filter(func(t): return bool(Monster.TYPES[t].get("chefe", false)) and str(Monster.TYPES[t].get("sprite", "")).ends_with(".json"))
	for i in 2:
		_morto(ilha, p, chefes[i], 40 + 10 * i, i * 3)
	await erguer.call()
	for i in 2:
		_morto(ilha, p, chefes[i + 1], 30 + 60 * i, i * 3)
	await erguer.call()
	confere.call(niveis.call(p.sombras.filter(func(a): return a.boss)) == [50, 90], "chefes: ficam os dois maiores: %s" % [niveis.call(p.sombras.filter(func(a): return a.boss))])
	limpa.call()
	var rei = load("res://scripts/game/rei_abismo.gd").criar(p, 12)
	rei.position = p.global_position
	p.get_parent().add_child(rei)
	await tree.create_timer(4.0).timeout
	for i in 3:
		_morto(ilha, p, chefes[i], [35, 80, 60][i], i * 3)
	for m in tree.get_nodes_in_group("monsters"):
		m._death_t = 0.0
	for i in 14:
		await tree.create_timer(0.5).timeout
	confere.call(N._vivo(rei.chefe) and rei.chefe.nivel == 80, "o Rei fica com o chefe de maior nível: %s" % [rei.chefe.nivel if N._vivo(rei.chefe) else 0])
	rei.queue_free()
	c.queue_free()
	for a in p.sombras:
		a.queue_free()
	p.sombras.clear()
	p.summons.clear()
	limpa.call()
	await tree.create_timer(0.5).timeout


## Invocação morta volta 10 segundos depois, sozinha; antes disso o botão nem chama nem dispensa as outras.
static func _volta(ilha, p: Player, confere: Callable, limpa: Callable, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	var auto0 = Settings.auto.get("summon_auto", true)
	Settings.auto["summon_auto"] = false
	p.level = 230
	p.immortal_t = 1.0e9
	p.cds.clear()
	p.mp = p.max_mp
	if not p.bar.has(N.CHAMADO):
		p.bar[0] = N.CHAMADO
	N._chamar(p)
	await tree.create_timer(6.0).timeout
	var todas: int = p.summons.size()
	confere.call(todas == 2 and N._vivo(p.summons.get("ceifador")), "invocações de pé: %d" % todas)
	var outra: String = p.summons.keys().filter(func(k): return k != "ceifador")[0]
	var t0 := Time.get_ticks_msec()
	p.summons["ceifador"]._die()
	await tree.create_timer(2.0).timeout
	p.summons[outra]._die()
	p.cds.clear()
	N.lancar(p, N.CHAMADO, N.SPELLS[N.CHAMADO])
	confere.call(p.summons.size() == todas - 2 and p._chamando == 0, "antes dos 10 s o botão não chama nem dispensa")
	var hud = tree.root.find_children("*", "Hud", true, false)[0]
	await tree.create_timer(0.3).timeout
	var fotos: Array = hud.bars._inv_av.filter(func(c): return c.visible)
	var contas: Array = fotos.map(func(c): return c.get_child(1).text)
	confere.call(fotos.size() == todas and contas.filter(func(t): return t != "").size() == 2 and "8" in contas and "10" in contas, "fotos embaixo do retrato, com a contagem nas mortas: %s" % [contas])
	if saida != "":
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_png("%s/volta.png" % saida)
	var voltou := {}
	while Time.get_ticks_msec() - t0 < 14500 and voltou.size() < 2:
		N._voltar(p)
		await tree.create_timer(0.1).timeout
		for q in ["ceifador", outra]:
			if N._vivo(p.summons.get(q)) and not voltou.has(q):
				voltou[q] = (Time.get_ticks_msec() - t0) / 1000.0
	confere.call(absf(voltou.get("ceifador", 0.0) - 10.0) < 0.8 and absf(voltou.get(outra, 0.0) - 12.0) < 0.8, "cada uma volta 10 s depois da própria morte: %s" % voltou)
	confere.call(p._chamando == 0 and p.summons.size() == todas, "todas de volta")
	await tree.create_timer(0.3).timeout
	confere.call(hud.bars._inv_av.filter(func(c): return c.visible and c.get_child(1).text == "" and c.get_child(0).modulate == Color.WHITE).size() == todas, "e as fotos clareiam")
	N._dispensar(p)
	confere.call(N._faltam(p).size() == todas, "dispensadas pelo botão não esperam")
	# Arcanista e Druida: a espera aparece na casa da barra
	var id := "fogo:5"
	var s := Spells.get_spell(id, "fogo")
	if s.is_empty() or s.type != "summon":
		confere.call(false, "magia de invocação do Arcanista não encontrada")
	else:
		p._summon(id, s)
		await tree.create_timer(0.5).timeout
		p.summons["fogo"]._die()
		confere.call(is_equal_approx(float(p.cds.get(id, 0.0)), 10.0), "Arcanista: 10 s na barra depois da morte")
	p.cds.clear()
	p.summons_volta.clear()
	Settings.auto["summon_auto"] = auto0
	limpa.call()
	await tree.create_timer(0.5).timeout


## Tudo o que os aliados tiram dos monstros aparece no contador de DPS.
static func _dps(ilha, p: Player, confere: Callable, limpa: Callable, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	p.level = 230
	p.immortal_t = 1.0e9
	p._action_time = 0.0
	p.cds.clear()
	p.mp = p.max_mp
	N._chamar(p)
	var chefes: Array = Monster.TYPES.keys().filter(func(t): return bool(Monster.TYPES[t].get("chefe", false)) and str(Monster.TYPES[t].get("sprite", "")).ends_with(".json"))
	for i in 8:
		_morto(ilha, p, "goblin", 100, i)
	for i in 2:
		_morto(ilha, p, chefes[i], 100, i * 4 + 9)
	await tree.create_timer(0.5).timeout
	N._levantar(p)
	await tree.create_timer(8.0).timeout
	for i in 6:
		var m: Monster = GameMaster.inst.invocar("goblin", 1, 200, 5.0e8, 0.0, 1.0, "Padrão", 3.0)[0]
		m.global_position = p.global_position + Vector2.from_angle(TAU * i / 6.0) * Vector2(330, 170)
		m.info.erase("regen")
	var alvos: Array = tree.get_nodes_in_group("monsters").filter(func(m): return not m.dead and m.max_hp > 4.0e8 and not m.info.get("dummy", false))
	Settings.auto["summon_agressivo"] = true
	Medidor.zerar()
	p.hp = p.max_hp
	await tree.create_timer(12.0).timeout
	var tirou := 0.0
	for m in alvos:
		tirou += m.max_hp - m.hp
	var contou := 0
	var deles := 0
	for e in Medidor._dano:
		contou += e[1]
		deles += e[1] if e[2] else 0
	var quem: Array = tree.get_nodes_in_group("summons").map(func(s): return s.display_name)
	confere.call(alvos.size() >= 6 and contou > 0 and absf(tirou - contou) <= maxf(200.0, contou * 0.001), "DPS: os monstros perderam %d e o contador somou %d (%d direto dos aliados), com %d aliados: %s" % [tirou, contou, deles, quem.size(), quem])
	# boneco de treino: os aliados só batem nele quando ele é o alvo do dono
	limpa.call()
	await tree.create_timer(0.3).timeout
	var bn: Monster = GameMaster.inst.invocar("boneco", 1, 0, 0.0, 0.0, 1.0, "passiva", 3.0)[0]
	Medidor.zerar()
	await tree.create_timer(3.0).timeout
	var antes := Medidor.dps_aliados()
	p.foe = bn
	for i in 30:
		p.foe = bn
		await tree.create_timer(0.2).timeout
	confere.call(antes == 0 and Medidor.dps_aliados() > 0, "boneco: aliados parados sem alvo (%d) e contando com alvo (%d por segundo)" % [antes, Medidor.dps_aliados()])
	if saida != "":
		var med = tree.root.find_children("*", "Control", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("medidor_painel.gd"))
		if not med.is_empty():
			med[0]._clicar()
			await tree.create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_png("%s/dps.png" % saida)
	limpa.call()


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
		p.bar[2] = "x"                   # casa ocupada: a nova vai para outra
		p.level = 4
		p.novas_na_barra()
		var nova := str(p.Progressao.ORDEM[voc][2])
		var casa: int = p.bar.find(nova)
		if casa < 0 or not p.BarraMagias.Teclas.fileira(p.BarraMagias.linha(nova, voc)).has(casa):      # na fileira do braço dela
			falhas.append("%s nível 4: %s" % [voc, p.bar])
		p.bar[maxi(0, casa)] = ""        # tirada pelo jogador: não volta
		p.novas_na_barra()
		if p.bar.has(nova):
			falhas.append("%s: a magia tirada voltou" % voc)
		p.level = 248
		p.novas_na_barra()
		print("NECRO barra ", voc, " no 248: ", p.bar)
		var repetidas: Array = p.bar.filter(func(x): return x != "" and p.bar.count(x) > 1)
		# as magias todas cabem na barra, sem sobrar nenhuma de fora
		var fora: Array = p.Progressao.da_classe(voc).filter(func(x): return p.spell_unlocked(x) and not p.bar.has(x) and x != nova)
		if not repetidas.is_empty() or not fora.is_empty():
			falhas.append("%s nível 248: %s" % [voc, p.bar])
		p.bar[5] = ""
		p.level = 250
		p.mago_real = true
		p.novas_na_barra()
		if not p.bar.has(str(p.Progressao.PRIMS[voc][0])):
			falhas.append("%s promoção: %s" % [voc, p.bar])
		# no fim do jogo, com tudo aberto, cada magia da classe tem a sua casa
		p.level = 400
		p.bar = []
		p.barra_vistas = {}
		p.novas_na_barra()
		var todas: Array = p.Progressao.da_classe(voc)
		var na_barra: Array = todas.filter(func(x): return p.bar.has(x))
		print("NECRO barra ", voc, " no 400: ", na_barra.size(), " de ", todas.size(), " magias em ", p.bar.size(), " casas")
		if na_barra.size() != todas.size():
			falhas.append("%s nível 400, de fora: %s" % [voc, todas.filter(func(x): return not p.bar.has(x))])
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


## As oito magias dos níveis 8 a 36 (--so-novas): regras de cada uma e, com --saida, fotos no zoom mais longe.
## --parte=nome roda só uma (escudo, espinhos, garras, sangria, medo, lanca, magos, transfusao, direcoes, custo).
static func _novas(ilha, p: Player, saida: String, falhas: Array) -> void:
	const G := preload("res://scripts/game/necro_golpes.gd")
	var tree: SceneTree = ilha.get_tree()
	var parte := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--parte="):
			parte = str(a).split("=")[1]
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	p.shield_hp = 0.0      # o do personagem que estava em jogo antes do teste
	DayNight.force = 0.85 if "--noite" in OS.get_cmdline_user_args() else 0.3
	p.level = 36
	p._recalc()
	p.hp = p.max_hp
	p.photo_mode = true
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	if p.camera:
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
		p.camera.position_smoothing_enabled = false
		p.camera.reset_smoothing()
	p.immortal_t = 0.0
	p.max_mp = 1.0e6
	p.mp = 1.0e6
	p._atk_cd = 1.0e9
	for k in [["necro:escudo", 8], ["necro:espinhos", 12], ["necro:garras", 16], ["necro:sangria", 20], ["necro:medo", 24], ["necro:lanca", 28], ["necro:magos", 32], ["necro:transfusao", 36],
			["necro:corvos", 40], ["necro:casulo", 44], ["necro:praga", 48], ["necro:correntes", 52], ["necro:cranios", 56], ["necro:pacto", 60], ["necro:cegueira", 64], ["necro:costelas", 68], ["necro:manto", 72], ["necro:hemorragia", 76], ["necro:marca", 80],
			["necro:muralha", 84], ["necro:mare", 88], ["necro:olho", 92], ["necro:fome", 96],
			["necro:podridao", 100], ["necro:cemiterio", 104], ["necro:banquete", 108], ["necro:ceifa", 112], ["necro:procissao", 116], ["necro:noite", 120],
			["prim:ascensao", 250], ["prim:dizimo", 264], ["prim:lua", 277], ["prim:exercito", 291], ["prim:avatar", 305], ["prim:coracao", 318], ["prim:eclipse", 332], ["prim:julgamento", 345], ["prim:dragao", 359], ["prim:fusao", 373], ["prim:trono", 386], ["prim:cata", 400]]:
		if p.Progressao.nivel(k[0], "necromancer") != k[1]:
			falhas.append("%s abre no %d" % [k[0], p.Progressao.nivel(k[0], "necromancer")])
	var limpa := func() -> void:
		for m in tree.get_nodes_in_group("monsters"):
			if Rules.gdist(m.global_position, p.global_position) < 40.0:
				m.queue_free()
	limpa.call()
	await tree.create_timer(1.0).timeout
	var tipos := ["orc", "goblin", "troll"].filter(func(x): return Monster.TYPES.has(x))
	if tipos.is_empty():
		tipos = Monster.TYPES.keys().filter(func(x): return str(Monster.TYPES[x].get("sprite", "")).ends_with(".json") and not Monster.TYPES[x].get("chefe", false)).slice(0, 3)
	var bicho := func(i: int, d: Vector2, vida := 4000.0) -> Monster:
		var m: Monster = GameMaster.inst.invocar(tipos[i % tipos.size()], 1, 30, vida, 0.0, 1.0, "Padrão", 1.0)[0]
		m.global_position = p.global_position + d
		m.facing = Iso.dir_from_vector(-d)
		return m
	var tira := func(nome: String, t0: int, tempos: Array, tam := Vector2(700, 460)) -> void:
		var passou := float(t0)      # tempo do jogo, que atrasa quando a foto demora
		for i in tempos.size():
			while passou < float(tempos[i]):
				await tree.process_frame
				passou += tree.root.get_process_delta_time() * 1000.0
			if saida == "":
				continue
			await RenderingServer.frame_post_draw
			var img: Image = tree.root.get_texture().get_image()
			var c := Vector2(img.get_size()) * 0.5
			img.get_region(Rect2i(Vector2i(c - tam * Vector2(0.5, 0.58)), Vector2i(tam))).save_png("%s/%s_%d.png" % [saida, nome, i])
	var confere := func(ok: bool, o_que: String) -> void:
		print("NOVAS ", "ok   " if ok else "FALHA ", o_que)
		if not ok:
			falhas.append(o_que)
	var lanca := func(id: String) -> bool:
		p.cds.clear()
		p._action_time = 0.0
		p.dead = false
		p.cast_spell(id)
		return float(p.cds.get(id, 0.0)) > 0.0
	if parte in ["", "escudo"]:
		var m: Monster = bicho.call(0, Vector2(110, 10))
		m.set_physics_process(false)
		var foi: bool = lanca.call(G.ESCUDO)
		confere.call(foi and p.shield_hp > 0.0, "escudo %d de %d" % [int(p.shield_hp), int(p.max_hp)])
		await tira.call("escudo", 0, [250, 500, 1100])
		var e = p.get_meta("escudo_osso")
		var antes: int = e.inteiros().size()
		var hp0: float = p.hp
		for i in 3:
			p.take_damage(3, "Boneco de Treino")
			await tree.process_frame
			await tree.process_frame
		confere.call(antes == 6 and e.inteiros().size() == 3 and p.hp >= hp0, "três golpes quebram três crânios (%d -> %d)" % [antes, e.inteiros().size()])
		await tira.call("escudo_q", 0, [60, 220, 500])
		p.take_damage(int(p.max_hp * 0.45), "Boneco de Treino")
		await tira.call("escudo_f", 0, [80, 350])
		confere.call(p.shield_hp <= 0.0 and not p.has_meta("escudo_osso"), "o escudo acaba")
		p.dead = false
		p.hp = p.max_hp
		await tree.create_timer(2.2).timeout
		confere.call(not is_instance_valid(e), "a cena do escudo some")
		limpa.call()
	if parte in ["", "espinhos", "lanca"]:
		for id in ([G.ESPINHOS, G.LANCA] if parte == "" else ["necro:" + parte]):
			await tree.create_timer(0.5).timeout
			var l := []
			for i in 4:
				l.append(bicho.call(i, Vector2(110 + 75 * i, 5 - 4 * i)))
				l[i].set_physics_process(id == G.ESPINHOS)
			var fora: Monster = bicho.call(1, Vector2(60, 190))
			fora.set_physics_process(false)
			p.foe = l[0]
			p.hp = p.max_hp * 0.3
			var h0: float = p.hp
			lanca.call(id)
			await tira.call(id.get_slice(":", 1), 0, [200, 450, 650, 900, 1300, 2000, 3200])
			confere.call(l.all(func(m): return m.hp < m.max_hp) and fora.hp == fora.max_hp, "%s acerta os 4 da linha e só eles; tirou %d" % [id, int(l[0].max_hp - l[0].hp)])
			confere.call((p.hp > h0 + 22.0) == (id == G.LANCA), "%s curou %d" % [id, int(p.hp - h0)])
			limpa.call()
	if parte in ["", "garras", "sangria"]:
		for id in ([G.GARRAS, G.SANGRIA] if parte == "" else ["necro:" + parte]):
			await tree.create_timer(0.5).timeout
			var m: Monster = bicho.call(2, Vector2(250, -40))
			m.set_physics_process(id == G.SANGRIA)
			p.foe = m
			p.hp = p.max_hp * 0.3
			var h0: float = p.hp
			lanca.call(id)
			await tira.call(id.get_slice(":", 1), 0, [250, 500, 800, 1150, 1500, 1850, 2300, 3000] if id == G.GARRAS else [280, 450, 1100, 1500, 2600, 5300])
			print("NOVAS foe=", m.foe, " casa=", Rules.gdist(m.home, m.global_position), " vida=", m.hp, "/", m.max_hp)
			confere.call(m.hp < m.max_hp, "%s tirou %d de %d previstos" % [id, int(m.max_hp - m.hp), int(p.spell_power(Spells.get_spell(id, p.classe)))])
			confere.call((p.hp > h0 + 25.0) == (id == G.SANGRIA), "%s curou %d" % [id, int(p.hp - h0)])
			limpa.call()
	if parte in ["", "medo"]:
		await tree.create_timer(0.5).timeout
		var l := []
		for i in 7:
			l.append(bicho.call(i, Vector2.from_angle(TAU * i / 7.0) * Vector2(190, 95)))
		lanca.call(G.MEDO)
		await tree.create_timer(0.8).timeout
		var perto: float = l.reduce(func(s, m): return s + Rules.gdist(m.global_position, p.global_position), 0.0) / l.size()
		await tira.call("medo", 800, [820, 1000, 1300, 1800, 2600])
		var longe: float = l.reduce(func(s, m): return s + Rules.gdist(m.global_position, p.global_position), 0.0) / l.size()
		confere.call(longe > perto + 1.5, "medo afasta: de %.1f para %.1f quadrados" % [perto, longe])
		limpa.call()
	if parte in ["", "magos"]:
		p.level = 60
		p._recalc()
		Settings.auto["summon_agressivo"] = true
		p.cast_spell(N.MAGOS)
		await tree.create_timer(2.0).timeout
		var par: Array = N.DUPLA.map(func(q): return p.summons.get(q))
		confere.call(par.all(func(a): return is_instance_valid(a) and not a.dead), "dois magos de pé")
		confere.call(par.all(func(a): return a.foto != null and a._cabeca != null and a._cabeca.visible), "com cabeça e retrato")
		var alvo: Monster = bicho.call(0, Vector2(300, 20), 4.0e6)
		var viz := []
		for i in 3:
			viz.append(bicho.call(i + 1, Vector2(520 + 70 * i, 150 - 90 * i), 4.0e6))
		for m in [alvo] + viz:
			m.set_physics_process(false)
		p.foe = null
		var decapitou := false
		var pegou := 0
		await tira.call("magos", 0, [200, 760, 840, 920, 1000, 1100, 1250, 1450, 1650, 2300])
		for i in 60:
			await tree.create_timer(0.1).timeout
			decapitou = decapitou or par.any(func(a): return is_instance_valid(a) and a._sem)
			pegou = ([alvo] + viz).filter(func(m): return m.has_meta("vapor")).size()
			if decapitou and pegou >= 1 and i > 25:
				break
		confere.call(decapitou, "o crânio saiu do pescoço")
		confere.call(pegou >= 1, "envenenou %d" % pegou)
		var V = load("res://scripts/game/veneno.gd").inst
		confere.call(is_instance_valid(V) and V.doentes.size() >= 1, "o veneno está correndo")
		for a in par:
			a._atk_cd = 1.0e9          # só o veneno, daqui em diante
		await tree.create_timer(2.5).timeout
		var doente = V.doentes.keys()[0]
		var h0: float = doente.hp
		await tree.create_timer(3.05).timeout
		var pct: float = (h0 - doente.hp) / doente.max_hp * 100.0
		confere.call(pct > 1.5 and pct < 4.6, "o veneno tirou %.2f%% em 3 s" % pct)
		# contágio: um vizinho são ao lado do doente que morre
		var sao: Monster = bicho.call(2, doente.global_position - p.global_position + Vector2(60, 25), 4.0e6)
		sao.set_physics_process(false)
		await tree.process_frame
		doente.hp = 1.0
		doente.take_damage(50, p)
		await tira.call("contagio", 0, [120, 300, 500, 900, 1600])
		confere.call(sao.has_meta("vapor") and V.doentes.has(sao), "o veneno passou para o vizinho")
		# fuga: um monstro em cima do mago
		var mago = par[0]
		for m in tree.get_nodes_in_group("monsters"):
			if Rules.gdist(m.global_position, p.global_position) < 40.0:
				m.queue_free()
		await tree.create_timer(1.6).timeout
		var bravo: Monster = bicho.call(1, mago.global_position - p.global_position + Vector2(50, 10), 4.0e6)
		bravo.set_physics_process(false)
		await tree.create_timer(1.3).timeout
		confere.call(Rules.gdist(mago.global_position, bravo.global_position) > 2.4, "fugiu até %.1f quadrados" % Rules.gdist(mago.global_position, bravo.global_position))
		for a in par:
			a._atk_cd = 0.0
		mago.hp = 1.0
		for i in 30:
			if not mago.dead:
				mago.take_damage(99999, bravo)
		confere.call(N.espera(p, "mago1") > 8.0 or N.espera(p, "mago2") > 8.0, "morto, volta em 10 s")
		await tree.create_timer(0.5).timeout
		for q in N.DUPLA:
			p.summons_volta.erase(q)
		p.cds.erase(N.MAGOS)
		N.lancar(p, N.MAGOS, Spells.get_spell(N.MAGOS, "fogo"))
		await tree.create_timer(1.2).timeout
		confere.call(N.DUPLA.all(func(q): return N._vivo(p.summons.get(q))), "de volta os dois")
		p.cds.erase(N.MAGOS)
		N.lancar(p, N.MAGOS, Spells.get_spell(N.MAGOS, "fogo"))
		await tree.process_frame
		confere.call(not N.DUPLA.any(func(q): return N._vivo(p.summons.get(q))), "usar de novo dispensa")
		# como os outros jogadores veem
		var Al = load("res://scripts/net/aliados_rede.gd")
		var esp = Al._criar(["m", "", 1.0, 0, "Mago Esqueleto", [], 0], "SE")
		confere.call(esp != null and Al._pronta(["m"]), "espelho do mago")
		esp.position = p.global_position + Vector2(80, 20)
		p.get_parent().add_child(esp)
		await tree.create_timer(1.2).timeout
		esp.puppet_target = esp.global_position
		esp.anim = "arremessa"
		await tree.create_timer(0.8).timeout
		confere.call(esp._sem, "o espelho perde a cabeça")
		var m9: Monster = bicho.call(0, Vector2(260, 40), 4.0e6)
		m9.set_physics_process(false)
		var Ven = load("res://scripts/game/veneno.gd")
		for e: Dictionary in [{"ec": 0, "ax": p.global_position.x, "ay": p.global_position.y, "du": 60, "ti": m9.idx, "gx": m9.global_position.x, "gy": m9.global_position.y}, {"ec": 1, "tis": [m9.idx]}, {"ec": 2, "ax": p.global_position.x, "ay": p.global_position.y, "tis": [m9.idx]}]:
			Ven.mostrar(p.get_parent(), p, e, NetSync.inst)
		esp.nova_cabeca()
		await tree.create_timer(1.5).timeout
		confere.call(not esp._sem and esp._cabeca.visible, "e ganha outra")
		confere.call(m9.has_meta("vapor"), "vapor no monstro que outro envenenou")
		esp.queue_free()
		Settings.auto["summon_agressivo"] = false
		V.doentes.clear()
		p.level = 36
		p._recalc()
		limpa.call()
	if parte in ["", "transfusao"]:
		p.hp = p.max_hp
		p.cast_spell(N.CHAMADO)
		await tree.create_timer(2.0).timeout
		confere.call(not lanca.call(G.TRANSFUSAO), "transfusão sem ferido não gasta nada")
		for a in p.summons.values():
			a.hp = a.max_hp * 0.2
		p.hp = p.max_hp
		confere.call(lanca.call(G.TRANSFUSAO), "transfusão em %d" % p.summons.size())
		await tira.call("transfusao", 0, [350, 800, 1300, 2000, 2700, 3100])
		confere.call(p.hp < p.max_hp * 0.8 and p.summons.values().all(func(a): return a.hp > a.max_hp * 0.55), "vida do jogador %d%%, invocações %s" % [int(100 * p.hp / p.max_hp), str(p.summons.values().map(func(a): return int(100 * a.hp / a.max_hp)))])
		p.hp = p.max_hp
	await preload("res://scripts/world/teste_necro2.gd").run(ilha, p, parte, saida, bicho, tira, confere, lanca, limpa)
	await preload("res://scripts/world/teste_necro3.gd").run(ilha, p, parte, saida, bicho, tira, confere, lanca, limpa)
	await load("res://scripts/world/teste_necro4.gd").run(ilha, p, parte, saida, bicho, tira, confere, lanca, limpa)
	await load("res://scripts/world/teste_necro5.gd").run(ilha, p, parte, saida, bicho, tira, confere, lanca, limpa)
	await load("res://scripts/world/teste_necro6.gd").run(ilha, p, parte, saida, bicho, tira, confere, lanca, limpa)
	if parte in ["", "revisao"]:
		# o que a revisão de 24/12/2026 achou
		await tree.create_timer(0.5).timeout
		var FxN := preload("res://scripts/world/necro_magias_fx.gd")
		var fantasma := Node2D.new()
		p.get_parent().add_child(fantasma)
		fantasma.global_position = p.global_position
		FxN.escudo_estado(fantasma, true, 1.0)
		var orfa = fantasma.get_meta("escudo_osso")
		fantasma.queue_free()
		await tree.create_timer(2.6).timeout
		confere.call(not is_instance_valid(orfa), "o escudo de quem saiu do jogo some")
		var pulo: Monster = bicho.call(1, Vector2(120, 0))
		pulo.set_physics_process(false)
		pulo.visual.position.y = -40.0
		FxN.Aux.erguer(pulo)
		confere.call(not pulo.has_meta("erguido"), "espinho não ergue quem já está no ar")
		pulo.visual.position.y = 0.0
		FxN.Aux.erguer(pulo)
		await tree.create_timer(0.4).timeout
		var alto: float = pulo.visual.position.y
		await tree.create_timer(0.8).timeout
		confere.call(alto < -20.0 and absf(pulo.visual.position.y) < 0.1, "espinho ergue e devolve ao chão")
		pulo.medo_t = 3.0
		pulo._clear_status()
		confere.call(pulo.medo_t == 0.0, "monstro não renasce com medo")
		limpa.call()
		await tree.process_frame
		p.bar.fill("")
		p.shield_hp = 0.0
		lanca.call(G.ESCUDO)
		await tree.process_frame
		await tree.process_frame
		var e = p.get_meta("escudo_osso")
		FxN.escudo_estado(p, false, 0.0)
		confere.call(e.fim_t >= 0.0 and not p.has_meta("escudo_osso"), "o escudo estoura com a morte do dono")
		p.shield_hp = 0.0
		limpa.call()
		await tree.process_frame
		# conjunto do Arcanista: ricocheteia
		for i in 4:
			var pid := ItemSets.peca_id("arcanista", i)
			p.bag.append(pid)
			p.try_equip(ItemDB.get_item(pid))
		var grupo := []
		for i in 4:
			grupo.append(bicho.call(0, Vector2(180 + 50 * (i % 2), -40 + 30 * i)))
			grupo[i].set_physics_process(false)
		p.foe = grupo[1]
		p.hp = p.max_hp
		lanca.call(G.GARRAS)
		await tree.create_timer(2.8).timeout
		var feridos := grupo.filter(func(m): return m.hp < m.max_hp).size()
		confere.call(p.conjunto("arcanista") and feridos == 3, "Arcanista: a sombra ricocheteia (%d feridos)" % feridos)
		limpa.call()
	if parte in ["", "rede"]:
		# o que o outro jogador vê: a mesma mensagem, ida e volta em JSON, sem ferir nem curar ninguém
		await tree.create_timer(0.5).timeout
		var m: Monster = bicho.call(0, Vector2(200, 0))
		m.set_physics_process(false)
		var morto: Monster = bicho.call(1, Vector2(-150, 60), 50.0)
		morto._die(null)
		morto.nocaute_t = 0.0
		p.hp = p.max_hp * 0.5
		var ns = NetSync.inst if NetSync.inst else NetSync.new()
		if ns.world == null:
			ns.world = p.get_parent()
		if not ns.is_inside_tree():
			tree.root.add_child(ns)
		var h: float = p.hp
		for id in G.COM_GOLPE:
			var e := {"t": "sp", "id": id, "c": p.classe, "up": 0, "f": "E", "rm": 1.0, "v": "", "gx": 0.7, "gy": -0.7, "tis": [m.idx], "du": 3.0, "cs": [[morto.position.x, morto.position.y, morto.idx], [p.position.x, p.position.y, 99999], "lixo"]}
			var antes := p.get_parent().get_child_count()
			ns._show_spell(p, JSON.parse_string(JSON.stringify(e)))
			confere.call(p.get_parent().get_child_count() > antes, "outro jogador vê " + id)
		ns._show_spell(p, JSON.parse_string('{"t":"sp","id":"necro:garras","c":"mago","tis":5,"cs":3}'))
		await tree.create_timer(4.0).timeout
		confere.call(m.hp == m.max_hp and p.hp < h + 40.0, "a cena remota não fere nem cura")
		m.efeito_necro("medo", 2.0, p, true)
		confere.call(m.medo_t > 0.0, "medo vindo da rede vale no anfitrião")
		limpa.call()
	if parte in ["", "grupo"]:
		await _grupo(ilha, p, confere, limpa)
	if parte in ["", "volta"]:
		await _volta(ilha, p, confere, limpa, saida)
	if parte in ["", "dps"]:
		await _dps(ilha, p, confere, limpa, saida)
	if parte == "direcoes":
		for id in [G.ESPINHOS, G.LANCA, G.GARRAS]:
			for i in 8:
				var m: Monster = bicho.call(2, Vector2.from_angle(TAU * i / 8.0) * Vector2(240, 120))
				m.set_physics_process(false)
				p.foe = m
				await tree.create_timer(0.3).timeout
				lanca.call(id)
				await tira.call("dir_%s%d" % [id.get_slice(":", 1), i], 0, [900] if id == G.ESPINHOS else ([600] if id == G.LANCA else [560, 1260]), Vector2(700, 420))
				m.queue_free()
				await tree.create_timer(0.5).timeout
	if parte == "custo":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		var mede := func(seg: float) -> Array:
			var t0 := Time.get_ticks_usec()
			var n := 0
			var pior := 0.0
			while Time.get_ticks_usec() - t0 < seg * 1.0e6:
				var a := Time.get_ticks_usec()
				await tree.process_frame
				pior = maxf(pior, (Time.get_ticks_usec() - a) / 1000.0)
				n += 1
			return [snappedf((Time.get_ticks_usec() - t0) / 1000.0 / n, 0.1), snappedf(pior, 1.0)]
		var alvo: Monster = bicho.call(2, Vector2(230, -30))
		var lista := [G.MEDO, G.ESPINHOS, G.LANCA, G.GARRAS, G.SANGRIA, G.ESCUDO]
		if "--altas" in OS.get_cmdline_user_args():
			lista = [G.PACTO, G.CEGUEIRA, G.COSTELAS, G.CORVOS, G.CASULO, G.PRAGA, G.CORRENTES, G.CRANIOS]
			p.level = 400
			p._recalc()
			p.hp = p.max_hp
			p.cast_spell(N.CHAMADO)
			await tree.create_timer(3.0).timeout
		for id in lista:
			for i in 8:
				var m: Monster = bicho.call(i, Vector2.from_angle(TAU * i / 8.0) * Vector2(250, 125), 5.0e4)
			await tree.create_timer(0.8).timeout
			p.foe = alvo
			var base: Array = await mede.call(1.0)
			lanca.call(id)
			print("NOVAS custo ", id, " parado ", base, " ms; com a magia ", await mede.call(3.0), " ms (média, pior)")
			await tree.create_timer(1.0).timeout
			for m in tree.get_nodes_in_group("monsters"):
				if m != alvo and Rules.gdist(m.global_position, p.global_position) < 40.0:
					m.queue_free()
	print("NECRO ok" if falhas.is_empty() else "NECRO FALHOU " + str(falhas))
	tree.quit()
