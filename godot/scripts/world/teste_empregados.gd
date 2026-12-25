extends RefCounted
## --teste-empregados: contratar, diária do baú, serviço de cada um andando no mundo, entrega no baú, jogo fechado, dispensa.

const Emp := preload("res://scripts/game/empregados.gd")


static func rodar(isl) -> void:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--emp-fotos="):
			await fotos(isl, str(a).get_slice("=", 1))
			return
	var p = isl.player
	var falhas := 0
	var ve := func(ok: bool, oque: String) -> void:
		print("EMPREGADOS ", "ok " if ok else "FALHOU ", oque)
		if not ok:
			isl.set_meta("emp_falhas", int(isl.get_meta("emp_falhas", 0)) + 1)
	var m = isl.empregados
	ve.call(isl.predios.has("casa_oficios") and m.turno.size() == 6, "casa dos ofícios e as seis pessoas")
	HouseStore.carregar()
	HouseStore.donas = []
	HouseStore.ouro = 0
	HouseStore.saque = {}
	ve.call(Emp.contratar(p, "fazendeiro") != "", "sem casa não contrata")
	HouseStore.donas = ["casa_11"]
	p.casa = "casa_11"
	HouseStore.gravar_com(p)
	ve.call(Emp.contratar(p, "fazendeiro") != "", "sem ouro não contrata")
	HouseStore.ouro = 100000
	HouseStore.saque = {"semente_1": 3, "carne": 4}
	HouseStore.gravar_com(p)
	p.loot.clear()
	var f: Dictionary = Emp.Livros._plantio(p, 0)
	f.canteiros = []
	for i in 4:
		f.canteiros.append([1, Emp.Livros.tempo_crescer(1), 0, Emp.Livros.SA, Emp.Livros.FASES, i])
	var fa: Dictionary = Emp.Aranhas._fazenda(p, 0)
	fa.aranhas = [[1, 0.0], [1, 0.0]] if fa.aranhas.is_empty() else fa.aranhas
	fa["teias"] = {"1": 7}
	print("EMPREGADOS fazenda ", str(fa).left(200))
	var gasto := 0
	for id: String in Emp.LISTA:
		gasto += Emp.diaria(p, id)
		print("EMPREGADOS diaria ", id, " ", Emp.diaria(p, id), " ", Emp.contratar(p, id))
	ve.call(HouseStore.ouro == 100000 - gasto, "diárias saíram do baú (%d)" % gasto)
	# trabalho no mundo, com o relógio acelerado
	m.acelera = 30.0
	for id in m.turno:
		m.turno[id].npc.walk_speed = 1400.0
		m.turno[id].espera = 0.0
	var vistos := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 45000:
		await isl.get_tree().create_timer(0.2).timeout
		for id in m.turno:
			if m.turno[id].npc.anim == "mine":
				vistos[id] = true
		var s: Dictionary = HouseStore.saque
		if vistos.size() == 6 and s.has("papiro_1") and s.has("min_" + Emp.metal(p)) and s.has("ensopado") and s.has("pocao_vida") and s.has("teia_1"):
			break
	print("EMPREGADOS baú ", HouseStore.saque, " gestos ", vistos.keys(), " em ", Time.get_ticks_msec() - t0)
	for id in m.turno:
		print("EMPREGADOS onde ", id, " ", m._onde(m.turno[id].npc), " fila ", m.turno[id].fila.size(), " ocupado ", m.turno[id].ocupado)
	for id: String in Emp.LISTA:
		if id != "aranhas":
			ve.call(vistos.has(id), "trabalhou com o gesto: " + id)
	ve.call(HouseStore.saque.has("papiro_1") and HouseStore.saque.has("teia_1"), "papiro e teia no baú")
	ve.call(HouseStore.saque.has("min_" + Emp.metal(p)), "minério no baú")
	ve.call(HouseStore.saque.has("ensopado") and HouseStore.saque.has("pocao_vida"), "comida e poção no baú")
	ve.call(not p.loot.has("papiro_1"), "nada foi para a mochila")
	ve.call(f.canteiros.size() > 0, "replantou (%d)" % f.canteiros.size())
	# poção do baú vira poção do cinto
	var antes: int = p.hp_pot
	HouseStore.saque["pocao_vida"] = 3
	HouseStore.pegar_saque(p, "pocao_vida")
	ve.call(p.hp_pot == antes + 3, "poções do baú vão para o cinto")
	# diária acaba e não há ouro: para; com ouro volta
	Emp.gente(p).cozinheiro.resta = 0.01
	HouseStore.ouro = 0
	HouseStore.gravar_com(p)
	await isl.get_tree().create_timer(1.0).timeout
	ve.call(not Emp.ativo(p, "cozinheiro") and str(Emp.gente(p).cozinheiro.parado) != "", "sem ouro, para e avisa")
	HouseStore.ouro = 5000
	HouseStore.gravar_com(p)
	await isl.get_tree().create_timer(1.0).timeout
	ve.call(Emp.ativo(p, "cozinheiro") and HouseStore.ouro < 5000, "com ouro, volta")
	var min_antes := int(HouseStore.saque.get("min_" + Emp.metal(p), 0))
	for i in 3:
		Emp.leva(p, "minerador")
	Emp.entregar(p, "minerador")
	ve.call(int(HouseStore.saque.get("min_" + Emp.metal(p), 0)) >= min_antes + 18, "levas com o jogo fechado")
	for id: String in Emp.LISTA:
		Emp.dispensar(p, id)
	ve.call(Emp.gente(p).is_empty(), "dispensa")
	falhas = int(isl.get_meta("emp_falhas", 0))
	print("EMPREGADOS ", "OK" if falhas == 0 else "FALHARAM %d" % falhas)
	isl.get_tree().quit()


## --teste-empregados --emp-fotos=<pasta>: a página de contratar e cada um trabalhando (janela).
static func fotos(isl, pasta: String) -> void:
	var p = isl.player
	DayNight.force = 0.45
	await isl.get_tree().create_timer(3.0).timeout
	HouseStore.carregar()
	HouseStore.donas = ["casa_11"]
	p.casa = "casa_11"
	HouseStore.ouro = 100000
	HouseStore.saque = {"semente_1": 40, "carne": 4}
	HouseStore.gravar_com(p)
	var f: Dictionary = Emp.Livros._plantio(p, 0)
	f.canteiros = []
	for i in 24:
		f.canteiros.append([1, Emp.Livros.tempo_crescer(1), 0, Emp.Livros.SA, Emp.Livros.FASES, i])
	Emp.Aranhas._fazenda(p, 0)["teias"] = {"1": 9}
	Emp.contratar(p, "fazendeiro")
	for n in isl.get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Otília"):
			p.global_position = n.global_position + Vector2(40, 90)
			p.camera.reset_smoothing()
			await isl.get_tree().create_timer(2.0).timeout
			await _foto(isl, pasta + "/casa.png")
			NpcDialog.inst.open(n, p)
			await isl.get_tree().create_timer(2.5).timeout
			await _foto(isl, pasta + "/pagina.png")
			NpcDialog.inst.close()
	for id: String in Emp.LISTA:
		Emp.contratar(p, id)
	var m = isl.empregados
	for id: String in m.turno:
		m.turno[id].npc.walk_speed = 1200.0
		m.turno[id].espera = 0.0
	for id: String in ["fazendeiro", "aranhas", "minerador", "cozinheiro", "pocoes", "estabulo"]:
		var n: Npc = m.turno[id].npc
		for i in 40:
			if n.anim == "mine":
				break
			await isl.get_tree().create_timer(0.25).timeout
		n.walk_speed = 105.0
		p.global_position = n.global_position + Vector2(60, 60)
		p.camera.reset_smoothing()
		await isl.get_tree().create_timer(1.5).timeout
		for i in 40:
			if n.anim == "mine":
				break
			await isl.get_tree().create_timer(0.1).timeout
		await isl.get_tree().create_timer(0.4).timeout
		await _foto(isl, "%s/%s.png" % [pasta, id])
	print("EMPREGADOS FOTOS")
	isl.get_tree().quit()


static func _foto(isl, arq: String) -> void:
	await RenderingServer.frame_post_draw
	isl.get_viewport().get_texture().get_image().save_png(arq)
