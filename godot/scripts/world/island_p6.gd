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
	var perf: Perf = null
	for n in get_children():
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


## Régua oficial do objetivo no PC (--teste-fps-combate): vento/raio nível 500 em campo aberto,
## 40 monstros em volta e o combo completo (sem recarga). Rodar cada cenário num processo novo
## (--teste-fps=vazio|parado|combo, com "60" no fim para o Modo 60 fps) é o único jeito de medir
## fase limpa: no mesmo processo os efeitos da fase anterior continuam vivos e se somam.
## Só mexe no mundo em memória, sai do jogo no fim e não toca em save nem em arquivos.
## Rodar com janela: o headless não desenha.
var _bench_base := {}
var _bench_tipos: Array = []
var _bench_monstros: Array = []
## Sistemas desligados nesta rodada (--bench-off=monstros,efeitos): mede o custo de cada um
## por diferença, sem chutar.
var _bench_off: Array = []
## Quantos monstros o cenário usa (--bench-monstros=N).
var _bench_monstros_target := 40

func _teste_fps_combate() -> void:
	await get_tree().create_timer(6.0).timeout
	# pedido do dono (19/12): medir como o jogador vê, em tela cheia e com o zoom mais afastado
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	player.set_zoom(Settings.ZOOM_MIN)
	Prof.segurar = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	player.immortal_t = 1.0e9
	player.classe = "vento"
	player.mago_real = true
	player.level = 500
	player.xp = Rules.xp_to_reach(500)
	for k in player.skills:
		player.skills[k] = [500, 0.0]
	player._recalc()
	player.hp = player.max_hp
	player.mp = player.max_mp
	# campo aberto (fora da cidade: dentro dela o dano é bloqueado e não haveria batalha de verdade)
	player.global_position = Iso.to_screen(Vector2(120, 215))
	player.camera.reset_smoothing()
	Summon.preparar(player.classe, get_tree())
	# nível 8 = onde a qualidade automática começa no computador; fixo para a automática não mexer
	Settings.quality = 8
	Settings.level_now = 8
	# sem automação: invocação/escudo/ataque automáticos transformam a medição numa luta
	# aleatória com os monstros do mapa (o combo medido tem de ser só o do teste)
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	Settings.auto["modo60"] = false
	var perf: Perf = null
	for n in get_children():
		if n is Perf:
			perf = n
	if perf:
		perf.apply()
	_bench_base.clear()
	for n in entities.get_children():
		_bench_base[n.get_instance_id()] = true
	_bench_tipos = Monster.TYPES.keys().filter(func(k): return not Monster.TYPES[k].get("dummy", false))
	_bench_tipos.sort_custom(func(a, b): return int(Monster.TYPES[a].get("nivel", 1)) < int(Monster.TYPES[b].get("nivel", 1)))
	var ids: Array = _ids_combate(player.classe)
	print("BENCH inicio zoom=%.2f magias=%d classe=%s nivel=%d tela=%dx%d headless=%s" % [player.camera.zoom.x,
		ids.size(), player.classe, player.level,
		DisplayServer.window_get_size().x, DisplayServer.window_get_size().y,
		str(DisplayServer.get_name() == "headless")])
	# Cada cenário pode rodar sozinho num processo novo (--teste-fps=vazio|parado|combo),
	# com "60" no fim para o Modo 60 fps. É a única forma de garantir fase limpa: dentro do
	# mesmo processo os efeitos e as invocações da fase anterior continuam vivos (ficam
	# pendurados fora de `entities`) e a medição seguinte mede o combo somado.
	var cenario := "todos"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--teste-fps="):
			cenario = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--bench-off="):
			_bench_off = str(a).split("=", true, 1)[1].split(",")
		elif str(a).begins_with("--bench-monstros="):
			_bench_monstros_target = int(str(a).split("=", true, 1)[1])
	print("BENCH cenario=%s off=%s monstros=%d" % [cenario, str(_bench_off), _bench_monstros_target])
	# --teste-fps=rampa|rampacombo [--bench-nivel=1..10]: 1 monstro e vai aumentando
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--bench-nivel="):
			Settings.quality = int(str(a).split("=", true, 1)[1])
			if perf:
				perf.apply()
	if cenario.begins_with("rampa"):
		var luta := cenario.begins_with("rampacombo")
		var qs: Array = [1, 2, 4, 8, 12, 16, 24, 32, 40]
		for o in OS.get_cmdline_user_args():
			if str(o).begins_with("--bench-rampa="):
				qs = Array(str(o).split("=", true, 1)[1].split(",")).map(func(v): return int(v))
		for q in qs:
			_limpar_extra()
			await _medir_combate("rampa q=%d n=%02d" % [Settings.quality, q], 8.0 if luta else 5.0, luta, ids, q)
	elif cenario != "todos":
		var combo := cenario.begins_with("combo")
		var monstros := 0 if cenario.begins_with("vazio") else _bench_monstros_target
		_bench_modo(cenario.ends_with("60"), perf)
		await _medir_combate(cenario, 15.0 if combo else 5.0, combo, ids, monstros)
	else:
		var amostras: Array = []
		for r in 2:
			for m60 in [false, true]:
				_bench_modo(m60, perf)
				_limpar_extra()
				amostras.append(await _medir_combate("combo %s r%d" % ["modo60" if m60 else "normal", r + 1], 12.0, true, ids, 40))
		for m60 in [false, true]:
			_bench_modo(m60, perf)
			_limpar_extra()
			amostras.append(await _medir_combate("parado %s" % ["modo60" if m60 else "normal"], 5.0, false, ids, 40))
		var acc := {}
		for s in amostras:
			var k := ("combo" if str(s.rot).begins_with("combo") else "parado") + (" modo60" if s.modo60 else " normal")
			if not acc.has(k):
				acc[k] = []
			acc[k].append(float(s.fps))
		for k in acc:
			var v: Array = acc[k]
			var soma := 0.0
			for x in v:
				soma += x
			print("BENCH resumo %-14s media=%5.1f fps" % [k, soma / v.size()])
	Settings.auto["modo60"] = false
	_limpar_extra()
	print("BENCH fim")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()


func _bench_modo(m60: bool, perf: Node) -> void:
	Settings.auto["modo60"] = m60
	if perf:
		perf.apply()


## Todas as magias da classe (elementos + Luz + fusões) e as Primordiais.
func _ids_combate(classe: String) -> Array:
	var ids: Array = []
	for e in Spellbook.elements_of(classe) + ["luz", "fus"]:
		for t in range(1, 9):
			var id := "%s:%d" % [e, t]
			if not Spells.get_spell(id, classe).is_empty():
				ids.append(id)
	ids.append_array(preload("res://scripts/game/primordiais.gd").ids(classe))
	return ids


func _medir_combate(rot: String, seg: float, combo: bool, ids: Array, monstros := 40) -> Dictionary:
	_bench_so_do_teste()
	await get_tree().process_frame
	_bench_monstros_novos(monstros)
	if "monstros" in _bench_off:
		for m in _bench_monstros:
			m.set_physics_process(false)
	if "skills" in _bench_off:
		for m in _bench_monstros:
			for i in 12:
				m._scd[i] = 99999.0
	if "colisao" in _bench_off:
		for m in _bench_monstros:
			m.collision_layer = 0
			m.collision_mask = 0
	if "ataca" in _bench_off:
		for m in _bench_monstros:
			m.info = m.info.duplicate()
			m.info["aggro"] = 0
			m.info["habilidades"] = []
			m.foe = null
			m._atk_cd = 1.0e9
			m._scan = 1.0e9
	if "visual" in _bench_off:
		for m in _bench_monstros:
			m.visual.draw_hz = 0.0
	if "inerte" in _bench_off:
		for m in _bench_monstros:
			m._busy = 1.0e9
	if "ocultar" in _bench_off:
		for m in _bench_monstros:
			m.visual.visible = false
	if "nomes" in _bench_off:
		for n in get_tree().root.find_children("*", "Control", true, false):
			if n is NameTags:
				n.visible = false
	if "luzes" in _bench_off:
		for l in get_tree().root.find_children("*", "PointLight2D", true, false):
			l.enabled = false
		get_node("Desempenho").process_mode = Node.PROCESS_MODE_DISABLED
	if "steps2" in _bench_off:
		Engine.max_physics_steps_per_frame = 2
	if "steps1" in _bench_off:
		Engine.max_physics_steps_per_frame = 1
	if "phys30" in _bench_off:
		Engine.physics_ticks_per_second = 30
	SpellArt.PASSO = 999.0 if "efeitos" in _bench_off else SpellArt.PASSO_BASE
	player.cds.clear()
	player.mp = player.max_mp
	player.hp = player.max_hp
	player.shield_t = 0.0
	await get_tree().create_timer(2.5).timeout
	for i in 30:
		await get_tree().process_frame
	var q: Array[float] = []
	var des := 0.0
	var obj := 0.0
	var prc := 0.0
	var fis := 0.0
	var prox := 0
	var k := 0
	if Prof.on:
		Prof.report(1)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var rcpu := 0.0
	var rgpu := 0.0
	var a := Time.get_ticks_usec()
	var t0 := Time.get_ticks_msec()
	var fis0 := Engine.get_physics_frames()
	while Time.get_ticks_msec() - t0 < int(seg * 1000.0):
		if combo and Time.get_ticks_msec() >= prox:
			prox = Time.get_ticks_msec() + 250
			player.mp = player.max_mp
			player.hp = player.max_hp
			player.cds.clear()
			if not _bench_monstros.is_empty():
				player.foe = _bench_monstros[0]
			player.cast_spell(str(ids[k % ids.size()]), player.foe.global_position if player.foe else player.global_position)
			k += 1
		for m in _bench_monstros:
			if is_instance_valid(m):
				m.hp = m.max_hp
		await get_tree().process_frame
		var b := Time.get_ticks_usec()
		q.append((b - a) / 1000.0)
		a = b
		des += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		rcpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		rgpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var n := maxi(1, q.size())
	q.sort()
	var soma := 0.0
	for x in q:
		soma += x
	var fps := q.size() * 1000.0 / maxf(0.001, soma)
	print("BENCH %-20s fps=%5.1f mediana=%5.2fms p90=%5.2fms pior=%6.2fms proc_pior=%5.2fms fis_pior=%5.2fms desenhos=%5d objs=%5d nos=%d passos=%4.2f | magias=%d" % [
		rot, fps, q[q.size() / 2], q[int(q.size() * 0.9)], q[q.size() - 1],
		prc / float(n), fis / float(n), int(des / float(n)), int(obj / float(n)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		float(Engine.get_physics_frames() - fis0) / float(n), k])
	if Prof.on:
		print("PROF %s | %s" % [rot, Prof.report(n)])
	print("REND %s render_cpu=%.1fms render_gpu=%.1fms" % [rot, rcpu / float(n), rgpu / float(n)])
	return {"rot": rot, "fps": fps, "modo60": Settings.modo60()}


## Deixa só o cenário do teste vivo: sem os monstros do mapa e sem invocações automáticas.
## Os dois mudam a cada partida e fariam duas medições iguais darem números diferentes.
func _bench_so_do_teste() -> void:
	var n := 0
	for m in get_tree().get_nodes_in_group("monsters"):
		if _bench_monstros.has(m) or m.is_queued_for_deletion():
			continue
		m.queue_free()
		n += 1
	for s in get_tree().get_nodes_in_group("summons"):
		s.queue_free()
		n += 1
	player.summons.clear()
	player.foe = null
	if n > 0:
		print("BENCH mundo limpo: %d (monstros/invocações do mapa)" % n)


func _bench_monstros_novos(quantos: int) -> void:
	_bench_monstros.clear()
	player.foe = null
	if quantos <= 0 or _bench_tipos.is_empty():
		return
	for i in quantos:
		var ang := TAU * float(i) / float(quantos)
		var d := 70.0 + 40.0 * float(i % 4)
		var pos: Vector2 = player.global_position + Vector2(cos(ang) * d, sin(ang) * d * 0.55)
		var t := str(_bench_tipos[(i * 7) % _bench_tipos.size()])
		var m := Monster.new().configure(t, pos, false, 999, 100)
		entities.add_child(m)
		m.max_hp = 1.0e12
		m.hp = m.max_hp
		_bench_monstros.append(m)
	player.foe = _bench_monstros[0]
	var hist := {}
	for c in _bench_monstros[0].find_children("*", "", true, false):
		var cl := str(c.get_class())
		hist[cl] = int(hist.get(cl, 0)) + 1
	var res: Array = []
	for cl in hist:
		res.append("%s=%d" % [cl, hist[cl]])
	res.sort()
	print("BENCH monstro filhos=%d %s" % [_bench_monstros[0].get_child_count(), " ".join(res)])
	for m in _bench_monstros.slice(0, 3):
		var nomes: Array = []
		for c in m.find_children("*", "CanvasItem", true, false):
			var sc = c.get_script()
			nomes.append("%s:%s:%s" % [c.name, c.get_class(), str(sc.resource_path).get_file() if sc else "-"])
		print("BENCH arvore ", m.mtype, " ", " | ".join(nomes))


## Apaga tudo o que apareceu no mundo depois do início do teste (monstros do teste, efeitos,
## invocações, números de dano...). A base (cidade e o jogador) fica. Sem isso a fase seguinte
## mede o que a anterior deixou para trás.
func _limpar_extra() -> void:
	var grupos := {}
	var apagados := 0
	for n in entities.get_children():
		if _bench_base.has(n.get_instance_id()) or n == player or n.is_queued_for_deletion():
			continue
		var sc = n.get_script()
		var arq := str(sc.resource_path) if sc else ""
		if arq == "":
			arq = "interna:" + n.get_class()
		grupos[arq] = int(grupos.get(arq, 0)) + 1
		n.queue_free()
		apagados += 1
	player.summons.clear()
	_bench_monstros.clear()
	player.foe = null
	if apagados > 0:
		var resumo: Array = []
		for k in grupos:
			resumo.append("%s=%d" % [str(k).get_file(), grupos[k]])
		resumo.sort()
		print("BENCH limpeza %d: %s" % [apagados, " ".join(resumo)])


## Teste (--teste-premios): 4ª missão oferece a arma e o livro, a oferta fica salva e vale uma vez.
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
	ok = ok and player.premios.size() == ItemRewards.OPCOES and slots.size() == ItemRewards.OPCOES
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
	player.level = 120
	player.skills.magia = [70, 0.0]
	var bolsa_antes: Array = player.bag.duplicate()
	var eq_antes: Dictionary = player.equipment.to_ids()
	var var_antes: Dictionary = player.variantes
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(CAMPO_TESTE)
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
	player.global_position = Iso.to_screen(CAMPO_TESTE)
	lancar.call(6)
	await get_tree().create_timer(0.8).timeout
	var v1: Array = vidas.call()
	await get_tree().create_timer(2.2).timeout
	print("CONJUNTOS cataclismo eco feridos=", feridos.call(v1))
	ok = ok and feridos.call(v1) >= 1
	# Etapa 8: um cajado/peito de dois pilares, sem mudar o item de um pilar só
	var S = player.Series
	var R = player.Ranking
	var it_simples = S.montar(S.id_de(1, "fogo", "cajado"))
	var it_misto = S.montar("serie.1.fogo+agua.cajado")
	var misto_ok: bool = it_simples != null and it_misto != null
	if misto_ok:
		var st0: Dictionary = it_simples.stats
		var st1: Dictionary = it_misto.stats
		misto_ok = st0.has("fogo") and st0.has("lava") and not st0.has("agua") and not st0.has("gelo")
		misto_ok = misto_ok and st1.has("fogo") and st1.has("lava") and st1.has("agua") and st1.has("gelo")
		var total0: float = float(st0.get("fogo", 0)) + float(st0.get("lava", 0))
		var total1: float = float(st1.get("fogo", 0)) + float(st1.get("lava", 0)) + float(st1.get("agua", 0)) + float(st1.get("gelo", 0))
		misto_ok = misto_ok and absf(total1 - total0) <= 2.0
		var nota0: float = R.notas(st0, "agua")[0]
		var nota1: float = R.notas(st1, "agua")[0]
		misto_ok = misto_ok and nota1 > nota0
		misto_ok = misto_ok and not R.alheio(it_misto, "agua") and R.alheio(it_simples, "agua")
		var it_armadura = S.montar("serie.1.fogo+agua.peito")
		var it_armadura_simples = S.montar(S.id_de(1, "fogo", "peito"))
		var armadura_ok: bool = it_armadura != null and it_armadura.stats.has("agua") and it_armadura.stats.has("gelo")
		misto_ok = misto_ok and armadura_ok and it_armadura_simples != null and not it_armadura_simples.stats.has("agua")
		var db_misto = ItemDB.get_item("serie.1.fogo+agua.cajado")
		misto_ok = misto_ok and db_misto != null and db_misto.stats.has("agua")
		print("CONJUNTOS mistura cajado=", misto_ok, " ganho_nota_agua=", snappedf(nota1 - nota0, 0.1), " armadura_ok=", armadura_ok)
	ok = ok and misto_ok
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
	player.level = 400
	player.skills.magia = [70, 0.0]
	var antes: Dictionary = player.variantes.duplicate()
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(CAMPO_TESTE)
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
	player.level = 400
	player.skills.magia = [70, 0.0]
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(CAMPO_TESTE)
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
	var numeros := func() -> int: return CombatText.items.filter(func(x): return x.has("soma")).size()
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
