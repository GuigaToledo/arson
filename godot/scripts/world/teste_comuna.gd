extends RefCounted
## --teste-comuna: encomendas, reputação, feira, correio, obras, guildas, invasão e arena, com o serviço do servidor rodando aqui mesmo.
## Com --saida=<pasta>, fotografa cada aba do painel.

const Cv := preload("res://scripts/game/cidade_viva.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(2.5).timeout
	var p: Player = ilha.player
	var ok := {}
	Chars.nome = "Ana Teste"
	p.level = 80
	p.cidade = {}
	p.prof = {"mineracao": 60000, "corte": 60000, "cultivo": 20000, "criacao": 20000}
	p.gold = 500000
	p.loot = {}
	# encomendas: iguais ao reabrir, pagam e contam reputação uma vez só
	var l := Cv.encomendas(p)
	var l2 := Cv.encomendas(p)
	ok["encomendas"] = l.size() == 3 and str(l) == str(l2)
	for e in l:
		print("COMUNA encomenda: %s pede %d %s por %d de ouro, %d xp de %s, rep %d" % [e.quem, e.q, e.id, e.ouro, e.xp, e.nome_prof, e.rep])
	ok["sem material"] = Cv.entregar(p, 0).begins_with("Faltam") and Cv.rep(p) == 0
	p.add_loot(l[0].id, int(l[0].q) + 3)
	var ouro: int = p.gold
	print("COMUNA ", Cv.entregar(p, 0))
	ok["entrega"] = p.gold == ouro + int(l[0].ouro) and Cv.rep(p) == int(l[0].rep) and int(p.loot.get(l[0].id, 0)) == 3 and Cv.entregar(p, 0).contains("já foi")
	p.cidade["rep"] = 500
	ok["desconto"] = Cv.rank(p) == 3 and Cv.com_desconto(p, 1000) == 960
	# feira
	var f := Cv.feira(p)
	ouro = p.gold
	print("COMUNA feira: ", f.map(func(x): return "%s x%d por %d" % [x.id, x.q, x.preco]), " ", Cv.comprar_na_feira(p, 0, 99))
	ok["feira"] = f.size() >= 4 and int(p.loot.get(f[0].id, 0)) >= int(f[0].q) and p.gold == ouro - Cv.com_desconto(p, int(f[0].preco)) * int(f[0].q) and Cv.comprar_na_feira(p, 0, 1).contains("acabou")
	# salva e volta
	p.save()
	p.cidade = {}
	p.reload()
	ok["salvo"] = Cv.rep(p) == 500 and Cv.encomendas(p)[0].feita
	p.level = 80
	# serviço do servidor
	var s = load("res://scripts/net/comuna.gd").new()
	s.gravar = false
	var hora := [1000000]
	s.agora_fn = func(): return hora[0]
	var r: Dictionary = s.processar("Ana Teste", {"op": "enviar", "para": "beto", "txt": "Oi [b]", "ouro": 50, "k": "m", "x": "min_cobre", "q": 5})
	var ruim: Dictionary = s.processar("Ana Teste", {"op": "enviar", "para": "beto", "k": "m", "x": "nao_existe", "q": 5})
	var cx: Array = s.processar("BETO", {"op": "caixa"}).cartas
	var roubo: Dictionary = s.processar("Caco", {"op": "pegar", "id": r.id})
	var peg: Dictionary = s.processar("Beto", {"op": "pegar", "id": r.id})
	ok["correio"] = r.ok and not ruim.ok and cx.size() == 1 and not roubo.ok and peg.ok and int(peg.carta.q) == 5 and str(peg.carta.txt) == "Oi (b)" and not s.processar("Beto", {"op": "pegar", "id": r.id}).ok
	s.processar("Ana Teste", {"op": "enviar", "para": "beto", "ouro": 70})
	hora[0] += 31 * 86400
	s.processar("Beto", {"op": "caixa"})
	var volta: Array = s.processar("Ana Teste", {"op": "caixa"}).cartas
	ok["carta volta"] = volta.size() == 1 and int(volta[0].ouro) == 70
	var g0: Dictionary = s.processar("Ana Teste", {"op": "doar", "x": "min_cobre", "q": 10})
	for i in 40:
		for x in ["tora_salgueiro", "papiro_1", "ouro"]:
			s.processar("Beto", {"op": "doar", "x": x, "q": 5000})
	ok["obra"] = not g0.ok and int(s.ativa.get("silo", 0)) == hora[0] + 3 * 86400 and int(s.obra.i) == 1
	var a: Dictionary = s.processar("Ana Teste", {"op": "g_criar", "nome": "Os Corvos", "sigla": "crv"})
	s.processar("Ana Teste", {"op": "g_convidar", "para": "Beto"})
	var gid: String = s.guildas.keys()[0]
	var fur: Dictionary = s.processar("Caco", {"op": "g_aceitar", "id": gid})
	var ace: Dictionary = s.processar("beto", {"op": "g_aceitar", "id": gid})
	s.processar("Beto", {"op": "g_ouro", "q": 60000})
	var tira: Dictionary = s.processar("Beto", {"op": "g_tirar", "para": "Ana Teste"})
	ok["guilda"] = a.ok and not fur.ok and ace.ok and not tira.ok and int(ace.geral.guilda.membros.size()) == 2 and int(s.resumo("Beto").guilda.nivel) == 2
	Cv.receber(s.resumo("Beto"))
	ok["bonus"] = is_equal_approx(Cv.xp_monstros(), 1.02) and is_equal_approx(Cv.pressa_fazenda(), 1.2)
	s.processar("Ana Teste", {"op": "arena", "ondas": 7, "nivel": 80})
	ok["marcas"] = s.processar("Beto", {"op": "arena"}).marcas == [["Ana Teste", 7, 80]]
	# eventos: arena e invasão com um servidor de mentira
	var falso := Falso.new()
	ilha.add_child(falso)
	falso.remotes = {"u1": p}
	falso.world = p.get_parent()
	var adm = load("res://scripts/net/servidor_admin.gd").new()
	adm.rede = falso
	falso.admin = adm
	var ev = load("res://scripts/net/eventos.gd").new()
	ev.adm = adm
	ilha.add_child(ev)
	ev.set_process(false)
	var lug: Vector2 = ev.entrar_arena("u1")
	p.global_position = Iso.to_screen(lug)
	p.immortal_t = 9999.0
	var ondas := 0
	for i in 200:
		ev._luta("u1", 0.5)
		if not ev._arena.has("u1"):
			break
		if int(ev._arena.u1.onda) > ondas:
			ondas = int(ev._arena.u1.onda)
			await tree.process_frame
			for m in ev._arena.u1.vivos:
				m.dead = true
		if ondas >= 6:
			break
	ev.sair_arena("u1")
	ok["arena"] = ondas == 6 and falso.saiu.any(func(e): return str(e.get("op", "")) == "arena_fim" and int(e.ondas) == 6) and lug == Vector2(26, 14)
	p.global_position = Iso.to_screen(ev.PORTAO + Vector2(0, -6))
	ok["invasao chama"] = ev.comecar_invasao()
	for i in 400:
		ev._invasao(0.5)
		if ev._inv.is_empty():
			break
		if not ev._inv.vivos.is_empty():
			await tree.process_frame
			for m in ev._inv.vivos:
				m.dead = true
	ok["invasao"] = falso.saiu.any(func(e): return str(e.get("op", "")) == "invasao" and int(e.ondas) == 4)
	# o ataque à vila do treinamento: 5 bandidos perto do portão norte, uma leva por vez, que some no fim do prazo
	var Vila = load("res://scripts/game/vila.gd")
	p.global_position = Iso.to_screen(Vila.ponto("chegada"))
	ev.atacar_vila("u1")
	ev.atacar_vila("u1")
	var leva: Array = ev._vila.u1.vivos if ev._vila.has("u1") else []
	ok["vila"] = leva.size() == 5 and leva.all(func(m): return m.mtype == "bandido_novato" and Vila.na_ilha(Iso.to_grid(m.global_position)))
	ev._vilas(200.0)
	ok["vila acaba"] = ev._vila.is_empty()
	var antes: int = p.gold
	print("COMUNA ", Cv.premio_invasao(p, 4, 80), " | ", Cv.premio_arena(p, 6))
	ok["premios"] = p.gold > antes and int(p.cidade.arena) == 6
	ev.queue_free()
	# painel
	var painel = load("res://scripts/ui/cidade_painel.gd").inst
	painel.servico_local = s
	Chars.nome = "Ana Teste"
	s.processar("Beto", {"op": "enviar", "para": "Ana Teste", "txt": "Obrigado pela ajuda ontem!", "ouro": 250})
	for m in tree.get_nodes_in_group("monsters"):
		if m.has_meta("evento"):
			m.queue_free()
	for aba in ["mural", "obra", "feira", "correio", "guilda", "arena"]:
		painel.abrir(aba)
		await tree.create_timer(0.6).timeout
		for arg in OS.get_cmdline_user_args():
			if str(arg).begins_with("--saida="):
				await RenderingServer.frame_post_draw
				ilha.get_viewport().get_texture().get_image().save_jpg("%s/cid_%s.jpg" % [str(arg).split("=", true, 1)[1], aba], 0.9)
	ok["painel"] = painel.aberto() and painel._cartas.size() >= 1
	# amigos VIP: quem está no jogo, quem saiu e quem nunca foi visto
	var no_jogo := {"beto": ["Beto", 91], "ana teste": ["Ana Teste", 80]}
	s.online_fn = func() -> Dictionary: return no_jogo
	ok["vip nomes"] = painel.por_amigo("x").begins_with("Escreva") and painel.por_amigo("beto").contains("entrou") and painel.por_amigo("BETO").contains("já está") and painel.por_amigo("Zeca").contains("entrou")
	painel.abrir("amigos", ["amigos", "correio"])
	await tree.create_timer(0.5).timeout
	ok["vip online"] = bool(painel._vip.beto[1]) and int(painel._vip.beto[2]) == 91 and not painel._vip.has("zeca") and painel._col.get_child_count() >= 4
	no_jogo.erase("beto")
	hora[0] += 7200
	painel._ver_amigos()
	await tree.create_timer(0.3).timeout
	ok["vip saiu"] = not bool(painel._vip.beto[1]) and painel._ha_quanto(hora[0] - int(painel._vip.beto[3])) == "há 2 h"
	p.save()
	p.cidade = {}
	p.reload()
	ok["vip salvo"] = painel.amigos(p).size() == 2
	painel.tirar_amigo("ZECA")
	ok["vip tira"] = painel.amigos(p) == ["beto"]
	# correio pelo baú da casa: a mercadoria vai direto para ele
	s.processar("Beto", {"op": "enviar", "para": "Ana Teste", "k": "m", "x": "min_cobre", "q": 7})
	HouseStore.donas = [HouseStore.CASA_PRESENTE]
	HouseStore.saque = {}
	painel.abrir("correio", ["correio", "amigos"], true)
	await tree.create_timer(0.5).timeout
	var cobre: Array = painel._cartas.filter(func(c): return str(c.x) == "min_cobre")
	var antes_bau: int = int(p.loot.get("min_cobre", 0))
	if not cobre.is_empty():
		painel._pegar(int(cobre[0].id), true)
	await tree.create_timer(0.4).timeout
	ok["correio no bau"] = int(HouseStore.saque.get("min_cobre", 0)) == 7 and int(p.loot.get("min_cobre", 0)) == antes_bau
	painel.fechar()
	print("COMUNA ", ok)
	print("COMUNA ", "OK" if ok.values().all(func(v): return v) else "FALHOU: %s" % str(ok.keys().filter(func(k): return not ok[k])))
	tree.quit()


class Falso extends Node:
	var remotes := {}
	var world: Node
	var admin
	var saiu := []
	var _pedidos = self
	func quem(u): return remotes.get(u)
	func send_to(_u, e): saiu.append(e)
	func marca_da_arena(_n, _o, _v): pass
