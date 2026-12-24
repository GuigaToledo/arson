extends RefCounted
## Fotos e conferência dos menus de loja, missão e conversa (--teste-menus [--so=nome]): abre cada aba de cada dono e grava em user://menus.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	var dlg: NpcDialog = NpcDialog.inst
	DirAccess.make_dir_recursive_absolute("user://menus")
	var so := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--so="):
			so = str(a).get_slice("=", 1)
	p.immortal_t = 900.0
	p.level = 60
	p.xp = Rules.xp_to_reach(60)
	p.gold = 1254300
	p.loot = {"gosma_verde": 34, "osso": 120, "pele_lobo": 18, "coroa_goblin": 1, "min_cobre": 45, "min_ferro": 12, "lingote_cobre": 8, "tora_salgueiro": 22, "pao": 3, "queijo": 2, "papiro_1": 40, "folha_1": 15, "teia_1": 9, "cranio": 4, "olho_ciclope": 2, "gema_rubi": 1, "asa_morcego": 7, "dente_orc": 6}
	p.bag = ["chapeu_aprendiz", "elmo_ferro", p.Series.id_de(3, "agua", "peito"), p.Series.id_de(6, p.classe, "cajado")]
	p.premios = []
	p.task = {}
	var gente := {}
	for n in tree.get_nodes_in_group("npcs"):
		gente[str(n.display_name).get_slice(",", 0)] = n
	var foto := func(nome: String) -> void:
		if so != "" and not nome.contains(so):
			return
		if DisplayServer.get_name() == "headless":
			await tree.create_timer(0.1).timeout
			return
		await tree.create_timer(1.9).timeout
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("user://menus/%s.jpg" % nome, 0.92)
	var falhas := 0
	for q in ["Brann", "Borin", "Joana", "Dona Berta", "Corvin", "Zaira", "Tobias", "Aveline", "Elyra", "Lira"]:
		if not gente.has(q):
			print("MENUS sem ", q)
			falhas += 1
			continue
		dlg.open(gente[q], p)
		var abas: Array = dlg._abas()
		for a in abas if not abas.is_empty() else [["", ""]]:
			if a[0] != "":
				dlg._tab = a[0]
			dlg._render("")
			await foto.call("%s_%s" % [q.replace(" ", "_").to_lower(), a[0]])
			if dlg._col.get_child_count() < 2:
				print("MENUS vazio: ", q, " ", a[0])
				falhas += 1
		dlg.close()
	# missão em andamento, pronta, prêmios e a venda em lote pedindo confirmação
	dlg.open(gente["Elyra"], p)
	dlg._tab = "missao"
	dlg._task()
	p.task.count = int(p.task.need) / 2
	dlg._render("")
	await foto.call("elyra_andamento")
	p.task.count = p.task.need
	p.task.count_item = p.task.get("need_item", 0)
	dlg._render("")
	await foto.call("elyra_pronta")
	p.premios = ItemRewards.ofertas(p)
	p.task = {}
	dlg._tab = "premios"
	dlg._render("")
	await foto.call("elyra_premios")
	dlg.close()
	dlg.open(gente["Brann"], p)
	dlg._tab = "vender"
	dlg._confirmando = true
	dlg._render("")
	await foto.call("brann_confirmar")
	var antes: int = p.gold
	dlg._sell_all()
	if p.gold <= antes or p.loot.has("osso") or not p.loot.has("min_cobre"):
		print("MENUS venda em lote errada ", p.gold - antes, " ", p.loot)
		falhas += 1
	dlg.close()
	for n in tree.get_nodes_in_group("npcs"):
		if n.role in ["morador", "rei"] and (n.role == "rei" or not gente.has("feito")):
			if n.role == "morador":
				gente["feito"] = true
			dlg.open(n, p)
			dlg._conversar_morador()
			await foto.call(n.role)
			dlg.close()
	# leilão com uma casa de mentira
	p.loot["min_cobre"] = 40
	p.bag.append(p.Series.id_de(5, p.classe, "peito"))
	var pn = load("res://scripts/ui/leilao_painel.gd").new()
	pn.player = p
	ilha.add_child(pn)
	var casa = load("res://scripts/net/leilao_casa.gd").new()
	casa.gravar = false
	pn.casa_local = casa
	for v in [["i", p.Series.id_de(6, p.classe, "peito"), 1, 2400], ["i", p.Series.id_de(4, "agua", "cajado"), 1, 900], ["m", "gema_rubi", 5, 9000], ["m", "min_ferro", 60, 700]]:
		casa.processar("zz:Zed", "Zed", {"op": "vender", "k": v[0], "x": v[1], "q": v[2], "p": v[3]})
	casa.processar(pn._dono(), "Teste", {"op": "vender", "k": "m", "x": "min_cobre", "q": 10, "p": 80})
	pn.toggle()
	await tree.create_timer(0.3).timeout
	for a in ["comprar", "vender", "meus"]:
		pn._aba = a
		pn._render()
		await foto.call("leilao_" + a)
	pn._aba = "vender"
	pn._escolher("m", "min_cobre")
	await foto.call("leilao_anuncio")
	pn.toggle()
	# troca com alguém de mentira
	var tr = load("res://scripts/ui/trade_panel.gd").new()
	tr.player = p
	ilha.add_child(tr)
	tr.set_process(false)
	tr.convite_nome = "Fulano"
	tr.texto_pedido = "Fulano quer trocar com você"
	tr._mostrar_pedido()
	await foto.call("troca_pedido")
	tr._sumir_pedido()
	tr.nome_parceiro = "Fulano"
	tr.parceiro = "falso"
	tr.aberta = true
	tr.deles_rev = 1
	tr.minha = {"itens": [p.bag[0]], "saque": {"min_cobre": 10}, "ouro": 500}
	tr.deles = {"itens": [p.Series.id_de(6, p.classe, "cabeca")], "saque": {"gema_rubi": 2}, "ouro": 1200}
	tr._montar_janela()
	await foto.call("troca")
	tr.ele_pronto = true
	tr.eu_pronto = true
	tr._render()
	await foto.call("troca_pronta")
	tr._sumir_janela()
	tr.aberta = false
	tr.queue_free()
	# baú da casa: à venda e já comprada
	for c in tree.get_nodes_in_group("casas"):
		c.player = p
		c.set_process(false)
		HouseStore.donas = []
		c.abrir(p)
		await foto.call("casa_venda")
		HouseStore.donas = [c.id]
		HouseStore.itens = [p.Series.id_de(7, p.classe, "peito"), p.Series.id_de(8, p.classe, "livro")]
		HouseStore.saque = {"osso": 300, "min_ferro": 44}
		HouseStore.ouro = 56000
		for a in ["itens", "saque", "ouro"]:
			c._aba = a
			c._render()
			await foto.call("casa_" + a)
		c.fechar()
		break
	NpcDialog.talking = false
	for v in ilha.find_children("*", "Node", true, false).filter(func(x): return x.has_method("abrir_menu")):
		v.abrir_menu(p)
		await foto.call("viagem")
		v.fechar()
		break
	p.task = {"kind": "matar", "type": "rato", "item": "rabo_rato", "need": 8, "count": 3, "need_item": 6, "count_item": 2, "xp": 5, "ouro": 1, "titulo": "Caçada: Rato"}
	p.mochila_missao = {"ordem": 1, "feito": false}
	await foto.call("missoes_na_tela")
	print("MENUS OK" if falhas == 0 else "MENUS FALHOU %d" % falhas)
	tree.quit()
