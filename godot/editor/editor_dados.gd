extends HBoxContainer
## Telas de dados do editor do jogo: monstros, personagens, magias, itens, saque, missões,
## regiões, acampamentos, combos, variantes, conjuntos, casas, regras e falas.
## Os dados ficam no editor (ed.*), que cuida de desfazer, salvar e publicar.

const CATEGORIAS := [["monstros", "Monstros"], ["classes", "Personagens (classes)"], ["magias", "Magias"], ["itens", "Itens e equipamentos"],
	["saque", "Materiais de saque"], ["missoes", "Missões"], ["regioes", "Onde os monstros nascem (regiões)"], ["acampamentos", "Acampamentos"],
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
	["mult_vida_comum", "Multiplicador de vida: monstros comuns", "%"], ["mult_vida_elite", "Multiplicador de vida: Elites e líderes", "%"],
	["mult_vida_chefe", "Multiplicador de vida: chefes", "%"], ["elite_vida", "Vida do Elite", "%"], ["elite_dano", "Dano do Elite", "%"], ["elite_xp", "Experiência do Elite", "%"],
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


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(330, 0)
	add_child(esq)
	var cat: OptionButton = ed._escolha(CATEGORIAS, categoria, func(v):
		categoria = v
		atual = ""
		_busca.text = ""
		atualizar())
	esq.add_child(cat)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Procurar…"
	_busca.text_changed.connect(func(_t): _listar())
	esq.add_child(_busca)
	_lista = ItemList.new()
	_lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lista.focus_mode = Control.FOCUS_NONE
	_lista.item_selected.connect(func(i):
		atual = str(_chaves[i])
		_montar())
	esq.add_child(_lista)
	_botoes = HBoxContainer.new()
	esq.add_child(_botoes)
	var rol := ScrollContainer.new()
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rol)
	_form = VBoxContainer.new()
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form.add_theme_constant_override("separation", 5)
	rol.add_child(_form)


## Recarrega a lista e o formulário (depois de trocar de categoria, desfazer ou recarregar).
func atualizar() -> void:
	Ajustes.usar(ed.ajustes)
	_listar()
	_montar()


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


func _listar() -> void:
	var q := _busca.text.strip_edges().to_lower()
	_lista.clear()
	_chaves = []
	for e in _entradas():
		if q != "" and not (str(e[1]).to_lower().contains(q) or str(e[0]).to_lower().contains(q)):
			continue
		_chaves.append(e[0])
		_lista.add_item(str(e[1]))
	if atual == "" and not _chaves.is_empty():
		atual = str(_chaves[0])
	var i := _chaves.map(func(c): return str(c)).find(atual)
	if i >= 0:
		_lista.select(i)
	_montar_botoes()


func _montar_botoes() -> void:
	for c in _botoes.get_children():
		c.queue_free()
	if categoria in ["monstros", "saque", "itens"]:
		_botoes.add_child(ed._botao("Novo (cópia)", func(): _pedir_id()))
		_botoes.add_child(ed._botao("Apagar", func(): apagar()))
	elif categoria in ["missoes", "acampamentos"]:
		_botoes.add_child(ed._botao("Novo (cópia)", func(): duplicar("")))
		_botoes.add_child(ed._botao("Apagar", func(): apagar()))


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


func _id_limpo(t: String) -> String:
	var r := ""
	for c in t.strip_edges().to_lower().replace(" ", "_"):
		if "abcdefghijklmnopqrstuvwxyz0123456789_".contains(c):
			r += c
	return r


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
	_listar()
	_montar()
	return true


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


func apagar() -> bool:
	if atual == "":
		return false
	if categoria == "monstros":
		var u := usos_monstro(atual)
		if not u.is_empty():
			ed._popup("Não dá para apagar", "Este monstro é usado em:\n" + "\n".join(u.slice(0, 8)))
			return false
	if categoria == "saque":
		for k in ed.monstros:
			for par in ed.monstros[k].get("saque", []):
				if str(par[0]) == atual:
					ed._popup("Não dá para apagar", "%s ainda deixa cair este material." % ed.monstros[k].name)
					return false
	if categoria == "itens" and not ed.ajustes.get("itens", {}).get(atual, {}).has("base"):
		ed._popup("Item do jogo", "Os itens originais não podem ser apagados (só os criados aqui). Use \"Voltar ao original\" para desfazer mudanças.")
		return false
	ed.marcar()
	match categoria:
		"monstros": ed.monstros.erase(atual)
		"saque": ed.saque.erase(atual)
		"itens":
			_sec("itens").erase(atual)
			ItemDB.items.erase(StringName(atual))
		"missoes": ed.quests.remove_at(int(atual))
		"acampamentos": ed.acampamentos.remove_at(int(atual))
	atual = ""
	_listar()
	_montar()
	return true


# ------------------------------------------------------------ peças do formulário
func _titulo(t: String) -> void:
	var l: Label = ed._rotulo(t, Color(1, 0.82, 0.4))
	l.add_theme_font_size_override("font_size", 17)
	_form.add_child(HSeparator.new())
	_form.add_child(l)


func _nota(t: String) -> void:
	var l: Label = ed._rotulo(t, Color(0.65, 0.65, 0.7))
	l.custom_minimum_size = Vector2(400, 0)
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


func _cor(valor: String, ao_mudar: Callable) -> ColorPickerButton:
	var c := ColorPickerButton.new()
	c.color = Color.html(valor) if Color.html_is_valid(valor) else Color.WHITE
	c.edit_alpha = false
	c.popup_closed.connect(func():
		var h := "#" + c.color.to_html(false)
		if h != valor:
			_mudar(func(): ao_mudar.call(h)))
	return c


func _depois() -> void:
	_montar.call_deferred()


func _op_monstros(com_vazio := false) -> Array:
	var o: Array = [["", "—"]] if com_vazio else []
	for k in ed.monstros:
		o.append([k, str(ed.monstros[k].name)])
	return o


func _op_saque() -> Array:
	return ed.saque.keys().map(func(k): return [k, str(ed.saque[k].nome)])


func _ids_itens() -> Array:
	var out: Array = []
	for id in ItemDB.items:
		if not String(id).contains("#"):
			out.append(String(id))
	out.sort()
	return out


func _op_itens() -> Array:
	return _ids_itens().map(func(i): return [i, str(ItemDB.get_item(i).display_name)])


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


# ------------------------------------------------------------ valores com padrão do jogo (ajustes.json)
func _sec(nome: String) -> Dictionary:
	if not ed.ajustes.has(nome):
		ed.ajustes[nome] = {}
	return ed.ajustes[nome]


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


func _lido(secao: String, chave: String, campo: String, padrao):
	return ed.ajustes.get(secao, {}).get(chave, {}).get(campo, padrao)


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
			_listar()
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
		"regioes": _regiao(ed.regioes[int(atual)])
		"acampamentos": _acampamento(ed.acampamentos[int(atual)])
		"geral": _regras()
		"combos": _combo(atual)
		"variantes": _variante(atual)
		"conjuntos": _conjunto(atual)
		"casas": _casa(atual)
		"falas": _fala(atual)


func _num_de(d: Dictionary, chave: String, rotulo: String, minimo: float, maximo: float, passo: float, padrao := 0.0) -> void:
	_linha(rotulo, _numero(float(d.get(chave, padrao)), minimo, maximo, passo, func(v): d[chave] = v))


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
	var caminho := "res://data/items/%s.tres" % id
	return load(caminho) if ResourceLoader.exists(caminho) else null


func _item_valor(id: String, campo: String):
	var it := ItemDB.get_item(id)
	return _lido("itens", id, campo, it.get(campo) if it else 0)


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


func _missao(q: Dictionary) -> void:
	_titulo("Missão da Elyra")
	_linha("Título", _entrada(str(q.titulo), func(v): q.titulo = v))
	_linha("Tipo", _opcoes([["matar", "Matar monstros"], ["coletar", "Coletar material"]], str(q.tipo), func(v):
		q.tipo = v
		if v == "coletar" and str(q.get("item", "")) == "":
			q["item"] = ed.saque.keys()[0]
		_depois()))
	_linha("Monstro", _opcoes(_op_monstros(), str(q.monstro), func(v): q.monstro = v))
	if str(q.tipo) == "coletar":
		_linha("Material", _opcoes(_op_saque(), str(q.get("item", "")), func(v): q["item"] = v))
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
			_listar()
			_depois()))
	_form.add_child(h)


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
		var c: SpinBox = _porcento(v, grava, 100000.0) if f[2] == "%" else _numero(v, 0, 100000, 1, grava)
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
