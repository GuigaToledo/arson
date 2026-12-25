extends RefCounted
## Conferência dos baús de casa valendo em todo o jogo (--teste-baus): contagem, gasto, missões, NPCs, oficinas,
## quem não tem casa e a gravação dos dois arquivos, até com o jogo fechado no meio. Com janela, fotos em user://baus.

const Posses := preload("res://scripts/game/posses.gd")
const Quests := preload("res://scripts/game/quests.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Marcenaria := preload("res://scripts/game/marcenaria.gd")
const Couro := preload("res://scripts/game/couro.gd")
const Construcoes := preload("res://scripts/game/construcoes.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Runas := preload("res://scripts/game/runas.gd")
const ARQ := "user://teste_baus.cfg"


## O que está gravado no disco: [baú, personagem].
static func _disco() -> Array:
	var b := ConfigFile.new()
	var c := ConfigFile.new()
	b.load(ARQ)
	c.load(Chars.path())
	return [{"ouro": b.get_value("casa", "ouro", 0), "saque": b.get_value("casa", "saque", {}), "itens": b.get_value("casa", "itens", []), "bancada": b.get_value("casa", "bancada", false)},
		{"ouro": c.get_value("jogador", "ouro", 0), "saque": c.get_value("jogador", "saque", {}), "itens": c.get_value("jogador", "bolsa", [])}]


static func _memoria(p) -> Array:
	return [{"ouro": HouseStore.ouro, "saque": HouseStore.saque.duplicate(), "itens": HouseStore.itens.duplicate(), "bancada": HouseStore.bancada},
		{"ouro": p.gold, "saque": p.loot.duplicate(), "itens": p.bag.duplicate()}]


## Põe o jogador e o baú num estado conhecido, já gravado.
static func _por(p, ouro_p: int, loot: Dictionary, ouro_b: int, saque: Dictionary, itens := [], casa := true) -> void:
	p.gold = ouro_p
	p.loot = loot.duplicate()
	p.bag = []
	HouseStore.donas = ["casa_10"] if casa else []
	HouseStore.ouro = ouro_b
	HouseStore.saque = saque.duplicate()
	HouseStore.itens = itens.duplicate()
	HouseStore.bancada = false
	HouseStore.gravar_com(p)


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	var janela := DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("user://baus")
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	p.immortal_t = 9000.0
	p.level = 200
	p.xp = Rules.xp_to_reach(200)
	p.task = {}
	p.premios = []
	p.fazenda = {}
	p.plantio = {}
	for sl in EquipSlot.all():
		p.equipment.unequip(sl)
	for pr in ["criacao", "cultivo", "alfaiataria", "ferraria", "marcenaria", "joalheria", "encadernacao", "curtume", "mineracao", "corte"]:
		p.prof[pr] = 5000000
	DirAccess.remove_absolute(ARQ)
	HouseStore.arquivo = ARQ
	HouseStore._lido = ""
	HouseStore.carregar()
	var ruins := []
	var confere := func(nome: String, certo: bool, extra = "") -> void:
		print("BAUS ", nome, " ", "certo" if certo else "FALHOU ", "" if certo else extra)
		if not certo:
			ruins.append(nome)
	var foto := func(nome: String) -> void:
		if janela:
			await tree.create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_jpg("user://baus/%s.jpg" % nome, 0.93)
	var igual := func() -> bool: return _disco() == _memoria(p)

	# contagem somada
	_por(p, 100, {"osso": 4}, 500, {"osso": 8, "teia_1": 3})
	confere.call("contagem", Posses.ouro(p) == 600 and Posses.quantos(p, "osso") == 12 and Posses.quantos(p, "teia_1") == 3 and Posses.quantos(p, "couro_troll") == 0 and Posses.texto(p, "osso") == "12 (8 no baú)")
	# gasto dos dois lados: primeiro o que está com o personagem
	confere.call("gasto dos dois", Posses.trocar(p, 350, {"osso": 6}) and p.gold == 0 and HouseStore.ouro == 250 and not p.loot.has("osso") and int(HouseStore.saque.osso) == 6 and igual.call(), _memoria(p))
	confere.call("gasto só do personagem", Posses.trocar(p, 0, {}, func():
		p.gold = 50
		return true) and Posses.pagar(p, 20) and p.gold == 30 and HouseStore.ouro == 250 and igual.call())
	# falta: nada muda, na memória nem no disco
	var antes := _memoria(p)
	var negou := not Posses.pagar(p, 281) and not Posses.gastar(p, "osso", 7) and not Posses.trocar(p, 10, {"osso": 1, "teia_1": 4}) and not Posses.pagar(p, -5) and not Posses.gastar(p, "osso", -5)
	confere.call("falta não mexe", negou and _memoria(p) == antes and _disco() == antes, _memoria(p))
	# entrega que não coube desfaz tudo, e o que ela pôs no caminho também some
	var desfez := not Posses.trocar(p, 200, {"osso": 5}, func():
		p.add_loot("teia_1", 9)
		HouseStore.transbordar_saque("teia_1", 9)
		return false)
	confere.call("sem espaço desfaz", desfez and _memoria(p) == antes and _disco() == antes and p.segura_save == 0 and HouseStore.segura == 0, _memoria(p))

	# fechar no meio: o personagem foi gravado e o baú não
	_por(p, 0, {}, 900, {"osso": 10})
	var velho := FileAccess.get_file_as_bytes(ARQ)
	Posses.trocar(p, 400, {"osso": 4}, func(): return p.add_loot("teia_1", 2))
	var f := FileAccess.open(ARQ, FileAccess.WRITE)
	f.store_buffer(velho)
	f.close()
	HouseStore._lido = ""
	HouseStore.carregar()
	var n1 := HouseStore.troca
	var honrou: bool = HouseStore.ouro == 500 and int(HouseStore.saque.osso) == 6 and int(p.loot.get("teia_1", 0)) == 2 and igual.call()
	HouseStore._lido = ""
	HouseStore.carregar()
	confere.call("fechar no meio", honrou and HouseStore.ouro == 500 and int(HouseStore.saque.osso) == 6 and HouseStore.troca == n1, _memoria(p))
	# o recibo já usado não vale de novo, mesmo com outras trocas no meio
	HouseStore.mover_ouro(p, -100)
	HouseStore.mover_ouro(p, 100)
	Posses.pagar(p, 50)
	HouseStore._lido = ""
	HouseStore.carregar()
	confere.call("recibo vale uma vez", HouseStore.ouro == 450 and p.gold == 0 and igual.call(), _memoria(p))
	# outra janela do jogo gastou o ouro do baú
	var fora := ConfigFile.new()
	fora.load(ARQ)
	fora.set_value("casa", "ouro", 10)
	fora.save(ARQ)
	confere.call("duas janelas", not Posses.pagar(p, 300) and HouseStore.ouro == 10 and Posses.pagar(p, 10) and Posses.ouro(p) == 0 and igual.call(), _memoria(p))

	# guardar tudo: o vestido, a comida e o cantil ficam; o resto vai de uma vez, e a janela mostra tudo sem busca
	_por(p, 0, {"osso": 4, "teia_1": 7, "pao": 3}, 0, {"osso": 1})
	var roupa: String = ItemDB.Classe.id_de(1, "arcanista", "peito")
	var solto: String = ItemDB.Classe.id_de(25, "arcanista", "peito")
	p.bag = [roupa, solto]
	p.equipment.equip(ItemDB.get_item(roupa))
	confere.call("conta o que guarda", HouseStore.quantos_guarda(p, true) == 1 and HouseStore.quantos_guarda(p, false) == 2, [HouseStore.quantos_guarda(p, true), HouseStore.quantos_guarda(p, false), p.bag])
	HouseStore.guardar_tudo(p, true)
	HouseStore.guardar_tudo(p, false)
	confere.call("guardar tudo", p.bag == [roupa] and HouseStore.itens == [solto] and p.loot == {"pao": 3} and int(HouseStore.saque.osso) == 5 and int(HouseStore.saque.teia_1) == 7 and igual.call(), _memoria(p))
	for n in 260:
		HouseStore.saque["osso_%d" % n] = 2
	var bau = tree.get_first_node_in_group("casas")
	for h in tree.get_nodes_in_group("casas"):
		if h.id == "casa_10":
			bau = h
	bau.player = p
	p.global_position = bau.global_position + Vector2(30, 30)      # de longe a janela se fecha sozinha
	bau.abrir(p)
	bau._aba = "saque"
	bau._render()
	await tree.create_timer(1.0).timeout
	var vits: Array = bau._col.get_children().filter(func(x): return x.has_method("celulas"))
	var n_cel: int = vits.back().celulas().size() if not vits.is_empty() else -1
	confere.call("baú mostra tudo", n_cel == HouseStore.saque.size() + 1 and vits.back().find_children("*", "LineEdit", true, false).is_empty(), n_cel)
	await foto.call("bau_tudo")
	bau.fechar()

	# cantil: bebe, acaba, avisa e enche na beira da água; andar para outro lado larga
	p.cantil = 1
	p.sede = 5.0
	p._come_cd = 0.0
	p.beber()
	var bebeu: bool = p.sede == 100.0 and p.cantil == 0
	p.sede = 5.0
	p._come_cd = 0.0
	p.beber()
	confere.call("cantil acaba", bebeu and p.sede < 6.0 and p.cantil == 0, [p.sede, p.cantil])
	var poco = tree.get_first_node_in_group("agua_limpa")
	confere.call("poços no mapa", tree.get_nodes_in_group("agua_limpa").size() >= 4)
	p.global_position = Iso.to_screen(Iso.to_grid(poco.global_position) + Vector2(2.0, 1.2))
	await tree.create_timer(0.5).timeout
	p.sede = 90.0      # com sede ele beberia um gole assim que enchesse
	var foi: String = p.Cantil.encher(p)
	await tree.create_timer(2.2).timeout
	await foto.call("cantil_poco")
	await tree.create_timer(3.4).timeout
	confere.call("enche no poço", foi == "" and p.cantil == 10 and p.Cantil.de(p) == null, [foi, p.cantil, p.global_position])
	var margens := []
	for mg: Vector2 in [Vector2(300, 300), Vector2(265, 380), Vector2(200, 330)]:
		for raio in range(4, 60, 3):
			var a: Dictionary = p.Cantil.agua_perto(p, mg + Vector2(raio, 0))
			if not a.is_empty() and not bool(a.poco):
				margens.append(a.lugar)
				break
	confere.call("acha a margem", margens.size() >= 1, margens)
	if not margens.is_empty():
		p.cantil = 0
		p.global_position = Iso.to_screen(margens[0])
		await tree.create_timer(0.5).timeout
		foi = p.Cantil.encher(p)
		await tree.create_timer(1.9).timeout
		await foto.call("cantil_margem")
		await tree.create_timer(3.0).timeout
		confere.call("enche na margem", foi == "" and p.cantil == 10, [foi, p.cantil])
		p.cantil = 3
		p.Cantil.encher(p)
		await tree.create_timer(0.8).timeout
		p.target = p.global_position + Vector2(0, 300)
		await tree.create_timer(0.4).timeout
		confere.call("andar larga o cantil", p.cantil == 3 and p.Cantil.de(p) == null, p.cantil)
		p.target = null
	for sl in EquipSlot.all():
		p.equipment.unequip(sl)

	# uma receita de cada oficina, com o material dividido: um pouco com o personagem e o resto no baú
	p.ferramentas = ["picareta", "machado", "martelo", "laco", "tesoura", "pilao", "pena_tinta", "kit_joalheiro", "aula_uniao", "aula_papel", "aula_escrita"]
	var kit: Dictionary = Construcoes.KITS["criadouro"]
	var met := Ferraria.metal_do_conjunto(1)
	var mj := Joalheria.metal(1)
	var mad := Marcenaria.madeira_do_conjunto(1)
	var fx: int = Aranhas.faixa_do_conjunto(1)
	var fl: int = Livros.faixa_do_conjunto(1)
	var item := func() -> int: return p.bag.size() + HouseStore.itens.size()
	var mat := func(id: String) -> int: return Posses.quantos(p, id)
	var receitas := [
		["forja", {"min_" + met: 6}, func(): return Ferraria.fundir(p, met, 99), mat.bind("lingote_" + met), 2],
		["bigorna", {"lingote_" + met: 3, str(Ferraria.FAIXAS[met][2]): 2}, func(): return Ferraria.forjar(p, 1, Ferraria.PECAS[0]), item, 1],
		["corpo de metal", {"lingote_" + met: 3}, func(): return Ferraria.varinha(p, 1), mat.bind("varinha_" + met), 1],
		["anel", {"lingote_" + mj: 2, "gema_quartzo" if Joalheria.GEMAS.has("quartzo") else "gema_" + str(Joalheria.GEMAS.keys()[0]): 1}, func(): return Joalheria.criar(p, 1, false, ["quartzo" if Joalheria.GEMAS.has("quartzo") else str(Joalheria.GEMAS.keys()[0])]), item, 1],
		["foco", {"lingote_" + mj: 1, "gema_rubi": 1}, func(): return Joalheria.criar_foco(p, 1, "rubi"), mat.bind("foco_" + mj), 1],
		["serraria", {"tora_" + mad: Marcenaria.TORAS}, func(): return Marcenaria.serrar(p, 1), mat.bind("varinha_" + mad), 1],
		["união", {"varinha_" + mad: 1, "foco_" + mj: 1}, func(): return Marcenaria.fazer(p, 1), item, 1],
		["curtume", {"pelecrua_1": 3, "pele_lobo": 1}, func(): return Couro.curtir(p, 1, 9), mat.bind("curtido_1"), 2],
		["kit de criadouro", {"tora_salgueiro": int(kit.toras), "curtido_1": 1, "curtido_30": int(kit.couro) - 1}, func(): return Construcoes.fazer_kit(p, "criadouro"), mat.bind(str(kit.id)), 1],
		["pilão", {"papiro_1": 3}, func(): return Livros.moer(p, 1, 1), mat.bind("fibra_1"), 2],
		["prensa", {"fibra_1": 2}, func(): return Livros.prensar(p, 1, 1), mat.bind("folha_1"), 1],
		["livro", {"folha_%d" % fl: Livros.FOLHAS_LIVRO, Couro.curtido(fl): 1}, func(): return Livros.montar(p, 1), item, 1],
		["plantação", {"semente_1": 1}, func(): return Livros.plantar(p, 1), func(): return Livros._plantio(p, 0).canteiros.size(), 1],
		["criadouro", {"colmeia_1": 1}, func(): return Aranhas.por_colmeia(p, 1), func(): return Aranhas._fazenda(p, 0).colmeias.size(), 1],
		["tear", {"teia_1": Aranhas.TEIAS_POR_TECIDO}, func(): return Aranhas.tecer(p, 1, 9), mat.bind("tecido_1"), 1],
		["corte", {"tecido_%d" % fx: int(Aranhas.PECAS[0][2])}, func(): return Aranhas.cortar(p, 1, Aranhas.PECAS[0]), item, 1],
		["runa", {Runas.frag("fogo", 1): 4}, func(): return Runas.fundir(p, "fogo", 1, -1), mat.bind(Runas.runa("fogo", 1, 0)), 1],
	]
	for r: Array in receitas:
		var gasta: Dictionary = r[1]
		var conta: Callable = r[3]
		# sem casa: o mesmo material no baú não vale
		_por(p, 0, {}, 0, gasta, [], false)
		var q0: int = conta.call()
		var parado := _memoria(p)
		var recusa := str(r[2].call())
		var nega: bool = _memoria(p) == parado and conta.call() == q0
		# com casa: metade com o personagem, o resto no baú
		var comigo := {}
		var la := {}
		for id in gasta:
			comigo[id] = int(gasta[id]) / 2
			la[id] = int(gasta[id]) - int(comigo[id])
			if int(comigo[id]) == 0:
				comigo.erase(id)
		_por(p, 0, comigo, 0, la)
		var msg := str(r[2].call())
		var gastou: bool = gasta.keys().all(func(id): return Posses.quantos(p, str(id)) == 0)
		var fez: bool = conta.call() - q0 == int(r[4])
		var gravou: bool = igual.call()
		# de novo, sem material: não sai nada
		var depois := _memoria(p)
		r[2].call()
		confere.call("oficina: " + str(r[0]), nega and gastou and fez and gravou and _memoria(p) == depois, [recusa, msg, nega, gastou, fez, gravou, _memoria(p)])

	# runa e página numa peça que está no baú, por escolha
	var elmo: String = Runas.unico("serie.1.%s.cabeca" % p.classe)
	var livro: String = Runas.unico("serie.1.%s.livro" % p.classe)
	_por(p, 0, {}, 0, {Runas.runa("fogo", 1, 0): 1, "folha_%d" % fl: Livros.FOLHAS_PAGINA}, [elmo, livro])
	var m1 := Runas.gravar(p, elmo, "fogo", 1, 0)
	var m2 := Livros.escrever(p, livro, "alvo")
	confere.call("runa e página no baú", m1.begins_with("Gravado") and m2.begins_with("Escrito") and p.bag.is_empty() and HouseStore.itens.size() == 2 and Runas.runas_de(HouseStore.itens[0]).size() == 1
		and Livros.paginas_de(HouseStore.itens[1]) == ["alvo"] and HouseStore.saque.is_empty() and igual.call(), [m1, m2, _memoria(p)])

	# NPCs
	var dlg := NpcDialog.inst
	var gente := {}
	for n in tree.get_nodes_in_group("npcs"):
		gente[str(n.display_name).get_slice(",", 0).get_slice(" ", 0)] = n
	dlg.open(gente["Borin"], p)
	_por(p, 50, {}, 5000, {})
	p.ferramentas.erase("martelo")
	dlg._comprar_martelo()
	confere.call("ferramenta", p.ferramentas.has("martelo") and p.gold == 0 and HouseStore.ouro == 5050 - Ferraria.PRECO and igual.call(), _memoria(p))
	_por(p, 1000, {}, 5000, {})
	dlg._comprar_bancada()
	confere.call("bancada", HouseStore.bancada and Posses.ouro(p) == 6000 - Joalheria.PRECO_BANCADA and igual.call(), _memoria(p))
	var peca := String(p.Series.id_de(1, p.classe, "cabeca"))
	_por(p, 0, {}, 300, {})
	dlg._buy_item(peca, 200)
	confere.call("equipamento", p.bag.size() == 1 and HouseStore.ouro == 100 and igual.call(), _memoria(p))
	dlg._buy_item(peca, 200)
	confere.call("sem ouro não leva", p.bag.size() == 1 and HouseStore.ouro == 100 and igual.call(), _memoria(p))
	# mochila cheia, sem casa: o ouro volta
	var tranqueira := {}
	for k in Loot.DATA.keys():
		if tranqueira.size() >= p.espacos():
			break
		if k != "semente_1":
			tranqueira[k] = 1
	_por(p, 500, tranqueira, 0, {}, [], false)
	dlg._buy_item(peca, 200)
	dlg._comprar_semente(1, 5)
	confere.call("cheia e sem casa", p.gold == 500 and p.bag.is_empty() and not p.loot.has("semente_1") and igual.call(), p.gold)
	_por(p, 500, tranqueira, 0, {})
	dlg._buy_item(peca, 200)
	confere.call("cheia com casa vai ao baú", p.gold == 300 and HouseStore.itens.size() == 1 and p.bag.is_empty() and igual.call(), p.gold)
	_por(p, 5, {}, 1000, {})
	var vida := p.hp_pot
	dlg._buy("hp", 5)
	confere.call("poções", p.hp_pot == vida + 5 and Posses.ouro(p) == 1005 - 5 * dlg.preco_pocao() and igual.call())
	_por(p, 0, {"osso": 2}, 0, {"osso": 8}, [elmo])
	dlg.close()
	dlg.open(gente["Brann"], p)
	dlg._sell_all()
	confere.call("vender tudo não toca no baú", not p.loot.has("osso") and int(HouseStore.saque.osso) == 8 and HouseStore.itens == [elmo] and p.gold == 2 * Loot.preco("osso") and igual.call(), _memoria(p))
	dlg._sell_bau("osso", 3)
	confere.call("vender do baú", int(HouseStore.saque.osso) == 5 and p.gold == 5 * Loot.preco("osso") and igual.call(), _memoria(p))
	dlg.close()
	_por(p, 0, {}, 0, {str(p.Comida.PADARIA[0][0]): 1})
	p.saciedade = 0.0
	confere.call("comida do baú", p.comer(str(p.Comida.PADARIA[0][0])) and HouseStore.saque.is_empty() and p.saciedade > 0.0 and not p.comer(str(p.Comida.PADARIA[0][0])) and igual.call())

	# missões: só com o que está no baú
	dlg.open(gente["Elyra"], p)
	for tipo: String in ["coletar", "mista"]:
		p.task = {"type": "rato", "kind": "coletar", "item": "rabo_rato", "need": 6, "count": 0} if tipo == "coletar" else {"type": "rato", "item": "rabo_rato", "need": 8, "count": 8, "need_item": 6, "count_item": 0}
		var tarefa: Dictionary = p.task.duplicate()
		_por(p, 0, {}, 0, {"rabo_rato": 9}, [], false)
		var sem: bool = not Quests.completa(p.task, p)
		dlg._task()
		sem = sem and p.task == tarefa and int(HouseStore.saque.rabo_rato) == 9
		_por(p, 0, {"rabo_rato": 1}, 0, {"rabo_rato": 4})
		var pouco: bool = Quests.juntou(p.task, p) == 5 and not Quests.completa(p.task, p) and Quests.hud(p.task, p).contains("5/6") and Quests.hud(p.task, p).contains("(4 no baú)")
		_por(p, 0, {"rabo_rato": 1}, 0, {"rabo_rato": 8})
		var feitas := p.quests_done
		dlg._task()
		var paga: bool = p.task.is_empty() and p.gold > 0 and not p.loot.has("rabo_rato") and int(HouseStore.saque.rabo_rato) == 3 and p.quests_done > feitas and igual.call()
		var g := p.gold
		p.premios = []
		confere.call("missão " + tipo, sem and pouco and paga and p.gold == g, [sem, pouco, paga, _memoria(p)])
	dlg.close()

	# fotos
	if janela:
		DayNight.force = 0.25
		p.ferramentas = ["picareta", "machado", "aula_uniao"]
		_por(p, 320, {"osso": 4, "lingote_cobre": 3, "pano_rasgado": 1, "rabo_rato": 1, "min_cobre": 5}, 4500, {"osso": 8, "lingote_cobre": 9, "pano_rasgado": 6, "rabo_rato": 4, "min_cobre": 40, "gema_quartzo": 2, "gema_rubi": 1}, [elmo, livro])
		p.task = Quests.tarefa_de(JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))[0])
		p.task.count = 3
		await foto.call("hud")
		dlg.open(gente["Borin"], p)
		dlg._tab = "oficio"
		dlg._render("")
		await foto.call("loja")
		dlg.close()
		dlg.open(gente["Brann"], p)
		dlg._tab = "vender"
		dlg._render("")
		await foto.call("vender")
		dlg.close()
		dlg.open(gente["Elyra"], p)
		await foto.call("missao")
		dlg.close()
		p.ferramentas.append("martelo")
		for tipo: String in ["bigorna", "forja", "runa"]:
			var of: Array = tree.get_nodes_in_group("oficinas").filter(func(o): return o.tipo == tipo)
			p.global_position = of[0].global_position + Vector2(0, 40)
			await tree.create_timer(1.0).timeout
			of[0].abrir(p)
			of[0]._ordem = 1
			if tipo == "runa":
				of[0].elemento = "fogo"
			of[0]._render("")
			await foto.call(tipo)
			of[0].fechar()

	print("BAUS ok" if ruins.is_empty() else "BAUS FALHOU %s" % [ruins])
	tree.quit()
