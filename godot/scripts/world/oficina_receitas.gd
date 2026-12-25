extends RefCounted
## O que cada estação de ofício mostra na vitrine: receitas com o que precisa e o que você tem, o que está em andamento e os botões.
## `of` é a estação (oficina.gd). Sem class_name: quem usa faz preload.

const Posses := preload("res://scripts/game/posses.gd")
const Ferraria := preload("res://scripts/game/ferraria.gd")
const Joalheria := preload("res://scripts/game/joalheria.gd")
const Marcenaria := preload("res://scripts/game/marcenaria.gd")
const Runas := preload("res://scripts/game/runas.gd")
const Almas := preload("res://scripts/game/almas.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const Livros := preload("res://scripts/game/livros.gd")
const Lida := preload("res://scripts/game/lida.gd")
const Couro := preload("res://scripts/game/couro.gd")
const Construcoes := preload("res://scripts/game/construcoes.gd")
const Series_ := preload("res://scripts/equipment/item_series.gd")
const RARO := Color(1, 0.85, 0.45)


static func entradas(of) -> Array:
	match str(of.tipo):
		"forja": return _forja(of)
		"bigorna": return _bigorna(of)
		"joalheria": return _joalheria(of)
		"marcenaria": return _marcenaria(of)
		"runa": return _pedra(of)
		"criadouro": return _criadouro(of)
		"plantacao": return _plantacao(of)
		"livraria": return _livraria(of)
		"escrita": return _escrita(of)
		"uniao": return _uniao(of)
		"tear": return _tear(of)
		"corte": return _corte(of)
		"curtume": return _curtume(of)
	return []


static func vazio(of) -> String:
	var pl = of._pl
	match str(of.tipo):
		"joalheria": return "Você não tem gemas. Elas saem das rochas de minério e, às vezes, dos chefes."
		"livraria": return "Peça a aula de papel e livros à Zaira, a Papeleira (é de graça). Ela ensina a moer, prensar e montar o livro."
		"escrita":
			return "Nenhum livro de conjunto na mochila." if pl.ferramentas.has(Marcenaria.AULA_ESCRITA) else "Peça a aula de escrita ao Corvin, o Escriba (é de graça). Ele ensina a escrever nos livros e a encantá-los."
		"uniao": return "Peça a aula de junção à Aveline, a Druida (é de graça). Ela ensina a juntar a varinha com a pedra e a encantá-la."
		"runa": return "Este altar só responde ao Necromancer." if Runas.SOMBRIOS.has(of.elemento) and not Almas.eh_dele(pl) else ("Nada para oferecer. As criaturas que você e suas invocações matam enchem o frasco de almas; à noite, as covas daqui guardam fragmentos." if Runas.SOMBRIOS.has(of.elemento) else "Você não tem fragmentos de %s nem nada para gravar. Os fragmentos caem dos monstros desse elemento (e, dos que não têm elemento, ao acaso)." % Runas.nome_el(of.elemento))
		"criadouro": return "Criadouro vazio. Aprenda a Rede de Captura com Corvin, na biblioteca, atordoe uma aranha e capture com a tecla da rede (Ajustes, Teclas). Capture também uma colmeia: sem abelhas não há teia."
		"plantacao": return "Nada plantado. A Zaira, a Papeleira, vende as sementes. Elas crescem mesmo com o jogo fechado (até 12 horas)."
	return "Nada por aqui."


# ------------------------------------------------------------ cabeçalho
## O lado direito do topo: escolha do conjunto, do elemento ou do tipo de página, ou o resumo do lugar com os botões dele.
static func cabecalho(of, topo: HBoxContainer) -> void:
	var pl = of._pl
	match str(of.tipo):
		"bigorna":
			_seletor(of, topo, "metal: " + str(Ferraria.Rocha.metais()[Ferraria.metal_do_conjunto(of._ordem)].nome))
		"corte":
			_seletor(of, topo, "material: " + Loot.nome(Aranhas.material_do_corte(pl, of._ordem)))
		"marcenaria":
			_seletor(of, topo, "madeira: " + str(Marcenaria.Rocha.madeiras()[Marcenaria.madeira_do_conjunto(of._ordem)].nome))
		"livraria":
			if pl.ferramentas.has(Marcenaria.AULA_PAPEL):
				_seletor(of, topo, "folha: " + Loot.nome("folha_%d" % Livros.faixa_do_conjunto(of._ordem)))
		"joalheria":
			_seletor(of, topo, "lingote de %s: %s" % [Joalheria.metal(of._ordem), Posses.texto(pl, "lingote_" + Joalheria.metal(of._ordem))])
			var minhas: Array = Joalheria.GEMAS.keys().filter(func(g): return Posses.quantos(pl, "gema_" + g) > 0)
			if not minhas.has(of._segunda):
				of._segunda = ""
			if not minhas.is_empty():
				topo.add_child(UiKit.botao("2ª gema do colar: %s" % ("%s (%s)" % [Joalheria.GEMAS[of._segunda][0], Joalheria.bonus_texto([of._segunda], of._ordem * 10)] if of._segunda != "" else "nenhuma"), of._trocar_segunda.bind(minhas), 12))
		"uniao":
			if not Runas.elementos_para(pl).has(of.elemento):
				of.elemento = Runas.elementos_para(pl)[0]
			if pl.ferramentas.has(Marcenaria.AULA):
				_seletor(of, topo, "")
				var els: Array = Runas.elementos_para(pl)
				topo.add_child(UiKit.botao("Runas de " + Runas.nome_el(of.elemento), func():
					of.elemento = els[(els.find(of.elemento) + 1) % els.size()]
					of._render(""), 12))
		"escrita":
			if pl.ferramentas.has(Marcenaria.AULA_ESCRITA):
				var tipos: Array = Livros.TIPOS.keys()
				_texto(topo, "Página que você vai escrever:")
				for d in [-1, 1]:
					if d == 1:
						var l := UiKit.label(str(Livros.TIPOS[of._tipo_escrita]), 15, RARO)
						l.custom_minimum_size.x = 170
						l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						topo.add_child(l)
					topo.add_child(UiKit.botao("‹" if d < 0 else "›", func():
						of._tipo_escrita = tipos[posmod(tipos.find(of._tipo_escrita) + d, tipos.size())]
						of._render(""), 15))
		"runa":
			if Runas.SOMBRIOS.has(of.elemento):
				if Almas.eh_dele(pl):
					_texto(topo, "%s. Derrame almas, funda e grave.\n%s: %s." % [Almas.frasco_texto(pl), Runas.nome_el(of.elemento), Runas.FAZ_S[of.elemento]])
			else:
				_texto(topo, "Funda 4 fragmentos numa runa e grave no cajado, na armadura ou na joia.")
		"tear":
			_texto(topo, "%d teias viram 1 tecido. As teias vêm do criadouro." % Aranhas.TEIAS_POR_TECIDO)
		"curtume":
			_texto(topo, "%d peles viram 1 couro. Lobos, ursos, felinos, trolls, minotauros e dragões deixam pele." % Couro.PELES_POR_COURO)
		"forja":
			_texto(topo, "Os lingotes saem um a um: pode parar quando quiser.")
		"criadouro":
			Aranhas.atualizar(pl)
			var f: Dictionary = Aranhas._fazenda(pl, of.lugar)
			var comem: int = Aranhas.alimentadas(pl, of.lugar).size()
			_texto(topo, "Aranhas %d/%d (alimentadas %d) · colmeias %d/%d" % [f.aranhas.size(), Aranhas.vagas(pl), comem, f.colmeias.size(), Aranhas.vagas_colmeia(pl)], comem < f.aranhas.size())
			var prontas: int = Aranhas.teias_prontas(pl, of.lugar)
			if f.has("ninho"):
				_texto(topo, "Ninho: %s, filhotes em %s" % [str(Monster.TYPES[Aranhas.TIPOS.find_key(int(f.ninho.faixa))].name), _seg(maxf(0.0, Aranhas.tempo_ninho(int(f.ninho.faixa)) - float(f.ninho.t)))])
			elif f.aranhas.size() > 1:
				_texto(topo, "Sem ninho: precisa de macho e fêmea do mesmo nível, alimentados, e de vaga ou aranha mais fraca")
			_botao(of, topo, "Colher teias (%d)" % prontas, of.na_lida(func(): return Lida.colher_teias(pl, of.sitio)), prontas > 0, true)
			_do_lugar(of, topo)
		"plantacao":
			Livros.atualizar(pl)
			var p: Dictionary = Livros._plantio(pl, of.lugar)
			var pr: int = Livros.prontos(pl, of.lugar)
			_texto(topo, "Canteiros %d/%d · prontos %d" % [p.canteiros.size(), Livros.canteiros(pl), pr])
			var ruins: int = Livros.no_estado(pl, Livros.DOENTE, of.lugar)
			var mortas: int = Livros.no_estado(pl, Livros.MORTA, of.lugar)
			for q in [2, 1]:
				var da := mini(Livros.sem_adubo(pl, q, of.lugar), Posses.quantos(pl, Livros.ADUBOS[q]))
				if da > 0:
					_botao(of, topo, "%s (%d)" % [Loot.nome(Livros.ADUBOS[q]), da], of._tr(2.0, func(): return Livros.adubar(pl, q, of.lugar), "hoe"), true)
			if ruins > 0:
				_botao(of, topo, "Curar %d doente(s)" % ruins, of._tr(1.5, func(): return Livros.curar(pl, of.lugar)), true, true)
			if mortas > 0:
				_botao(of, topo, "Limpar %d morta(s)" % mortas, of._tr(2.0, func(): return Livros.limpar(pl, of.lugar), "hoe"), true)
			_botao(of, topo, "Colher %d" % pr, of.na_lida(func(): return Lida.colher_papiro(pl, of.sitio)), pr > 0, true)
			_do_lugar(of, topo)


## Erguer outro (com o kit na mochila ou no baú) ou desmontar este.
static func _do_lugar(of, topo: HBoxContainer) -> void:
	var pl = of._pl
	var k: Dictionary = Construcoes.KITS[of.tipo]
	if Posses.quantos(pl, str(k.id)) > 0:
		_botao(of, topo, "Erguer outro", func():
			of.fechar()
			pl.construir(of.tipo), true)
	if of.lugar > 0:
		_botao(of, topo, "Desmontar", func():
			var r := Construcoes.desmontar(pl, of.tipo, of.lugar)
			pl._msg(r, Color(0.9, 0.9, 0.75))
			if r.begins_with("Não"):
				of._render(r)
			else:
				of.fechar(), true)


static func _texto(topo: HBoxContainer, t: String, alerta := false) -> void:
	var l := UiKit.label(t, 13, UiKit.AVISO if alerta else UiKit.TEXTO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	topo.add_child(l)


static func _botao(of, topo: HBoxContainer, t: String, cb: Callable, ok: bool, forte := false) -> void:
	var b := UiKit.botao(t, cb, 13, forte)
	b.disabled = of._ocupado or not ok
	topo.add_child(b)


## « ‹ Conjunto 5 · Ferro › »
static func _seletor(of, topo: HBoxContainer, extra: String) -> void:
	var mat: Array = Series_.MATERIAIS[of._ordem - 1]
	var titulo := "Conjunto %d · %s\nníveis %d a %d" % [of._ordem, mat[0], (of._ordem - 1) * 10 + 1, of._ordem * 10]
	if of.tipo != "joalheria" and ItemDB.Classe.ESTILOS.has(of._pl.vocacao):
		var nv: int = ItemDB.Classe.nivel_da_ordem(of._ordem, of._pl.vocacao)
		titulo = "Conjunto %s\nnível %d" % [ItemDB.Classe.ficha(nv, of._pl.vocacao).nome, nv]
	for passo in [-5, -1, 0, 1, 5]:
		if passo == 0:
			var l := UiKit.label(titulo + (" · " + extra if extra != "" else ""), 13, Color(mat[2]).lerp(Color.WHITE, 0.25))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			topo.add_child(l)
			continue
		var b := UiKit.botao({-5: "«", -1: "‹", 1: "›", 5: "»"}[passo], of._mudar.bind(passo), 15)
		b.disabled = of._ocupado
		topo.add_child(b)


# ------------------------------------------------------------ peças comuns
## Botões de uma peça: fazer uma ou todas as que os materiais dão.
static func _fazer(of, verbo: String, seg: float, um: Callable, da: int, falta: String, rotulo: String) -> Array:
	var ok := falta == ""
	var out := [_ac(of, "%s 1" % verbo if da > 1 else verbo, of._tr(seg, um), da <= 1, ok)]
	if da > 1:
		out.push_front(_ac(of, "%s tudo (%d · %s)" % [verbo, da, _seg(seg * da)], of._serie.bind(da, seg, um, rotulo), true, ok))
	return out


## Quantas dá para fazer com o que tem na mochila e no baú: [[material, quantos por peça], ...]
static func _dao(pl, precisa: Array) -> int:
	var n := 999
	for p: Array in precisa:
		n = mini(n, Posses.quantos(pl, str(p[0])) / int(p[1]))
	return n


static func _ac(of, rotulo: String, chamada: Callable, principal: bool, ok: bool) -> Array:
	return [rotulo, chamada, principal, ok and not of._ocupado]


static func _seg(s: float) -> String:
	return "%d s" % int(s) if s < 90.0 else "%d min" % int(round(s / 60.0))


## Receita de uma peça: a prévia do item, o que precisa, o tempo e o botão.
static func _peca(of, item_id: String, nome: String, grupo: String, precisa: Array, segundos: float, falta: String, acoes: Array) -> Dictionary:
	return {"id": item_id, "nome": nome, "grupo": grupo, "item": ItemDB.get_item(item_id), "rotulo": "pronto" if falta == "" else "", "apagado": falta != "", "venda": false,
		"precisa": precisa, "texto": "Tempo: %s" % _seg(segundos), "aviso": "" if falta == "" else "Falta: " + falta, "acoes": acoes}


## Receita de um material (rende em lote).
static func _mat(of, id: String, grupo: String, precisa: Array, da: int, cada: float, falta: String, um: Callable, verbo: String, serie := true) -> Dictionary:
	var pl = of._pl
	var ok := falta == "" and da > 0
	var acoes := [_ac(of, "%s 1" % verbo, of._tr(cada, um), da == 1, ok)]
	if serie and da > 1:
		acoes.push_front(_ac(of, "%s tudo (%d · %s)" % [verbo, da, _seg(cada * da)], of._serie.bind(da, cada, um, Loot.nome(id)), true, ok))
		if da > 10:
			acoes.append(_ac(of, "%s 10" % verbo, of._serie.bind(10, cada, um, Loot.nome(id)), false, ok))
	return {"id": grupo + id, "nome": Loot.nome(id), "grupo": grupo, "loot": id, "q": Posses.quantos(pl, id), "rotulo": "faz %d" % da if ok else "", "apagado": not ok, "precisa": precisa,
		"texto": "Você tem %s · %s cada" % [Posses.texto(pl, id), _seg(cada)], "aviso": "" if falta == "" else "Falta: " + falta, "acoes": acoes}


## Quanto dos materiais que servem igual está no baú.
static func _no_bau(ids: Array) -> int:
	var n := 0
	for id in ids:
		n += Posses.no_bau(str(id))
	return n


## Peças guardadas no baú que servem aqui e que o jogador não carrega: aparecem à parte, por escolha dele.
static func _guardadas(pl, serve: Callable) -> Array:
	return Posses.itens_bau().filter(func(i): return serve.call(str(i)) and not pl.bag.has(i))


# ------------------------------------------------------------ metal
static func _forja(of) -> Array:
	var pl = of._pl
	var metais: Dictionary = Ferraria.Rocha.metais()
	var out := []
	for id: String in metais:
		var m: Dictionary = metais[id]
		var por: int = Ferraria.minerio_por_lingote(m)
		var da: int = Ferraria.lingotes_possiveis(pl, id)
		var falta := ""
		if pl.nivel_de("ferraria") < int(m.nivel):
			falta = "ferraria nível %d" % int(m.nivel)
		elif da == 0:
			falta = "minério de %s (picareta e rochas pelo mapa)" % m.nome
		out.append(_mat(of, "lingote_" + id, "", [["min_" + id, por]], da, 5.0, falta, func(): return Ferraria.fundir(pl, id, 1), "Fundir"))
	out.sort_custom(func(a, b): return not a.apagado and b.apagado)
	return out


static func _bigorna(of) -> Array:
	var pl = of._pl
	var n: int = of._ordem
	var metal: String = Ferraria.metal_do_conjunto(n)
	var out := []
	for peca: Array in Ferraria.pecas(pl):
		var falta: String = Ferraria.falta(pl, n, peca)
		var seg := float(Series_.nivel_confeccao(n, str(peca[0])))
		var precisa := [["lingote_" + metal, int(peca[2])], [str(Ferraria.FAIXAS[metal][2]), Ferraria.ACABAMENTOS]]
		out.append(_peca(of, pl.peca_da_oficina(n, str(peca[0])), str(peca[1]), "", precisa, seg, falta,
			_fazer(of, "Forjar", seg, func(): return Ferraria.forjar(pl, n, peca), _dao(pl, precisa), falta, str(peca[1]))))
	var fv: String = Ferraria.falta_varinha(pl, n)
	var v := _mat(of, "varinha_" + metal, "", [["lingote_" + metal, Ferraria.CORPO_LINGOTES]], Posses.quantos(pl, "lingote_" + metal) / Ferraria.CORPO_LINGOTES, 5.0, fv, func(): return Ferraria.varinha(pl, n), "Forjar")
	v.texto += "\nCorpo de varinha, sem a pedra. A Aveline junta com a pedra e sai o cajado do conjunto."
	out.append(v)
	return out


static func _joalheria(of) -> Array:
	var pl = of._pl
	var n: int = of._ordem
	var metal := "lingote_" + Joalheria.metal(n)
	var lng := Posses.quantos(pl, metal)
	var out := []
	var pedras := []
	for g: String in Joalheria.GEMAS:
		var tem := Posses.quantos(pl, "gema_" + g)
		if Almas.JOIAS.has(g):
			if not Almas.eh_dele(pl):
				continue
			var fl: String = Almas.falta_lapidar(pl)
			var bruta: String = Almas.pedra_bruta(pl)
			var lap := _mat(of, "gema_" + g, "Joias sombrias", [["almas_1", Almas.PARA_LAPIDAR, "Frascos de almas de qualquer grau", Almas.frascos(pl)], [bruta if bruta != "" else "gema_quartzo", 1]],
				mini(Almas.frascos(pl) / Almas.PARA_LAPIDAR, 1), 10.0, fl, func(): return Almas.lapidar(pl, g), "Lapidar")
			lap.texto = "Numa joia de nível %d dá %s.\nEngasta em anel e colar como as outras. Também aparece, às vezes, nas covas do Cemitério Velho.\nVocê tem %d." % [n * 10, Joalheria.bonus_texto([g], n * 10), tem]
			out.append(lap)
		var d: Array = Joalheria.GEMAS[g]
		var buff := Joalheria.bonus_texto([g], n * 10)
		pedras.append({"id": "pedra " + g, "nome": d[0], "grupo": "Pedras", "loot": "gema_" + g, "q": tem, "rotulo": buff, "apagado": tem == 0,
			"texto": "Numa joia de nível %d dá %s.\nQuanto maior o nível da joia, mais a pedra dá.\n\nPedra %s, das rochas e dos chefes a partir do nível %d.\nVocê tem %d." % [n * 10, buff, d[5], int(d[1]), tem], "acoes": []})
		if tem == 0:
			continue
		var colar: Array = [g] if of._segunda == "" else [g, of._segunda]
		for c in [false, true]:
			var usa: Array = colar if c else [g]
			var falta: String = Joalheria.falta(pl, n, usa, c)
			var seg := float(Series_.nivel_confeccao(n, "amuleto" if c else "anel"))
			var da := lng / Joalheria.LINGOTES
			var precisa := [[metal, Joalheria.LINGOTES]]
			for x: String in (usa if usa.size() == 1 or usa[0] != usa[1] else [g]):
				da = mini(da, Posses.quantos(pl, "gema_" + x) / usa.count(x))
				precisa.append(["gema_" + x, usa.count(x)])
			var um := func(): return Joalheria.criar(pl, n, c, usa)
			var acoes := [_ac(of, "Fazer 1", of._tr(seg, um), true, falta == "")]
			if da > 1:
				acoes.append(_ac(of, "Fazer tudo (%d)" % da, of._serie.bind(da, seg, um, "Colar" if c else "Anel"), false, falta == ""))
			var e := _peca(of, "%s.%d#j.%s.1" % ["amu" if c else "anel", n, ".".join(PackedStringArray(usa))], ("Colar de %s" if c else "Anel de %s") % d[0], "Colares" if c else "Anéis", precisa, seg, falta, acoes)
			e.rotulo = Joalheria.bonus_texto(usa, n * 10)
			e.texto += "\nA pedra dá %s nesta joia." % Joalheria.bonus_texto(usa, n * 10)
			out.append(e)
		var ff: String = Joalheria.falta_foco(pl, n, g)
		var f := _mat(of, "foco_" + Joalheria.metal(n), "Focos", [[metal, 1], ["gema_" + g, 1]], mini(tem, lng), float(Series_.nivel_confeccao(n, "foco")), ff, func(): return Joalheria.criar_foco(pl, n, g), "Fazer")
		f.id += g
		f.nome += " (com %s)" % d[0]
		f.texto += "\nA pedra que vai no cajado. Aqui qualquer uma serve: o tipo não muda o cajado, use a mais barata."
		out.append(f)
	return out + pedras


# ------------------------------------------------------------ madeira e construções
static func _marcenaria(of) -> Array:
	var pl = of._pl
	var n: int = of._ordem
	var w := Marcenaria.madeira_do_conjunto(n)
	var out := []
	var v := _mat(of, "varinha_" + w, "Varinhas", [["tora_" + w, Marcenaria.TORAS]], Posses.quantos(pl, "tora_" + w) / Marcenaria.TORAS, 5.0, Marcenaria.falta_corpo(pl, n), func(): return Marcenaria.serrar(pl, n), "Serrar")
	v.texto += "\nCorpo de varinha, sem a pedra. A Aveline junta com a pedra e sai o cajado do conjunto."
	out.append(v)
	for t: String in Construcoes.KITS:
		var k: Dictionary = Construcoes.KITS[t]
		var falta: String = Construcoes.falta_kit(pl, t)
		var tem := 1 + Construcoes.extras(pl, t).size()
		out.append({"id": k.id, "nome": k.nome, "grupo": "Construções", "loot": k.id, "q": Posses.quantos(pl, str(k.id)), "rotulo": "pronto" if falta == "" else "", "apagado": falta != "",
			"precisa": [["tora_salgueiro", int(k.toras), "Toras de qualquer madeira", Construcoes.toras(pl), _no_bau(Posses.materiais(pl).filter(func(x): return str(x).begins_with("tora_")))], ["curtido_1", int(k.couro), "Couros de qualquer tipo", Couro.total(pl), _no_bau(Couro.FAIXAS.map(func(x): return Couro.curtido(x)))]],
			"texto": "Para ter mais um %s onde você quiser. Use da mochila e escolha o lugar no chão.\nVocê tem %d de %d (o nível de %s libera mais)." % ["criadouro de aranhas" if t == "criadouro" else "terreno de papiro", tem, Construcoes.maximo(pl, t), "criação" if t == "criadouro" else "cultivo"],
			"aviso": "" if falta == "" else "Falta: " + falta, "acoes": [_ac(of, "Montar (15 s)", of._tr(15.0, func(): return Construcoes.fazer_kit(pl, t)), true, falta == "")]})
	return out


static func _uniao(of) -> Array:
	var pl = of._pl
	if not pl.ferramentas.has(Marcenaria.AULA):
		return []
	var n: int = of._ordem
	var out := []
	for t in ["madeira", "metal"]:
		var falta: String = Marcenaria.falta(pl, n, t)
		var seg := float(Series_.nivel_confeccao(n, "cajado"))
		var precisa := [[Marcenaria.corpo_id(n, t), 1], ["foco_" + Joalheria.metal(n), 1]]
		var e := _peca(of, pl.peca_da_oficina(n, "cajado"), "Cajado com corpo de %s" % t, "Juntar", precisa, seg, falta,
			_fazer(of, "Juntar", seg, func(): return Marcenaria.fazer(pl, n, t), _dao(pl, precisa), falta, "Cajado"))
		e.id = "cajado " + t
		out.append(e)
	return out + _pedra(of)


# ------------------------------------------------------------ runas
static func _pedra(of) -> Array:
	var pl = of._pl
	var el: String = of.elemento
	var out := []
	if Runas.SOMBRIOS.has(el):
		if not Almas.eh_dele(pl):
			return []
		for g in range(1, Runas.GRAUS + 1):
			var fr := "almas_%d" % g
			var tenho := Posses.quantos(pl, fr)
			if tenho > 0:
				out.append(_mat(of, Runas.frag(el, g), "Derramar almas", [[fr, 1]], tenho, 3.0, "", func(): return Almas.derramar(pl, el, g), "Derramar"))
	for grau in range(1, Runas.GRAUS + 1):
		for tam in range(-1, Runas.TAMANHOS.size() - 1):
			var id := Runas.frag(el, grau) if tam < 0 else Runas.runa(el, grau, tam)
			var q := Posses.quantos(pl, id)
			if q == 0:
				continue
			var sai := Runas.runa(el, grau, tam + 1)
			var usa := [[id, Runas.PARA_FUNDIR]]
			var da := q / Runas.PARA_FUNDIR
			var falta_f := "" if q >= Runas.PARA_FUNDIR else "%d × %s" % [Runas.PARA_FUNDIR, Loot.nome(id)]
			if Runas.pede_osso(el, tam):
				var osso: String = Almas.osso_para(pl, grau)
				if osso == "":
					falta_f = "um osso de chefe de nível %d ou mais" % Almas.NIVEL_OSSO[grau]
				else:
					usa.append([osso, 1])
					da = mini(da, Posses.quantos(pl, osso))
			out.append(_mat(of, sai, "Fundir", usa, da, 5.0, falta_f, func(): return Runas.fundir(pl, el, grau, tam), "Fundir"))
	var vestidos: Array = pl.equipment.to_ids().values()
	var itens: Array = pl.bag.filter(func(i): return Runas.profissao_de(str(i)) != "")
	itens.sort_custom(func(a, b): return vestidos.has(a) and not vestidos.has(b))
	var guardadas := _guardadas(pl, func(i): return Runas.profissao_de(i) != "")
	itens += guardadas
	for i in itens:
		var id := str(i)
		var melhor := []
		for grau in range(1, Runas.grau_maximo(id) + 1):
			for tam in Runas.TAMANHOS.size():
				if Posses.quantos(pl, Runas.runa(el, grau, tam)) > 0 and (melhor.is_empty() or Runas.bonus_pct(grau, tam) > Runas.bonus_pct(melhor[0], melhor[1])):
					melhor = [grau, tam]
		var falta := "aula de encantamento da Aveline, a Druida (é de graça)" if not pl.ferramentas.has(Marcenaria.AULA) else "uma runa de %s" % Runas.nome_el(el)
		var precisa := []
		var acoes := []
		if not melhor.is_empty() and pl.ferramentas.has(Marcenaria.AULA):
			falta = Runas.falta(pl, id, el, melhor[0], melhor[1])
			precisa = [[Runas.runa(el, melhor[0], melhor[1]), 1]]
			acoes = [_ac(of, "Gravar (5 s)", of._tr(5.0, func(): return Runas.gravar(pl, id, el, melhor[0], melhor[1])), true, falta == "")]
		var e := _peca(of, id, ItemDB.get_item(id).display_name + (" (vestido)" if vestidos.has(i) else ""), "No baú" if guardadas.has(i) else "Gravar", precisa, 5.0, falta, acoes)
		e.texto = "Elementos gravados: %d de %d" % [Runas.runas_de(id).size(), Runas.vagas(pl, id)] + ("\nEstá no baú da sua casa." if guardadas.has(i) else "")
		out.append(e)
	return out


# ------------------------------------------------------------ criadouro e plantação
## O bicho parado, recortado rente para encher o espaço da vitrine.
static func _retrato(sprite: String) -> Texture2D:
	var t: Texture2D = Actor.sprite_body(sprite).sprite_frames.get_frame_texture("idle_SE", 0)
	var im := t.get_image()
	if im == null:
		return t
	if im.is_compressed():
		im.decompress()
	var r := im.get_used_rect()
	var lado := maxi(r.size.x, r.size.y) + 6
	var at := AtlasTexture.new()
	at.atlas = t
	at.region = Rect2(Vector2(r.get_center()) - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
	if t is AtlasTexture:
		at.atlas = t.atlas
		at.region.position += t.region.position
	return at


static func _criadouro(of) -> Array:
	var pl = of._pl
	var f: Dictionary = Aranhas._fazenda(pl, of.lugar)
	var comem: Array = Aranhas.alimentadas(pl, of.lugar)
	var out := []
	for faixa: int in Aranhas.FAIXAS:
		var q := 0
		var com := 0
		var perto := 0.0
		var machos := 0
		var filhotes := 0
		for i in f.aranhas.size():
			if int(f.aranhas[i][0]) == faixa:
				q += 1
				machos += int(f.aranhas[i][2])
				filhotes += int(float(f.aranhas[i][1]) < 0.0)
				if comem.has(i):
					com += 1
					perto = maxf(perto, float(f.aranhas[i][1]) / Aranhas.tempo_teia(faixa))
		if q > 0:
			var mt: Dictionary = Monster.TYPES[Aranhas.TIPOS.find_key(faixa)]
			var c: Array = mt.colors.get("tinta", [1, 1, 1])
			out.append({"id": "ar%d" % faixa, "nome": str(mt.name), "grupo": "Aranhas", "arte": _retrato(str(mt.sprite)), "arte_cor": Color(float(c[0]), float(c[1]), float(c[2])),
				"rotulo": "× %d" % q, "texto": "Fêmeas: %d · machos: %d%s\n" % [q - machos, machos, " · filhotes: %d" % filhotes if filhotes > 0 else ""] + "Dá %s.\nUma teia a cada %d min por aranha.\nAlimentadas: %d de %d. A próxima teia está %d%% pronta." % [Loot.nome("teia_%d" % faixa), int(Aranhas.tempo_teia(faixa) / 60.0), com, q, int(perto * 100.0)],
				"aviso": "" if com == q else "Com fome: ponha uma colmeia de nível %d ou mais. Cada colmeia alimenta 4 aranhas." % faixa,
				"acoes": [_ac(of, "Soltar fêmea", of._tr(1.0, func(): return Aranhas.soltar(pl, faixa, of.lugar, 0)), false, q > machos), _ac(of, "Soltar macho", of._tr(1.0, func(): return Aranhas.soltar(pl, faixa, of.lugar, 1)), false, machos > 0)]})
		var pr := int(f.teias.get(str(faixa), 0))
		if pr > 0:
			out.append({"id": "te%d" % faixa, "nome": Loot.nome("teia_%d" % faixa), "grupo": "Teias prontas", "loot": "teia_%d" % faixa, "q": pr, "rotulo": "", "texto": "Pronta para colher. No tear, %d teias viram 1 %s." % [Aranhas.TEIAS_POR_TECIDO, Aranhas.nome_tecido(faixa)],
				"acoes": [_ac(of, "Colher tudo", of.na_lida(func(): return Lida.colher_teias(pl, of.sitio)), true, true)]})
		var aqui: int = f.colmeias.filter(func(x): return int(x) == faixa).size()
		var na_bolsa := Posses.quantos(pl, "colmeia_%d" % faixa)
		if aqui + na_bolsa > 0:
			out.append({"id": "co%d" % faixa, "nome": Loot.nome("colmeia_%d" % faixa), "grupo": "Colmeias", "loot": "colmeia_%d" % faixa, "q": maxi(1, aqui + na_bolsa), "rotulo": "%d aqui" % aqui if aqui > 0 else ("mochila" if pl.loot.has("colmeia_%d" % faixa) else "baú"), "apagado": aqui == 0 and na_bolsa == 0,
				"texto": "Alimenta 4 aranhas de nível até %d.\nAqui: %d · com você: %s" % [faixa, aqui, Posses.texto(pl, "colmeia_%d" % faixa)], "acoes": [_ac(of, "Colocar", of._tr(2.0, func(): return Aranhas.por_colmeia(pl, faixa, of.lugar), "forge"), true, na_bolsa > 0)]})
	var ordem := ["Aranhas", "Teias prontas", "Colmeias"]
	out.sort_custom(func(a, b): return ordem.find(a.grupo) < ordem.find(b.grupo))
	return out


static func _plantacao(of) -> Array:
	var pl = of._pl
	var p: Dictionary = Livros._plantio(pl, of.lugar)
	var livres: int = Livros.canteiros(pl) - p.canteiros.size()
	var out := []
	for faixa: int in Aranhas.FAIXAS:
		var q := Posses.quantos(pl, "semente_%d" % faixa)
		if q > 0:
			var n := mini(q, livres)
			var alto: bool = Livros.cultivo(pl) < faixa
			out.append({"id": "se%d" % faixa, "nome": Loot.nome("semente_%d" % faixa), "grupo": "Sementes", "loot": "semente_%d" % faixa, "q": q, "rotulo": "", "apagado": alto,
				"texto": "Cresce em %d min, em 4 fases, e dá %d papiros ou mais e 2 sementes por canteiro.\nNo fim de cada fase, %.1f%% podem adoecer; com adubo, bem menos.\nCanteiros livres: %d · sementes: %s" % [int(Livros.tempo_crescer(faixa) / 60.0), Livros.COLHEITA, Livros.doenca(0, Livros.cultivo(pl), faixa) * 100.0, livres, Posses.texto(pl, "semente_%d" % faixa)], "aviso": "Falta: cultivo nível %d" % faixa if alto else "",
				"acoes": [_ac(of, "Plantar %d" % maxi(1, n), of.na_lida(func(): return Lida.plantar(pl, of.sitio, faixa, 99)), true, n > 0 and not alto), _ac(of, "1", of.na_lida(func(): return Lida.plantar(pl, of.sitio, faixa, 1)), false, n > 0 and not alto)]})
		var meus: Array = p.canteiros.filter(func(c): return int(c[0]) == faixa)
		if not meus.is_empty():
			var fim := Livros.tempo_crescer(faixa)
			var pr: int = meus.filter(func(c): return Livros.pronta(c)).size()
			var mal: int = meus.filter(func(c): return c.size() > 3 and int(c[3]) == Livros.DOENTE).size()
			var mortas: int = meus.filter(func(c): return c.size() > 3 and int(c[3]) == Livros.MORTA).size()
			var com: int = meus.filter(func(c): return c.size() > 3 and int(c[2]) > 0).size()
			var resto := fim
			for c in meus:
				if float(c[1]) < fim and (c.size() < 4 or int(c[3]) != Livros.MORTA):
					resto = minf(resto, fim - float(c[1]))
			out.append({"id": "pa%d" % faixa, "nome": Livros.nome(faixa), "grupo": "Crescendo", "loot": "papiro_%d" % faixa, "q": meus.size() * Livros.COLHEITA, "rotulo": "%d/%d" % [pr, meus.size()],
				"texto": "%d canteiros · %d prontos · %d adubados%s%s" % [meus.size(), pr, com, "" if pr + mortas >= meus.size() else "\nO próximo fica pronto em %s." % _seg(resto), ("\n%d doentes: cure antes da próxima fase, senão morrem." % mal if mal > 0 else "") + ("\n%d mortas: limpe para plantar de novo." % mortas if mortas > 0 else "")],
				"acoes": [_ac(of, "Colher os prontos", of.na_lida(func(): return Lida.colher_papiro(pl, of.sitio)), true, pr > 0)]})
	return out


# ------------------------------------------------------------ papel, livros, pano e couro
static func _livraria(of) -> Array:
	var pl = of._pl
	if not pl.ferramentas.has(Marcenaria.AULA_PAPEL):
		return []
	var out := []
	var n: int = of._ordem
	var fc: int = Livros.faixa_do_conjunto(n)
	var falta: String = Livros.falta_livro(pl, n)
	var seg := float(Series_.nivel_confeccao(n, "livro"))
	var do_livro := [["folha_%d" % fc, Livros.FOLHAS_LIVRO], [Couro.curtido(fc), 1]]
	var id_livro: String = pl.peca_da_oficina(n, "livro")
	out.append(_peca(of, id_livro, ItemDB.get_item(id_livro).display_name, "Livro", do_livro, seg, falta, _fazer(of, "Montar", seg, func(): return Livros.montar(pl, n), _dao(pl, do_livro), falta, "Livro")))
	var pilao := "" if pl.ferramentas.has(Livros.PILAO) else "pilão (Borin vende)"
	for faixa: int in Aranhas.FAIXAS:
		for par in [["papiro_%d" % faixa, "fibra_%d" % faixa, 3, "Moer"], ["fibra_%d" % faixa, "folha_%d" % faixa, 2, "Prensar"]]:
			var q := Posses.quantos(pl, par[0])
			if q == 0:
				continue
			var f := pilao
			if f == "" and pl.nivel_de("encadernacao") < faixa:
				f = "encadernação nível %d" % faixa
			elif f == "" and q < int(par[2]):
				f = "%d × %s" % [par[2], Loot.nome(par[0])]
			var um := (func(): return Livros.moer(pl, faixa, 1)) if par[3] == "Moer" else (func(): return Livros.prensar(pl, faixa, 1))
			out.append(_mat(of, par[1], "Papel", [[par[0], par[2]]], q / int(par[2]), 5.0, f, um, par[3]))
	return out


static func _escrita(of) -> Array:
	var pl = of._pl
	if not pl.ferramentas.has(Marcenaria.AULA_ESCRITA):
		return []
	pl.compactar_bolsa()
	var out := []
	var guardados := _guardadas(pl, func(i): return Livros.eh_livro(i))
	for i in pl.bag.filter(func(x): return Livros.eh_livro(str(x))) + guardados:
		var id := str(i)
		var falta: String = Livros.falta_pagina(pl, id, of._tipo_escrita)
		var pags: Array = Livros.paginas_de(id)
		var seg := float(Series_.nivel_confeccao(Runas.ordem_do_item(id), "livro"))
		var e := _peca(of, id, ItemDB.get_item(id).display_name, "" if guardados.is_empty() else ("No baú" if guardados.has(i) else "Com você"), [["folha_%d" % Livros.faixa_do_conjunto(Runas.ordem_do_item(id)), Livros.FOLHAS_PAGINA]], seg, falta,
			[_ac(of, "Escrever: %s" % Livros.TIPOS[of._tipo_escrita], of._tr(seg, func(): return Livros.escrever(pl, id, of._tipo_escrita)), true, falta == "")])
		e.texto = "Páginas %d de %d%s\nTempo: %s" % [pags.size(), Livros.vagas(pl), ": " + ", ".join(PackedStringArray(pags.map(func(p): return str(Livros.TIPOS[p])))) if not pags.is_empty() else "", _seg(seg)] + ("\nEstá no baú da sua casa." if guardados.has(i) else "")
		out.append(e)
	return out


static func _tear(of) -> Array:
	var pl = of._pl
	var out := []
	for faixa: int in Aranhas.FAIXAS:
		var q := Posses.quantos(pl, "teia_%d" % faixa)
		var falta := "alfaiataria nível %d" % faixa if pl.nivel_de("alfaiataria") < faixa else ("" if q >= Aranhas.TEIAS_POR_TECIDO else "%d teias (criadouro)" % Aranhas.TEIAS_POR_TECIDO)
		out.append(_mat(of, "tecido_%d" % faixa, "", [["teia_%d" % faixa, Aranhas.TEIAS_POR_TECIDO]], q / Aranhas.TEIAS_POR_TECIDO, 5.0, falta, func(): return Aranhas.tecer(pl, faixa, 1), "Tecer"))
	out.sort_custom(func(a, b): return not a.apagado and b.apagado)
	return out


static func _corte(of) -> Array:
	var pl = of._pl
	var n: int = of._ordem
	var out := []
	for peca: Array in Aranhas.pecas(pl):
		var falta: String = Aranhas.falta_peca(pl, n, peca)
		var seg := float(Series_.nivel_confeccao(n, str(peca[0])))
		var precisa := [[Aranhas.material_do_corte(pl, n), int(peca[2])]]
		out.append(_peca(of, pl.peca_da_oficina(n, str(peca[0])), str(peca[1]), "", precisa, seg, falta,
			_fazer(of, "Cortar", seg, func(): return Aranhas.cortar(pl, n, peca), _dao(pl, precisa), falta, str(peca[1]))))
	return out


static func _curtume(of) -> Array:
	var pl = of._pl
	var out := []
	for faixa: int in Couro.FAIXAS:
		var falta: String = Couro.falta(pl, faixa)
		var e := _mat(of, Couro.curtido(faixa), "", [[Couro.crua(faixa), Couro.PELES_POR_COURO, "", Couro.peles(pl, faixa), _no_bau([Couro.crua(faixa)] + Couro.ANTIGAS.keys().filter(func(x): return int(Couro.ANTIGAS[x]) == faixa))]], Couro.peles(pl, faixa) / Couro.PELES_POR_COURO, 5.0, falta, func(): return Couro.curtir(pl, faixa, 1), "Curtir")
		e.texto += "\nPele de bicho de nível %d ou mais.%s" % [faixa, " Serve também a pele de lobo, de cobra e de troll." if faixa == 1 else (" Serve também a pele de urso, de onça e de pantera." if faixa == 30 else "")]
		out.append(e)
	out.sort_custom(func(a, b): return not a.apagado and b.apagado)
	return out
