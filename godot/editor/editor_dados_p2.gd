## Parte 2 de 3 de editor_dados.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://editor/editor_dados_p1.gd"


func _classe(c: String) -> void:
	_titulo(MageClass.info(c).nome)
	for f in CLASSE_CAMPOS:
		_campo_ajuste(f[1], "classes", c, f[0], float(Ajustes.CLASSE[f[0]]), f[2])
	_titulo("Força de cada elemento desta classe (vale para qualquer personagem que use o elemento)")
	for el in Spellbook.elements_of(c) + ["luz"]:
		_campo_ajuste("%s: dano ou cura" % Spellbook.ELEMENTS[el].nome, "elementos", el, "forca", 1.0, "%")
	_titulo("Equipamento com que um personagem novo começa")
	var padrao: Array = MageClass.info(c).itens
	var itens: Array = _lido("classes", c, "itens", padrao)
	for i in itens.size():
		var n: int = i
		var h := HBoxContainer.new()
		var op := _opcoes(_op_itens(), str(itens[i]), func(v):
			var l: Array = itens.duplicate()
			l[n] = v
			_gravar_ajuste("classes", c, "itens", l, padrao))
		op.custom_minimum_size = Vector2(330, 0)
		h.add_child(op)
		h.add_child(ed._botao("Tirar", func():
			var l: Array = itens.duplicate()
			l.remove_at(n)
			_mudar(func(): _gravar_ajuste("classes", c, "itens", l, padrao))
			_depois()))
		_form.add_child(h)
	_form.add_child(ed._botao("+ Adicionar item", func():
		_mudar(func(): _gravar_ajuste("classes", c, "itens", itens + [_ids_itens()[0]], padrao))
		_depois()))
	_alterado("classes", c)


func _magia(id: String) -> void:
	var classe := "fogo"
	var p := Spells._padrao(id, classe)
	_titulo(str(p.get("nome", id)) if not id.begins_with("fus:") else "Fusão %s (números valem para as 4 classes)" % id.get_slice(":", 1))
	if not id.begins_with("fus:"):
		_linha("Nome", _entrada(str(_lido("magias", id, "nome", p.nome)), func(v): _gravar_ajuste("magias", id, "nome", v, str(p.nome))))
	var rot := {"base": ["Dano ou cura base", ""], "perL": ["Aumento por nível mágico", ""], "mana": ["Mana gasta", ""], "cd": ["Recarga (segundos)", ""],
		"range": ["Alcance (tiles)", ""], "radius": ["Raio da área (tiles)", ""], "dur": ["Duração (segundos)", ""], "ang": ["Abertura do cone", ""]}
	for k in rot:
		if p.has(k):
			_campo_ajuste(rot[k][0], "magias", id, k, float(p[k]))
	if p.type == "summon":
		_nota("Invocações: mana e recarga mudam aqui; a força delas acompanha o personagem e o elemento (aba Personagens).")
	_alterado("magias", id)


func _item_original(id: String) -> EquipmentItem:
	return ItemDB.Classe.montar(id)


func _item(id: String) -> void:
	var orig := _item_original(id)
	var atual_it := ItemDB.get_item(id)
	if atual_it == null:
		return
	var padrao_nome: String = orig.display_name if orig else ""
	var padrao_nv: int = orig.level_req if orig else 0
	var padrao_st: Dictionary = orig.stats if orig else {}
	_titulo("%s · %s" % [_lido("itens", id, "display_name", atual_it.display_name), EquipSlot.slot_name(atual_it.slot)])
	_linha("Nome", _entrada(str(_lido("itens", id, "display_name", padrao_nome)), func(v):
		_gravar_ajuste("itens", id, "display_name", v, padrao_nome)
		ed.recarregar_itens()))
	_linha("Nível para usar", _numero(float(_lido("itens", id, "level_req", padrao_nv)), 1, 999, 1, func(v):
		_gravar_ajuste("itens", id, "level_req", int(v), padrao_nv)
		ed.recarregar_itens()))
	var antes := Ajustes.tudo()
	Ajustes.usar({})
	var preco_padrao := NpcDialog.item_price(id)
	Ajustes.usar(antes)
	_linha("Preço na loja (ouro)", _numero(float(_lido("itens", id, "preco", preco_padrao)), 0, 10000000, 5, func(v): _gravar_ajuste("itens", id, "preco", int(v), preco_padrao)))
	_titulo("Atributos (0 = não tem)")
	var st: Dictionary = _lido("itens", id, "stats", padrao_st)
	for a in ATRIBUTOS:
		var chave: String = a[0]
		_linha(a[1], _numero(float(st.get(chave, 0)), 0, 100000, 1, func(v):
			var novo := {}
			var base: Dictionary = _lido("itens", id, "stats", padrao_st)
			for k in base:
				novo[k] = int(base[k])
			if int(v) == 0:
				novo.erase(chave)
			else:
				novo[chave] = int(v)
			_gravar_ajuste("itens", id, "stats", novo, padrao_st)
			ed.recarregar_itens()))
	if orig:
		_alterado("itens", id)
	_nota("Quem deixa o item cair se escolhe na aba Monstros (Equipamentos que deixa cair).")


func _material(s: Dictionary) -> void:
	_titulo("Material de saque")
	_linha("Nome", _entrada(str(s.nome), func(v): s.nome = v))
	_num_de(s, "preco", "Preço de venda (ouro)", 0, 1000000, 1)
	_linha("Cor", _cor(str(s.get("cor", "#cccccc")), func(v): s["cor"] = v))
	var formas := {}
	for k in ed.saque:
		formas[str(ed.saque[k].get("forma", "pedra"))] = true
	_linha("Desenho", _opcoes(formas.keys().map(func(f): return [f, f]), str(s.get("forma", "pedra")), func(v): s["forma"] = v))
	_titulo("Quem deixa cair")
	for k in ed.monstros:
		for par in ed.monstros[k].get("saque", []):
			if str(par[0]) == atual:
				_form.add_child(ed._rotulo("%s: %s%%" % [ed.monstros[k].name, str(snappedf(float(par[1]) * 100.0, 0.1))]))


func _op_monstros(com_vazio := false) -> Array:
	var o: Array = [["", "—"]] if com_vazio else []
	for k in ed.monstros:
		o.append([k, str(ed.monstros[k].name)])
	return o


func _missao(q: Dictionary) -> void:
	_titulo("Missão da Elyra")
	_linha("Título", _entrada(str(q.titulo), func(v): q.titulo = v))
	_linha("Tipo", _opcoes([["matar", "Matar monstros"], ["coletar", "Coletar material"]], str(q.tipo), func(v):
		q.tipo = v
		if v == "coletar" and str(q.get("item", "")) == "":
			q["item"] = ed.saque.keys()[0]
		_depois()))
	_linha("Monstro", _opcoes(_op_monstros(), str(q.monstro), func(v): q.monstro = v))
	if str(q.tipo) == "coletar" or q.has("qtd_item"):
		_linha("Material", _opcoes(_op_saque(), str(q.get("item", "")), func(v): q["item"] = v))
	if q.has("qtd_item"):
		_num_de(q, "qtd_item", "Quantidade do material", 1, 1000, 1)
	_num_de(q, "qtd", "Quantidade", 1, 1000, 1)
	_num_de(q, "min", "Nível mínimo", 1, 999, 1)
	_num_de(q, "xp", "Experiência de recompensa", 0, 100000000, 10)
	_num_de(q, "ouro", "Ouro de recompensa", 0, 10000000, 5)
	var h := HBoxContainer.new()
	for passo in [[-1, "Subir na ordem"], [1, "Descer na ordem"]]:
		var d: int = passo[0]
		h.add_child(ed._botao(passo[1], func():
			var i := int(atual)
			var j := clampi(i + d, 0, ed.quests.size() - 1)
			if i == j:
				return
			_mudar(func():
				var t = ed.quests[i]
				ed.quests[i] = ed.quests[j]
				ed.quests[j] = t)
			atual = str(j)
			call("_listar")
			_depois()))
	_form.add_child(h)


## A mochila deste nível só sai derrotando este chefe.
func _mochila(m: Dictionary) -> void:
	_titulo("Mochila de nível %d" % int(m.nivel))
	var chefes: Array = _op_monstros().filter(func(o): return ed.monstros.get(str(o[0]), {}).get("chefe", false) or str(o[0]) == str(m.chefe))
	_linha("Chefe que guarda a mochila", _opcoes(chefes, str(m.chefe), func(v):
		m.chefe = v
		call("_listar")
		_depois()))
	_linha("Onde ele fica (texto da missão)", _entrada(str(m.get("onde", "")), func(v): m["onde"] = v))
	_nota("O nível do chefe deve ser igual ou um pouco acima do nível da mochila.")


## Lista de monstros com quantidade (repetir um monstro aumenta o peso dele no sorteio).
func _pesos(lista: Array, gravar: Callable) -> void:
	var conta := {}
	for t in lista:
		conta[str(t)] = int(conta.get(str(t), 0)) + 1
	var total := maxi(1, lista.size())
	var refazer := func(c: Dictionary):
		var r: Array = []
		for k in c:
			for i in int(c[k]):
				r.append(k)
		gravar.call(r)
	for k in conta:
		var id: String = k
		var h := HBoxContainer.new()
		var op := _opcoes(_op_monstros(), id, func(v):
			var c := conta.duplicate()
			var q: int = c[id]
			c.erase(id)
			c[v] = int(c.get(v, 0)) + q
			refazer.call(c)
			_depois())
		op.custom_minimum_size = Vector2(330, 0)
		h.add_child(op)
		h.add_child(_numero(conta[id], 1, 50, 1, func(v):
			var c := conta.duplicate()
			c[id] = int(v)
			refazer.call(c)
			_depois()))
		h.add_child(ed._rotulo("  %d%% das vezes" % roundi(100.0 * conta[id] / total)))
		h.add_child(ed._botao("Tirar", func():
			var c := conta.duplicate()
			c.erase(id)
			_mudar(func(): refazer.call(c))
			_depois()))
		_form.add_child(h)
	_form.add_child(ed._botao("+ Adicionar monstro", func():
		var livre := ""
		for m in ed.monstros:
			if not conta.has(m) and m != "boneco":
				livre = m
				break
		_mudar(func(): gravar.call(lista + [livre]))
		_depois()))


func _regiao(r: Dictionary) -> void:
	_titulo(str(r.nome))
	_linha("Descrição (wiki)", _entrada(str(r.get("desc", "")), func(v): r["desc"] = v))
	var chars: Array = r.get("dens", {}).keys()
	if chars.is_empty():
		_nota("Esta região não sorteia monstros pelo terreno (só tem chefes). Para pôr monstros nela, use a ferramenta Monstros no mapa.")
	for ch in chars:
		var c: String = ch
		_titulo("Terreno: %s" % ed._nome_terreno(c))
		_linha("Chance de nascer um monstro em cada tile", _porcento(float(r.dens[c]), func(v): r.dens[c] = v, 100.0))
		if not r.get("tabela", {}).has(c):
			continue
		_pesos(r.tabela[c], func(l): r.tabela[c] = l)
	var livres: Array = ed.TERRENOS.filter(func(t): return not chars.has(t[0]) and not "~MQIRl".contains(t[0]))
	_form.add_child(ed._escolha([["", "+ Sortear monstros também em outro terreno…"]] + livres.map(func(t): return [t[0], t[1]]), "", func(v):
		if v == "":
			return
		_mudar(func():
			if not r.has("dens"):
				r["dens"] = {}
				r["tabela"] = {}
			r.dens[v] = 0.01
			r.tabela[v] = ["rato"]
			if not str(r.get("chars", "")).contains(v):
				r["chars"] = str(r.get("chars", "")) + v)
		_depois()))
	_nota("A região vale nos terrenos indicados, a leste da ilha inicial. Chefes: ferramenta \"Chefes e acampamentos\" no mapa.")


func _acampamento(a: Dictionary) -> void:
	_titulo("Acampamento")
	_linha("Nome", _entrada(str(a.nome), func(v): a.nome = v))
	var areas: Array = [["vila", "Vila Abandonada"]]
	for r in ed.regioes:
		if str(r.get("chars", "")) != "":
			areas.append([str(r.nome), str(r.nome)])
	_linha("Região (se não tiver posição fixa)", _opcoes(areas, str(a.get("area", "vila")), func(v): a["area"] = v))
	_linha("Líder", _opcoes(_op_monstros(true), str(a.get("lider", "")), func(v): a["lider"] = v))
	_linha("Nome do líder", _entrada(str(a.get("titulo", "")), func(v): a["titulo"] = v))
	_titulo("Monstros do grupo (cada um conta uma vez por unidade)")
	_pesos(a.get("monstros", []), func(l): a["monstros"] = l)
	_nota("Com líder vazio o jogo escolhe os bichos da região. Posição: ferramenta \"Chefes e acampamentos\" no mapa.")


func _regras() -> void:
	_titulo("Regras gerais do jogo (valem para todos)")
	for f in REGRAS:
		var chave: String = f[0]
		var g: Dictionary = ed.ajustes.get("geral", {})
		var padrao := float(Ajustes.GERAL[chave])
		var v := float(g.get(chave, padrao))
		var grava := func(x: float):
			var s := _sec("geral")
			if is_equal_approx(x, padrao):
				s.erase(chave)
			else:
				s[chave] = x
			if s.is_empty():
				ed.ajustes.erase("geral")
		var c: SpinBox = _porcento(v, grava, 10000.0) if f[2] == "%" else _numero(v, 0, 100000, 1, grava)
		_linha(f[1], c, ed._rotulo("original: %s" % (("%s%%" % str(snappedf(padrao * 100.0, 0.1))) if f[2] == "%" else str(padrao)), Color(0.5, 0.5, 0.55)))


func _combo(k: String) -> void:
	var p: Dictionary = Combos.LISTA[k]
	_titulo(str(p.nome))
	_campo_ajuste("Dano da magia beneficiada", "combos", k, "dano", float(p.dano), "%")
	_campo_ajuste("Tamanho da área", "combos", k, "raio", float(p.raio), "%")
	_linha("Texto no grimório", _entrada(str(_lido("combos", k, "texto", p.texto)), func(v): _gravar_ajuste("combos", k, "texto", v, str(p.texto))))
	_alterado("combos", k)


func _variante(k: String) -> void:
	var p: Dictionary = Variantes.LISTA[k]
	_titulo(str(p.nome))
	for f in [["dano", "Dano"], ["mana", "Mana gasta"], ["cd", "Recarga"], ["raio", "Raio da área"], ["alcance", "Comprimento (cone e linha)"], ["angulo", "Abertura do cone"]]:
		_campo_ajuste(f[1], "variantes", k, f[0], float(p.get(f[0], 1.0)), "%")
	_linha("Texto no grimório", _entrada(str(_lido("variantes", k, "texto", p.texto)), func(v): _gravar_ajuste("variantes", k, "texto", v, str(p.texto))))
	_alterado("variantes", k)


func _conjunto(k: String) -> void:
	var p: Dictionary = ItemSets.LISTA[k]
	_titulo(str(p.nome))
	_campo_ajuste("Nível para usar", "conjuntos", k, "nivel", float(p.nivel), "", 1, 999, 1)
	for par in [["atributos", "Atributos de cada peça"], ["dois", "Bônus com 2 peças"]]:
		var campo: String = par[0]
		_titulo(par[1])
		for a in ATRIBUTOS.slice(0, 6):
			var chave: String = a[0]
			var v: Dictionary = _lido("conjuntos", k, campo, p[campo])
			_linha(a[1], _numero(float(v.get(chave, 0)), 0, 100000, 1, func(x):
				var novo: Dictionary = (_lido("conjuntos", k, campo, p[campo]) as Dictionary).duplicate()
				if int(x) == 0:
					novo.erase(chave)
				else:
					novo[chave] = int(x)
				_gravar_ajuste("conjuntos", k, campo, novo, p[campo])
				ed.recarregar_itens()))
	_nota("Efeito de 4 peças: " + str(p.quatro))
	_alterado("conjuntos", k)


func _casa(k: String) -> void:
	var p: Array = HouseStore.CASAS[k]
	_titulo(str(p[0]))
	_linha("Nome", _entrada(str(_lido("casas", k, "nome", p[0])), func(v): _gravar_ajuste("casas", k, "nome", v, str(p[0]))))
	_campo_ajuste("Preço (ouro)", "casas", k, "preco", float(p[1]), "", 0, 10000000, 50)
	_campo_ajuste("Espaços do baú", "casas", k, "espacos", float(p[2]), "", 1, 1000, 1)
	_alterado("casas", k)


func _fala(k: String) -> void:
	_titulo(k)
	_nota("Uma fala por linha.")
	var t := TextEdit.new()
	t.custom_minimum_size = Vector2(640, 320)
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	var v = ed.falas[k]
	t.text = "\n".join(PackedStringArray(v if v is Array else [str(v)]))
	var ultimo := [t.text]
	t.focus_exited.connect(func():
		if t.text != ultimo[0]:
			ultimo[0] = t.text
			_mudar(func(): ed.falas[k] = Array(t.text.split("\n", false))))
	_form.add_child(t)


# ------------------------------------------------------------ formulários
func _montar() -> void:
	if _form == null:
		return
	for c in _form.get_children():
		c.queue_free()
	if atual == "" or not _entradas().any(func(e): return str(e[0]) == atual):
		_nota("Escolha um item na lista à esquerda.")
		return
	var t: Label = ed._rotulo(atual, Color(0.6, 0.6, 0.65))
	_form.add_child(t)
	match categoria:
		"monstros": _monstro(ed.monstros[atual])
		"classes": _classe(atual)
		"magias": _magia(atual)
		"itens": _item(atual)
		"saque": _material(ed.saque[atual])
		"missoes": _missao(ed.quests[int(atual)])
		"mochilas": _mochila(ed.mochilas[int(atual)])
		"regioes": _regiao(ed.regioes[int(atual)])
		"acampamentos": _acampamento(ed.acampamentos[int(atual)])
		"geral": _regras()
		"combos": _combo(atual)
		"variantes": _variante(atual)
		"conjuntos": _conjunto(atual)
		"casas": _casa(atual)
		"falas": _fala(atual)


func duplicar(novo: String) -> bool:
	if atual == "":
		return false
	var id := _id_limpo(novo)
	if categoria in ["monstros", "saque", "itens"]:
		if id == "" or (categoria == "monstros" and ed.monstros.has(id)) or (categoria == "saque" and ed.saque.has(id)) or (categoria == "itens" and ItemDB.get_item(id) != null):
			ed._diz("Escolha um nome interno que ainda não exista.")
			return false
	ed.marcar()
	match categoria:
		"monstros":
			var m: Dictionary = ed.monstros[atual].duplicate(true)
			m.name = str(m.name) + " (novo)"
			ed.monstros[id] = m
			atual = id
		"saque":
			var s: Dictionary = ed.saque[atual].duplicate(true)
			s.nome = str(s.nome) + " (novo)"
			ed.saque[id] = s
			atual = id
		"itens":
			var base := atual
			if ed.ajustes.get("itens", {}).get(base, {}).has("base"):
				base = str(ed.ajustes.itens[base].base)
			var orig := ItemDB.get_item(atual)
			_sec("itens")[id] = {"base": base, "display_name": orig.display_name + " (novo)", "level_req": orig.level_req, "stats": orig.stats.duplicate()}
			ItemDB._aplicar_ajustes()
			atual = id
		"missoes":
			ed.quests.insert(int(atual) + 1, ed.quests[int(atual)].duplicate(true))
			atual = str(int(atual) + 1)
		"acampamentos":
			var a: Dictionary = ed.acampamentos[int(atual)].duplicate(true)
			a.nome = str(a.nome) + " (novo)"
			a.erase("pos")
			ed.acampamentos.append(a)
			atual = str(ed.acampamentos.size() - 1)
	call("_listar")
	_montar()
	return true


func _pedir_id() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Novo (cópia do selecionado)"
	var v := VBoxContainer.new()
	v.add_child(ed._rotulo("Nome interno (sem espaços nem acentos), ex.: lobo_gigante"))
	var e := LineEdit.new()
	v.add_child(e)
	d.add_child(v)
	add_child(d)
	d.confirmed.connect(func():
		duplicar(e.text)
		d.queue_free())
	d.canceled.connect(d.queue_free)
	d.popup_centered(Vector2i(480, 160))


## Onde um monstro é usado (para não apagar o que o jogo precisa).
func usos_monstro(id: String) -> PackedStringArray:
	var u := PackedStringArray()
	for r in ed.regioes:
		for ch in r.get("tabela", {}):
			if r.tabela[ch].has(id):
				u.append("região " + str(r.nome))
				break
		for c in r.get("chefes", []):
			if str(c.tipo) == id:
				u.append("chefe em " + str(r.nome))
	for a in ed.acampamentos:
		if str(a.get("lider", "")) == id or a.get("monstros", []).has(id):
			u.append("acampamento " + str(a.nome))
	for q in ed.quests:
		if str(q.get("monstro", "")) == id:
			u.append("missão " + str(q.titulo))
	for s in ed.spawns:
		if str(s.tipo) == id:
			u.append("monstro posto no mapa")
			break
	if id in ["rato", "cobra", "aranha_jovem", "bandido_novato", "morcego", "bandido", "golem", "cultista", "boneco"]:
		u.append("nascimento fixo na vila e nos morros")
	return u
