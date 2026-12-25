extends RefCounted
## --teste-pesca --saida=<pasta>: fotos da pesca (lançando, esperando, fisgando), da plantação com doentes e mortas e das lojas.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(2.0).timeout
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			saida = a.trim_prefix("--saida=")
	var p: Player = ilha.player
	Chars.create(4, "fogo", "Teste Pesca", "arcanista")
	Chars.use(4)
	p.classe = "fogo"
	p.reload()
	p.ferramentas = ["vara", "picareta"]
	p.gold = 90000
	p.photo_mode = true
	p.level = 60
	p._recalc()
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	WorldTime.force = 0.35
	var foto := func(nome: String):
		if saida != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			p.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.9)
	var feitos := {}
	for c in tree.get_nodes_in_group("cardumes"):
		var lado := Iso.dir_from_vector(c.position - c.margem)
		if feitos.has(lado) or feitos.size() >= 4 or c.margem.distance_to(Iso.to_screen(Vector2(264, 340))) > 9000.0:
			continue
		feitos[lado] = true
		p.prof["pesca"] = 10000000
		p.global_position = c.margem
		p.target = null
		await tree.create_timer(1.6).timeout
		c.trab = {"qtd": 14, "ent": 0, "prog": 0.0, "gema": -1.0}
		p._minerador().tocar(c)
		await tree.create_timer(0.35).timeout
		await foto.call("pesca_%s_a" % lado)
		await tree.create_timer(1.1).timeout
		await foto.call("pesca_%s_b" % lado)
		for k in 200:
			if p.mineracao._fisga > 0.3:
				break
			await tree.process_frame
		await foto.call("pesca_%s_c" % lado)
		p.mineracao.parar()
	# a plantação da cidade: sãs, adubadas, doentes e mortas, em várias fases
	var L = load("res://scripts/game/livros.gd")
	var cant := []
	for i: int in L.canteiros(p):
		var fase := (i / 2) % 4
		cant.append([1, L.tempo_crescer(1) * (fase + 0.6) / 4.0, i / 12, [0, 0, 1, 2, 0, 0, 1][i % 7], fase])
	p.plantio = {"canteiros": cant, "visto": L.Relogio.agora()}
	var of = tree.get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "plantacao" and o.lugar == 0)[0]
	p.global_position = of.sitio.global_position + Vector2(-120, 260)
	p.camera.zoom = Vector2(1.1, 1.1)
	await tree.create_timer(2.5).timeout
	await foto.call("plantacao")
	p.loot.merge({"adubo": 20, "cura_planta": 2, "semente_1": 30}, true)
	of.abrir(p)
	await tree.create_timer(0.8).timeout
	await foto.call("painel_plantacao")
	of.fechar()
	p.loot.merge({"peixe_lambari": 12, "peixe_truta": 8, "peixe_carpa": 3, "peixe_leviata": 1, "peixe_enguia": 2, "peixe_gelo": 2, "peixe_espectro": 2, "peixe_bagre": 2, "assado_truta": 4}, true)
	p.prof["culinaria"] = 20000
	for quem in ["Iara", "Zaira", "Borin"]:
		var n = tree.get_nodes_in_group("npcs").filter(func(x): return str(x.display_name).begins_with(quem))
		if n.is_empty():
			print("PESCAFOTO sem ", quem)
			continue
		p.global_position = n[0].global_position + Vector2(40, 40)
		await tree.create_timer(0.6).timeout
		var d = NpcDialog.inst
		d.open(n[0], p)
		d._tab = "itens"
		d.call("_render", "")
		await tree.create_timer(1.2).timeout
		await foto.call("loja_" + quem)
		d.close()
	print("PESCAFOTO OK ", feitos.keys())
	tree.quit()
