extends RefCounted
## Teste (--teste-estados): efeitos de estado (world/estado_fx.gd) e golpes dos chefes (world/golpes_fx.gd): cada um nasce, se
## desenha e some sem sobrar nada. Com --saida=<pasta>, fotografa um por um.

const G := preload("res://scripts/world/golpes_fx.gd")
const BM := preload("res://scripts/game/boss_magia.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(3.0).timeout
	var p = ilha.player
	p.immortal_t = 9999.0
	G.U.testando = true
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("ESTADOS %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	if saida != "":
		p.camera.zoom = Vector2.ONE * 1.4
		p.camera.reset_smoothing()
		DayNight.force = 0.5
	var pai: Node = p.get_parent()
	var pos: Vector2 = p.global_position + Vector2(170, 40)
	var foto := func(nome: String, s: float) -> void:
		await tree.create_timer(s).timeout
		if saida != "":
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.9)
	var limpo := func() -> bool:
		for i in 60:
			if G.U.vivos == 0:
				return true
			await tree.create_timer(0.1).timeout
		return false
	# golpes por elemento
	for el: String in G.ELEMENTO:
		G.area(pai, pos, 110.0, el)
		ve.call(G.U.vivos == 1, "área de %s nasce" % el)
		await foto.call("area_" + el, 0.55)
		G.impacto(pai, pos + Vector2(0, 90), el, true)
		await foto.call("impacto_" + el, 0.12)
		ve.call(await limpo.call(), "%s some sozinho" % el)
	# formas dos chefes
	var formas := {}
	for k: String in BM.ESTILOS:
		formas[BM.ESTILOS[k][0]] = BM.ESTILOS[k]
	for forma: String in formas:
		G.cena(pai, pos, 120.0, forma, Color(str(formas[forma][1])), Color(str(formas[forma][2])))
		await foto.call("chefe_" + forma, 0.6)
	ve.call(await limpo.call(), "%d formas de chefe somem" % formas.size())
	# jatos, feixes, bombas, trilhas, dreno e aviso
	G.cena(pai, pos, 62.0, "jato", Color("ff5a1a"), Color("ffd060"), true, 0.55, Vector2(260, 60), "", 4)
	await foto.call("jato", 0.3)
	G.cena(pai, pos, 26.0, "feixe", Color("ff4a10"), Color("ffe080"), true, 0.55, Vector2(260, 60), "", 6)
	await foto.call("feixe", 0.2)
	for q: String in ["bomba", "teia"]:
		G.cena(pai, pos, 40.0, "arco", Color("80e060"), Color("d0ffb0"), true, 0.7, Vector2(240, 30), q, 6)
		await foto.call("arco_" + q, 0.35)
	G.cena(pai, pos, 74.0, "urro", Color("ff5a1a"), Color("ffd060"), true, 1.0, Vector2(0, -64))
	await foto.call("urro", 0.35)
	G.trilha(pai, pos, Vector2(300, 60), "terra", 0.12)
	await foto.call("trilha", 0.5)
	G.poeira(pai, pos, 50.0, Color(0.55, 0.46, 0.36, 0.5))
	G.marca(pai, pos, "fogo", 70.0, 0.8)
	var m = null
	for x in tree.get_nodes_in_group("monsters"):
		if is_instance_valid(x) and not x.dead and (m == null or x.global_position.distance_to(pos) < m.global_position.distance_to(pos)):
			m = x
	ve.call(m != null, "monstro para os estados")
	if m != null:
		m.global_position = pos
		G.dreno(m, p, Color("d02040"))
		await foto.call("dreno", 0.4)
		# estado -> [elemento, quem conta o tempo]
		for e: Array in [["fogo", "_dot_t"], ["lava", "_dot_t"], ["gelo", "_slow_t"], ["gelo", "_stun_t"], ["agua", "_st_t"], ["raio", "_stun_t"], ["natureza", "_dot_t"], ["terra", "_stun_t"], ["", "_root_t"]]:
			m._st_el = e[0]
			m.set(e[1], 1.6)
			m._st_t = 1.6
			m.global_position = pos
			await foto.call("estado_%s%s" % [e[0], e[1]], 0.6)
			ve.call(m._sfx != null, "estado %s%s desenhado" % [e[0], e[1]])
			m._clear_status()
			await tree.create_timer(0.35).timeout
	for d: String in ["veneno", "lento", "preso", "atordoado"]:
		p.debuffs[d] = [1.5, 0.0, null]
		await foto.call("jogador_" + d, 0.6)
		p.debuffs.erase(d)
	for el: String in ["fogo", "agua", "terra", "gelo", "trevas", "gosma", "flecha", "lanca", "faca"]:
		SpellArt.projectile(pai, p.global_position + Vector2(-260, 60), m if m != null else p, el, false, [el], func(): pass)
		await foto.call("tiro_" + el, 0.25)
	await tree.create_timer(1.5).timeout
	ve.call(await limpo.call(), "nada ficou vivo no fim")
	print("ESTADOS falhas=%d %s" % [f.size(), "OK" if f.is_empty() else "FALHOU " + str(f)])
	tree.quit()
