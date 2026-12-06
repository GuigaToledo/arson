## Parte 3 de 3 de editor_dados.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://editor/editor_dados_p2.gd"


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


func _montar_botoes() -> void:
	for c in _botoes.get_children():
		c.queue_free()
	if categoria in ["monstros", "saque", "itens"]:
		_botoes.add_child(ed._botao("Novo (cópia)", func(): _pedir_id()))
		_botoes.add_child(ed._botao("Apagar", func(): apagar()))
	elif categoria in ["missoes", "acampamentos"]:
		_botoes.add_child(ed._botao("Novo (cópia)", func(): duplicar("")))
		_botoes.add_child(ed._botao("Apagar", func(): apagar()))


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


## Recarrega a lista e o formulário (depois de trocar de categoria, desfazer ou recarregar).
func atualizar() -> void:
	Ajustes.usar(ed.ajustes)
	_listar()
	_montar()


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
