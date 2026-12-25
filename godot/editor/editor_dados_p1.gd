## Parte 1 de 3 de editor_dados.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends HBoxContainer

## Telas de dados do editor do jogo: monstros, personagens, magias, itens, saque, missões,
## regiões, acampamentos, combos, variantes, conjuntos, casas, regras e falas.
## Os dados ficam no editor (ed.*), que cuida de desfazer, salvar e publicar.

const CATEGORIAS := [["monstros", "Monstros"], ["classes", "Personagens (classes)"], ["magias", "Magias"], ["itens", "Itens e equipamentos"],
	["saque", "Materiais de saque"], ["missoes", "Missões"], ["mochilas", "Mochilas (chefe de cada nível)"], ["regioes", "Onde os monstros nascem (regiões)"], ["acampamentos", "Acampamentos"],
	["geral", "Regras gerais"], ["combos", "Combos"], ["variantes", "Variantes de magia"], ["conjuntos", "Conjuntos"], ["casas", "Casas à venda"], ["falas", "Falas dos moradores"]]
const ELEMENTOS := ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]
const ATRIBUTOS := [["vida", "Vida"], ["mana", "Mana"], ["defesa", "Defesa"], ["magia", "Magias (%)"], ["ataque", "Ataque"], ["velocidade", "Velocidade (%)"],
	["fogo", "Fogo (%)"], ["lava", "Lava (%)"], ["agua", "Água (%)"], ["gelo", "Gelo (%)"], ["vento", "Vento (%)"], ["raio", "Raio (%)"], ["terra", "Terra (%)"], ["natureza", "Natureza (%)"], ["luz", "Luz (%)"]]
const HABILIDADES := {"disparo": "Disparo (atira no alvo)", "salto": "Salto (pula em cima)", "onda": "Onda (fere em volta)", "dreno": "Dreno (rouba vida)", "cura": "Cura um aliado", "uivo": "Grito (fortalece o grupo)"}
## Campos de cada tipo de habilidade: [chave, rótulo, mínimo, máximo, passo, padrão].
const CAMPOS_HAB := {
	"cd": ["Recarga (segundos)", 0.5, 120, 0.5, 6.0], "alcance": ["Alcance (tiles)", 1, 14, 0.5, 6.0], "poder": ["Dano: % do ataque", 0, 2000, 5, 1.2],
	"raio": ["Raio da onda (tiles)", 0.5, 8, 0.1, 2.0], "area": ["Área da explosão (tiles, 0 = só o alvo)", 0, 6, 0.1, 0.0],
	"vel": ["Velocidade do projétil", 100, 900, 10, 360.0], "tamanho": ["Tamanho do projétil", 0.5, 4, 0.1, 1.0], "dur": ["Duração (segundos)", 1, 60, 1, 8.0],
}
const HAB_USA := {"disparo": ["cd", "alcance", "poder", "area", "vel", "tamanho"], "salto": ["cd", "alcance", "poder"], "onda": ["cd", "raio", "poder"],
	"dreno": ["cd", "alcance", "poder"], "cura": ["cd", "poder"], "uivo": ["cd", "dur"]}
const EFEITOS := [["", "nenhum"], ["veneno", "veneno (dano por segundo)"], ["lento", "deixa lento"], ["preso", "prende no lugar"], ["atordoado", "atordoa"]]
const REGRAS := [["xp", "Experiência dos monstros", "%"], ["ouro", "Ouro dos monstros", "%"], ["vida_monstros", "Vida dos monstros", "%"], ["dano_monstros", "Dano dos monstros", "%"],
	["respawn", "Tempo para os monstros voltarem", "%"], ["monstros_no_mapa", "Quantidade de monstros sorteados no mapa", "%"], ["chance_elite", "Chance de nascer Elite", "%"],
	["mult_vida_ilha", "Vida dos monstros das ilhas (nível 250+)", "%"], ["mult_vida_ilha_elite", "Vida dos elites das ilhas", "%"], ["mult_vida_ilha_chefe", "Vida dos chefes das ilhas", "%"], ["cc_recarga", "Recarga entre controles de grupo no mesmo monstro (segundos)", ""], ["elite_vida", "Vida do Elite", "%"], ["elite_dano", "Dano do Elite", "%"], ["elite_xp", "Experiência do Elite", "%"],
	["drop_equip_comum", "Chance de equipamento (monstro comum)", "%"], ["drop_equip_elite", "Chance de equipamento (Elite)", "%"],
	["conjunto_chefe", "Chance de peça de conjunto (chefe)", "%"], ["conjunto_bau", "Chance de peça de conjunto (baú)", "%"], ["conjunto_elite", "Chance de peça de conjunto (Elite)", "%"],
	["perda_morte", "Experiência perdida ao morrer", "%"], ["preco_pocao", "Preço de cada poção (ouro)", ""]]
const CLASSE_CAMPOS := [["dano", "Dano das magias e do golpe", "%"], ["cura", "Cura (magias de Luz)", "%"], ["defesa", "Resistência a dano", "%"], ["velocidade", "Velocidade de andar", "%"],
	["vida_base", "Vida no nível 1", ""], ["vida_nivel", "Vida a mais por nível", ""], ["mana_base", "Mana no nível 1", ""], ["mana_nivel", "Mana a mais por nível", ""],
	["mana_seg", "Mana recuperada por segundo", ""], ["vida_seg", "Vida recuperada por segundo", ""]]

var ed: Control
var categoria := "monstros"
var atual := ""
var _lista: ItemList
var _busca: LineEdit
var _form: VBoxContainer
var _botoes: HBoxContainer
var _chaves: Array = []


func _ids_itens() -> Array:
	var out: Array = []
	for voc in ItemDB.Classe.ESTILOS:      # os itens do jogo são os conjuntos por classe
		for nv in ItemDB.Classe.niveis(voc):
			out.append_array(ItemDB.Classe.kit(nv, voc))
	for id in ed.ajustes.get("itens", {}):
		if not out.has(str(id)):
			out.append(str(id))
	out.sort()
	return out


func _lido(secao: String, chave: String, campo: String, padrao):
	return ed.ajustes.get(secao, {}).get(chave, {}).get(campo, padrao)


func _item_valor(id: String, campo: String):
	var it := ItemDB.get_item(id)
	return _lido("itens", id, campo, it.get(campo) if it else 0)


# ------------------------------------------------------------ lista
func _entradas() -> Array:
	var out: Array = []
	match categoria:
		"monstros":
			for k in ed.monstros:
				var m: Dictionary = ed.monstros[k]
				out.append([k, "%s%s  (nv %d)" % ["★ " if m.get("chefe", false) else "", m.name, int(m.get("nivel", 1))]])
		"classes":
			for k in MageClass.ORDER:
				out.append([k, MageClass.info(k).nome])
		"magias":
			for el in Spellbook.ELEMENTS:
				var e: Dictionary = Spellbook.ELEMENTS[el]
				for t in e.magias.size():
					var id := "%s:%d" % [el, t + 1]
					out.append([id, "%s %d · %s" % [e.nome, t + 1, Spells.get_spell(id, "fogo").get("nome", "")]])
			for t in [3, 7, 8]:
				out.append(["fus:%d" % t, "Fusão %d (%s)" % [t, " / ".join(MageClass.ORDER.map(func(c): return Spellbook.FUSOES[c][0 if t == 3 else (1 if t == 7 else 2)]))]])
		"itens":
			for id in _ids_itens():
				out.append([id, "%s  (nv %d)" % [ItemDB.get_item(id).display_name if ItemDB.get_item(id) else id, _item_valor(id, "level_req")]])
		"saque":
			for k in ed.saque:
				out.append([k, "%s  (%d ouro)" % [ed.saque[k].nome, int(ed.saque[k].preco)]])
		"missoes":
			for i in ed.quests.size():
				out.append([str(i), "%d. %s" % [i + 1, ed.quests[i].titulo]])
		"mochilas":
			for i in ed.mochilas.size():
				out.append([str(i), "nv %d · %s" % [int(ed.mochilas[i].nivel), ed._nome_monstro(str(ed.mochilas[i].chefe))]])
		"regioes":
			for i in ed.regioes.size():
				out.append([str(i), str(ed.regioes[i].nome)])
		"acampamentos":
			for i in ed.acampamentos.size():
				out.append([str(i), str(ed.acampamentos[i].nome)])
		"geral":
			out.append(["geral", "Todas as regras"])
		"combos":
			for k in Combos.LISTA:
				out.append([k, "%s (depois de: %s)" % [Combos.LISTA[k].nome, k]])
		"variantes":
			for k in Variantes.LISTA:
				out.append([k, str(Variantes.LISTA[k].nome)])
		"conjuntos":
			for k in ItemSets.LISTA:
				out.append([k, str(ItemSets.LISTA[k].nome)])
		"casas":
			for k in HouseStore.CASAS:
				out.append([k, "%s (%s)" % [HouseStore.dados(k)[0], k]])
		"falas":
			for k in ed.falas:
				out.append([k, str(k)])
	return out


func _id_limpo(t: String) -> String:
	var r := ""
	for c in t.strip_edges().to_lower().replace(" ", "_"):
		if "abcdefghijklmnopqrstuvwxyz0123456789_".contains(c):
			r += c
	return r


# ------------------------------------------------------------ valores com padrão do jogo (ajustes.json)
func _sec(nome: String) -> Dictionary:
	if not ed.ajustes.has(nome):
		ed.ajustes[nome] = {}
	return ed.ajustes[nome]


func _nota(t: String) -> void:
	var l: Label = ed._rotulo(t, Color(0.65, 0.65, 0.7))
	l.custom_minimum_size = Vector2(400, 0)
	_form.add_child(l)


# ------------------------------------------------------------ peças do formulário
func _titulo(t: String) -> void:
	var l: Label = ed._rotulo(t, Color(1, 0.82, 0.4))
	l.add_theme_font_size_override("font_size", 17)
	_form.add_child(HSeparator.new())
	_form.add_child(l)


func _linha(rotulo: String, controle: Control, extra: Control = null, onde: Control = null) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = rotulo
	l.custom_minimum_size = Vector2(330, 0)
	l.clip_text = true
	h.add_child(l)
	controle.custom_minimum_size = Vector2(maxf(controle.custom_minimum_size.x, 220), controle.custom_minimum_size.y)
	h.add_child(controle)
	if extra:
		h.add_child(extra)
	(onde if onde else _form).add_child(h)


## Muda um valor: guarda para desfazer, aplica e avisa o resto do editor.
func _mudar(cb: Callable) -> void:
	ed.marcar()
	cb.call()
	Ajustes.usar(ed.ajustes)


func _numero(valor: float, minimo: float, maximo: float, passo: float, ao_mudar: Callable, sufixo := "") -> SpinBox:
	var s := SpinBox.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = passo
	s.allow_greater = true
	s.suffix = sufixo
	s.value = valor
	s.value_changed.connect(func(v): _mudar(func(): ao_mudar.call(v)))
	return s


## Número guardado como fração (1.0 = 100%) e mostrado como porcentagem.
func _porcento(valor: float, ao_mudar: Callable, maximo := 1000.0) -> SpinBox:
	return _numero(valor * 100.0, 0, maximo, 0.1, func(v): ao_mudar.call(v / 100.0), "%")


func _entrada(valor: String, ao_mudar: Callable) -> LineEdit:
	var e := LineEdit.new()
	e.text = valor
	var ultimo := [valor]
	var feito := func(t: String):
		if t != ultimo[0]:
			ultimo[0] = t
			_mudar(func(): ao_mudar.call(t))
	e.text_submitted.connect(feito)
	e.focus_exited.connect(func(): feito.call(e.text))
	return e


func _marca(valor: bool, texto: String, ao_mudar: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = texto
	c.button_pressed = valor
	c.toggled.connect(func(v): _mudar(func(): ao_mudar.call(v)))
	return c


func _opcoes(lista: Array, valor: String, ao_mudar: Callable) -> OptionButton:
	return ed._escolha(lista, valor, func(v): _mudar(func(): ao_mudar.call(v)))


func _depois() -> void:
	Callable(self, "_montar").call_deferred()


func _op_saque() -> Array:
	return ed.saque.keys().map(func(k): return [k, str(ed.saque[k].nome)])


func _op_itens() -> Array:
	return _ids_itens().filter(func(i): return ItemDB.get_item(i) != null).map(func(i): return [i, str(ItemDB.get_item(i).display_name)])


## Lista de [id, chance]: escolher o que cai e a porcentagem.
func _quedas(titulo: String, dono: Dictionary, chave: String, opcoes: Array) -> void:
	_titulo(titulo)
	var lista: Array = dono.get(chave, [])
	for i in lista.size():
		var par: Array = lista[i]
		var n: int = i
		var h := HBoxContainer.new()
		var op := _opcoes(opcoes, str(par[0]), func(v): par[0] = v)
		op.custom_minimum_size = Vector2(330, 0)
		h.add_child(op)
		var p := _porcento(float(par[1]), func(v): par[1] = v, 100.0)
		p.custom_minimum_size = Vector2(130, 0)
		h.add_child(p)
		h.add_child(ed._botao("Tirar", func():
			_mudar(func(): lista.remove_at(n))
			_depois()))
		_form.add_child(h)
	if not opcoes.is_empty():
		_form.add_child(ed._botao("+ Adicionar", func():
			_mudar(func():
				if not dono.has(chave):
					dono[chave] = []
				dono[chave].append([opcoes[0][0], 0.1]))
			_depois()))


func _num_de(d: Dictionary, chave: String, rotulo: String, minimo: float, maximo: float, passo: float, padrao := 0.0) -> void:
	_linha(rotulo, _numero(float(d.get(chave, padrao)), minimo, maximo, passo, func(v): d[chave] = v))


func _efeito(d: Dictionary, chave: String, rotulo: String) -> void:
	var ef: Dictionary = d.get(chave, {})
	_linha(rotulo, _opcoes(EFEITOS, str(ef.get("tipo", "")), func(v):
		if v == "":
			d.erase(chave)
		else:
			d[chave] = {"tipo": v, "dur": ef.get("dur", 3.0), "poder": ef.get("poder", 2.0), "chance": ef.get("chance", 0.4)}
		_depois()))
	if ef.is_empty():
		return
	_linha("    Chance de aplicar", _porcento(float(ef.get("chance", 1.0)), func(v): ef["chance"] = v, 100.0))
	_linha("    Duração (segundos)", _numero(float(ef.get("dur", 3.0)), 0.5, 60, 0.5, func(v): ef["dur"] = v))
	if str(ef.tipo) == "veneno":
		_linha("    Dano por segundo", _numero(float(ef.get("poder", 2.0)), 0, 10000, 0.5, func(v): ef["poder"] = v))


func _cor(valor: String, ao_mudar: Callable) -> ColorPickerButton:
	var c := ColorPickerButton.new()
	c.color = Color.html(valor) if Color.html_is_valid(valor) else Color.WHITE
	c.edit_alpha = false
	c.popup_closed.connect(func():
		var h := "#" + c.color.to_html(false)
		if h != valor:
			_mudar(func(): ao_mudar.call(h)))
	return c


## Todas as magias que algum monstro já usa, para copiar.
func _catalogo() -> Array:
	var vistos := {}
	var out: Array = []
	for k in ed.monstros:
		for h in ed.monstros[k].get("habilidades", []):
			var nome := str(h.get("nome", h.tipo))
			if not vistos.has(nome):
				vistos[nome] = true
				out.append([nome, "%s — %s (%s)" % [nome, HABILIDADES.get(h.tipo, h.tipo), ed.monstros[k].name], h])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


func _magias_monstro(m: Dictionary) -> void:
	_titulo("Magias que o monstro lança")
	var lista: Array = m.get("habilidades", [])
	for i in lista.size():
		var h: Dictionary = lista[i]
		var n: int = i
		var cab := HBoxContainer.new()
		cab.add_child(ed._rotulo("▸ Magia %d: %s" % [i + 1, h.get("nome", "")], Color(0.6, 0.85, 1.0)))
		cab.add_child(ed._botao("Tirar esta magia", func():
			_mudar(func(): lista.remove_at(n))
			_depois()))
		_form.add_child(cab)
		_linha("Tipo", _opcoes(HABILIDADES.keys().map(func(k): return [k, HABILIDADES[k]]), str(h.tipo), func(v):
			h.tipo = v
			for c in HAB_USA[v]:
				if not h.has(c):
					h[c] = CAMPOS_HAB[c][4]
			_depois()))
		_linha("Nome (aparece em cima dele)", _entrada(str(h.get("nome", "")), func(v): h["nome"] = v))
		_linha("Descrição (define o visual: fogo, gelo, teia…)", _entrada(str(h.get("desc", "")), func(v): h["desc"] = v))
		for c in HAB_USA.get(str(h.tipo), []):
			var chave: String = c
			var info: Array = CAMPOS_HAB[chave]
			if chave == "poder":
				var rot := "Cura: % da vida do aliado" if h.tipo == "cura" else str(info[0])
				_linha(rot, _porcento(float(h.get(chave, info[4])), func(v): h[chave] = v, 2000.0))
			else:
				_linha(str(info[0]), _numero(float(h.get(chave, info[4])), info[1], info[2], info[3], func(v): h[chave] = v))
		_linha("Cor", _cor(str(h.get("cor", "#ffd27a")), func(v): h["cor"] = v))
		if str(h.tipo) in ["disparo", "salto", "onda", "dreno"]:
			_efeito(h, "efeito", "Efeito")
	var cat := _catalogo()
	var escolha: OptionButton = ed._escolha([["", "+ Copiar magia de outro monstro…"]] + cat.map(func(c): return [c[0], c[1]]), "", func(v):
		for c in cat:
			if c[0] == v:
				_mudar(func():
					if not m.has("habilidades"):
						m["habilidades"] = []
					m.habilidades.append((c[2] as Dictionary).duplicate(true)))
				_depois())
	_form.add_child(escolha)
	_form.add_child(ed._botao("+ Criar magia nova", func():
		_mudar(func():
			if not m.has("habilidades"):
				m["habilidades"] = []
			m.habilidades.append({"tipo": "disparo", "nome": "Nova Magia", "desc": "", "cd": 6, "alcance": 6, "poder": 1.2, "cor": "#ff7a2a"}))
		_depois()))


func _monstro(m: Dictionary) -> void:
	_titulo("Básico")
	_linha("Nome", _entrada(str(m.name), func(v): m.name = v))
	_linha("Descrição (aparece na wiki)", _entrada(str(m.get("desc", "")), func(v): m["desc"] = v))
	_linha("Região (aparece na wiki)", _entrada(str(m.get("regiao", "")), func(v): m["regiao"] = v))
	_linha("Chefe", _marca(bool(m.get("chefe", false)), "luta em fases e tem equipamento próprio", func(v):
		m["chefe"] = v
		if v and not m.has("respawn"):
			m["respawn"] = 240))
	_titulo("Atributos")
	_num_de(m, "nivel", "Nível", 1, 999, 1, 1)
	_num_de(m, "hp", "Vida", 1, 10000000, 1)
	_num_de(m, "atk", "Ataque (dano do golpe)", 0, 100000, 0.1)
	_num_de(m, "def", "Defesa", 0, 100000, 0.1)
	_num_de(m, "xp", "Experiência que dá", 0, 10000000, 1)
	if not m.has("gold"):
		m["gold"] = [0, 0]
	_linha("Ouro mínimo", _numero(m.gold[0], 0, 1000000, 1, func(v): m.gold[0] = v))
	_linha("Ouro máximo", _numero(m.gold[1], 0, 1000000, 1, func(v): m.gold[1] = v))
	_num_de(m, "speed", "Velocidade", 0, 300, 1)
	_num_de(m, "range", "Alcance do golpe (tiles)", 0.5, 14, 0.1)
	_num_de(m, "aspd", "Segundos entre golpes", 0.2, 20, 0.1)
	_num_de(m, "aggro", "Distância em que percebe o jogador (tiles)", 0, 20, 0.5)
	_num_de(m, "scale", "Tamanho", 0.3, 6, 0.05, 1.0)
	_linha("Vida recuperada por segundo (% da vida)", _porcento(float(m.get("regen", 0.0)), func(v):
		if v > 0.0: m["regen"] = v
		else: m.erase("regen"), 100.0))
	_num_de(m, "respawn", "Segundos para voltar (só chefes)", 5, 100000, 5, 30)
	_titulo("Golpe normal")
	_linha("Atira de longe", _marca(m.has("proj"), "dispara um projétil", func(v):
		if v:
			m["proj"] = "#ff661a"
			m.range = maxf(float(m.range), 4.0)
		else:
			m.erase("proj")
		_depois()))
	_linha("Elemento do monstro", _opcoes([["", "nenhum"]] + ELEMENTOS.map(func(e): return [e, e]), str(m.get("el", "")), func(v):
		if v == "": m.erase("el")
		else: m["el"] = v))
	_efeito(m, "efeito_ataque", "Efeito do golpe")
	_titulo("Fraquezas (+40% de dano) e resistências (−45%)")
	for par in [["fraco", "Fraco contra"], ["resiste", "Resiste a"]]:
		var chave: String = par[0]
		var h := HFlowContainer.new()
		h.custom_minimum_size = Vector2(560, 0)
		for e in ELEMENTOS:
			var el: String = e
			h.add_child(_marca(m.get(chave, []).has(el), el, func(v):
				var l: Array = m.get(chave, []).duplicate()
				l.erase(el)
				if v:
					l.append(el)
				m[chave] = l))
		_linha(par[1], h)
	_magias_monstro(m)
	_quedas("Materiais que deixa cair (vendem no Brann)", m, "saque", _op_saque())
	_quedas("Equipamentos que deixa cair (chance própria de cada um)", m, "itens_caem", _op_itens())
	if bool(m.get("chefe", false)):
		_titulo("Equipamento de chefe")
		_linha("Item", _opcoes([["", "nenhum"]] + _op_itens(), str(m.get("drop", "")), func(v): m["drop"] = v))
		_linha("Chance", _porcento(float(m.get("drop_chance", 0.3)), func(v): m["drop_chance"] = v, 100.0))
	_nota("Perto da vila os monstros sorteados têm o nível limitado pela distância (vida e dano diminuem junto). Monstros postos à mão no mapa usam os números daqui.")


## Guarda a mudança; se voltar ao valor original, apaga a mudança.
func _gravar_ajuste(secao: String, chave: String, campo: String, valor, padrao) -> void:
	var s := _sec(secao)
	if not s.has(chave):
		s[chave] = {}
	if typeof(valor) == typeof(padrao) and valor == padrao or (valor is float and (padrao is float or padrao is int) and is_equal_approx(valor, float(padrao))):
		s[chave].erase(campo)
	else:
		s[chave][campo] = valor
	if s[chave].is_empty():
		s.erase(chave)
	if s.is_empty():
		ed.ajustes.erase(secao)


func _alterado(secao: String, chave: String) -> void:
	var tem: bool = ed.ajustes.get(secao, {}).has(chave)
	if tem:
		_form.add_child(ed._botao("Voltar ao original", func():
			_mudar(func():
				ed.ajustes[secao].erase(chave)
				if ed.ajustes[secao].is_empty():
					ed.ajustes.erase(secao))
			if secao == "itens":
				ed.recarregar_itens()
			call("_listar")
			_depois()))


func _campo_ajuste(rotulo: String, secao: String, chave: String, campo: String, padrao: float, tipo := "", minimo := 0.0, maximo := 100000.0, passo := 0.1) -> void:
	var v := float(_lido(secao, chave, campo, padrao))
	var c: SpinBox
	if tipo == "%":
		c = _porcento(v, func(x): _gravar_ajuste(secao, chave, campo, x, padrao), 10000.0)
	else:
		c = _numero(v, minimo, maximo, passo, func(x): _gravar_ajuste(secao, chave, campo, x, padrao))
	var orig := "original: %s" % (("%d%%" % roundi(padrao * 100.0)) if tipo == "%" else str(snappedf(padrao, 0.01)))
	_linha(rotulo, c, ed._rotulo(orig, Color(0.5, 0.5, 0.55)))
