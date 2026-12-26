extends RefCounted
## Teste (--teste-transmog): coleção de aparências, escolha por espaço sem mexer nos atributos, o que vai pela rede, o arquivo e a aba
## do menu. Com --saida=<pasta>, fotografa a aba e o jogador.

const T := preload("res://scripts/game/transmog.gd")


static func rodar(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(3.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 9999.0
	if not ItemDB.Classe.ESTILOS.has(p.vocacao):
		p.vocacao = "arcanista"
	var f := []
	var ve := func(ok: bool, o: String):
		print("  ", "ok    " if ok else "FALHA ", o)
		if not ok:
			f.append(o)
	for pc in ["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa", "arma", "secundaria"]:
		p.equipment.equip(ItemDB.get_item("classe.1.%s.%s" % [p.vocacao, pc]))
	T.anotar(p)
	ve.call(p.visuais.has("classe.1.%s.peito" % p.vocacao), "o que está vestido entra na coleção")
	p.bag.append("classe.75.necromancer.peito~||1")
	p.bag.append("classe.75.necromancer.cabeca")
	p.save()
	ve.call(p.visuais.has("classe.75.necromancer.peito"), "o que cai na bolsa entra, sem as runas")
	p.bag.erase("classe.75.necromancer.peito~||1")
	p.bag.erase("classe.75.necromancer.cabeca")
	p.save()
	ve.call(p.visuais.has("classe.75.necromancer.peito"), "continua desbloqueada depois de vender")
	var vida := p.max_hp
	var stats: Dictionary = p.equipment.total_stats()
	T.usar(p, T.S.CHEST, "classe.75.necromancer.peito")
	T.usar(p, T.S.HEAD, "classe.75.necromancer.cabeca")
	ve.call(str(p.equipment.get_item(T.S.CHEST).id) == "classe.1.%s.peito" % p.vocacao and p.max_hp == vida and p.equipment.total_stats() == stats, "os atributos não mudam")
	ve.call(str(p.visual.equipment.get_item(T.S.CHEST).id) == "classe.75.necromancer.peito", "o corpo mostra a aparência")
	ve.call(str(T.ids(p)[T.S.CHEST]) == "classe.75.necromancer.peito", "os outros jogadores recebem a aparência")
	T.usar(p, T.S.CHEST, "classe.500.druida.peito")
	ve.call(str(p.transmog[T.S.CHEST]) == "classe.75.necromancer.peito", "o que nunca teve não pode usar")
	T.usar(p, T.S.LEGS, "classe.75.necromancer.peito")
	ve.call(not p.transmog.has(T.S.LEGS), "peça de outro espaço não entra")
	p.equipment.equip(ItemDB.get_item("classe.10.%s.peito" % p.vocacao))
	ve.call(str(p.visual.equipment.get_item(T.S.CHEST).id) == "classe.75.necromancer.peito", "trocar a peça mantém a aparência")
	p.equipment.unequip(T.S.CHEST)
	ve.call(p.visual.equipment.get_item(T.S.CHEST) == null, "sem peça, sem aparência")
	p.equipment.equip(ItemDB.get_item("classe.10.%s.peito" % p.vocacao))
	p.save()
	p.transmog = {}
	p.visuais = {}
	p.reload()
	ve.call(str(p.transmog.get(T.S.HEAD, "")) == "classe.75.necromancer.cabeca" and p.visuais.has("classe.75.necromancer.peito") and str(p.visual.equipment.get_item(T.S.CHEST).id) == "classe.75.necromancer.peito", "volta igual do arquivo")
	T.usar(p, T.S.CHEST, "")
	ve.call(str(p.visual.equipment.get_item(T.S.CHEST).id) == "classe.10.%s.peito" % p.vocacao, "aparência original de volta")
	# a aba do menu
	for pc in ItemDB.Classe.PECAS:
		for nv in [25, 50, 75, 100]:
			for voc in ItemDB.Classe.ESTILOS:
				T._por(p.visuais, "classe.%d.%s.%s" % [nv, voc, pc])
	T.usar(p, T.S.CHEST, "classe.75.necromancer.peito")
	var menu = load("res://scripts/world/teste_vestir.gd")._acha(tree.root, "abrir", "_paginas")
	menu.abrir("transmog")
	await tree.create_timer(1.5).timeout
	var pg = menu._transmog
	ve.call(pg != null and pg._grade.get_child_count() == T.lista(p, T.S.CHEST).size(), "a grade mostra tudo que tem (%d)" % T.lista(p, T.S.CHEST).size())
	ve.call(pg._conjunto.visible, "oferece vestir o conjunto inteiro")
	pg._vestir_conjunto()
	ve.call(range(7).all(func(i): return str(p.transmog.get(T.ESPACOS[i], "")).begins_with("classe.75.necromancer.")) and not pg._conjunto.visible, "veste o conjunto inteiro")
	pg.faltando = true
	pg.atualizar()
	ve.call(pg._grade.get_child_count() == T.todas(T.S.CHEST).size() and pg._grade.get_child_count() > 40, "mostra também as que faltam (%d)" % pg._grade.get_child_count())
	if saida != "":
		await tree.create_timer(4.0).timeout
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg(saida + "/transmog.jpg", 0.92)
	pg._limpar()
	ve.call(p.transmog.is_empty(), "volta tudo ao original")
	menu.toggle()
	print("TRANSMOG %s" % ("OK" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()
