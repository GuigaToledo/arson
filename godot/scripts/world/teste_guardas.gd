extends RefCounted
## Teste (--teste-guardas): dois guardas em cada entrada, combate valendo na cidade e o guarda que luta e volta ao posto.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(3.0).timeout
	var p = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("GUARDAS %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	var posto_de := func(g) -> Vector2: return g._posto if g._posto != Vector2.INF else (g._caminho[-1] if not g._caminho.is_empty() else g.global_position)
	var guardas := []
	for n in tree.get_nodes_in_group("npc_corpos"):
		if n is Npc and n.guarda and n.display_name != "Rodolfo, o Vigia":      # o vigia da casa do jogador ronda outro lugar
			guardas.append(n)
	var entradas := {"vila norte": Vector2(418, 532.6), "vila sul": Vector2(418, 563.4), "vila oeste": Vector2(399.4, 544), "vila leste": Vector2(439.6, 544)}
	for d: Dictionary in CityData.lista("portoes"):
		entradas["portão %s" % str(d.vao.slice(0, 2))] = Vector2(float(d.vao[0]) + float(d.vao[2]) * 0.5, float(d.vao[1]) + float(d.vao[3]) * 0.5)
	for nome: String in entradas:
		var perto := guardas.filter(func(g): return Iso.to_grid(posto_de.call(g)).distance_to(entradas[nome]) <= 4.6)
		ve.call(perto.size() >= 2, "%s com %d guardas %s" % [nome, perto.size(), perto.map(func(g): return g.display_name)])
	for g in guardas:
		var gp := Iso.to_grid(posto_de.call(g))
		ve.call(ilha.map.walkable_grid(gp) and g.falas.size() > 0 and (Rect2(ilha.CIDADE).grow(3.0).has_point(gp) or Rect2(398, 530, 45, 37).has_point(gp)), "%s em %s" % [g.display_name, gp])
	# menus: cada serviço com a pessoa certa, e o guarda ensina o caminho
	var d = NpcDialog.inst
	var gente := {}
	for n in tree.get_nodes_in_group("npcs"):
		gente[str(n.display_name).get_slice(",", 0)] = n
	var botoes := func() -> Array: return d._lado.find_children("*", "Button", true, false).map(func(b): return b.text)
	var espera := {"Lívia": "Ver a feira", "Matias": "Ver a feira", "Anselmo": "Correio", "Tarek": "Encomendas do dia", "Lorde Aldric": "Obra da cidade", "Caetano": "Arena", "Elyra": "Guilda de jogadores", "Jorge": "Mural da cidade", "Dona Hilda": "", "Caio": ""}
	for quem: String in espera:
		if not gente.has(quem):
			ve.call(false, "%s existe" % quem)
			continue
		d.open(gente[quem], p)
		var tx: Array = botoes.call()
		var servico := tx.filter(func(t): return t in ["Ver a feira", "Correio", "Encomendas do dia", "Obra da cidade", "Arena", "Guilda de jogadores", "Mural da cidade"])
		ve.call(servico == ([espera[quem]] if espera[quem] != "" else []), "%s mostra %s" % [quem, servico])
	var painel = load("res://scripts/ui/cidade_painel.gd").inst
	d.open(gente["Lívia"], p)
	d._da_cidade("feira")
	ve.call(painel.aberto() and painel._so == ["feira"], "a feira abre só a feira")
	painel.fechar()
	for quem: String in ["Jorge", "Nestor"]:
		d.open(gente[quem], p)
		var ir: Array = d._col.find_children("*", "Button", true, false).filter(func(b): return b.text == "Levar-me até lá")
		ve.call(ir.size() == (21 if quem == "Jorge" else 8), "%s ensina %d lugares" % [quem, ir.size()])
	d.close()
	var pontos: Array = d.ONDE.map(func(o): return o[0])
	ve.call(pontos.all(func(n): return gente.has(n)), "todos da lista existem: faltam %s" % str(pontos.filter(func(n): return not gente.has(n))))
	# um guarda do portão sul vê um rato, luta e volta
	var gd = guardas.filter(func(g): return str(g.display_name).begins_with("Marcos"))[0]
	p.global_position = gd.global_position + Vector2(0, -330)
	for m in tree.get_nodes_in_group("monsters"):
		if m is Monster and not m.info.get("dummy", false) and Rules.gdist(m.global_position, gd.global_position) < 25.0:
			m.queue_free()
	await tree.create_timer(1.0).timeout
	var posto: Vector2 = gd.global_position
	var rato := Monster.new().configure("rato", posto + Vector2(330, 120), false, 5)
	ilha.entities.add_child(rato)
	var longe := 0.0
	for i in 120:
		await tree.create_timer(0.1).timeout
		longe = maxf(longe, gd.global_position.distance_to(posto))
		if not is_instance_valid(rato) or rato.dead:
			break
	ve.call(not is_instance_valid(rato) or rato.dead, "o guarda matou o rato (andou %d px)" % longe)
	for i in 120:
		if gd.global_position.distance_to(posto) < 12.0:
			break
		await tree.create_timer(0.1).timeout
	ve.call(gd.global_position.distance_to(posto) < 12.0, "voltou ao posto (a %d px)" % gd.global_position.distance_to(posto))
	# na cidade se luta: jogador e invocação de dentro, monstro dentro e fora
	p.global_position = Iso.to_screen(CityData.praca())
	ve.call(Rules.in_city(p.global_position) and not Rules.is_safe(p.global_position), "a cidade não é zona segura")
	ve.call(Rules.is_safe(Iso.to_screen(Vector2(418, 545))), "a vila dos iniciantes continua segura")
	for q: Vector2 in [Vector2(80, 0), Vector2(0, 90)]:
		var m := Monster.new().configure("rato", p.global_position + q, false, 60)
		ilha.entities.add_child(m)
		var h0: float = m.hp
		m.take_damage(7, p)
		ve.call(m.hp < h0, "dano do jogador na cidade")
		ve.call(m._valid_foe(p), "o monstro também pode atacar na cidade")
		m.queue_free()
	p.level = 300
	p.cds.clear()
	p.mp = p.max_mp
	var alvo := Monster.new().configure("rato", p.global_position + Vector2(200, 60), false, 80)
	ilha.entities.add_child(alvo)
	alvo.hp = 9.0e8
	alvo.max_hp = 9.0e8
	p.foe = alvo
	p._auto_summon()
	var feriu := false
	var antes: float = alvo.hp
	for i in 100:
		await tree.create_timer(0.1).timeout
		if tree.get_nodes_in_group("summons").size() > 0 and alvo.hp < antes:
			feriu = true
			break
	ve.call(feriu, "invocações %d ferem com o dono na cidade" % tree.get_nodes_in_group("summons").size())
	print("GUARDAS total falhas=%d %s" % [f.size(), "OK" if f.is_empty() else "FALHOU " + str(f)])
	tree.quit()
