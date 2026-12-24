extends CanvasLayer
## Top Rank: os 100 primeiros em nível, magia, produção, dano por segundo e cura por segundo.
## Aberto pela tela inicial e pelo menu do jogo. Não muda regra nenhuma: só lê o servidor.

var nome := ""
var _cat := "nivel"
var _col: VBoxContainer
var _lista: VBoxContainer
var _eu: Label
var _oficios: HBoxContainer


func _ready() -> void:
	layer = 30
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.35)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_col = UiKit.montar_janela(self, Vector2(720, 560), queue_free)
	_col.add_child(UiKit.cabeca("Top Rank", 24))
	_abas()
	_eu = UiKit.label("", 14, UiKit.DIM)
	_eu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_col.add_child(_eu)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 360)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(sc)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 2)
	sc.add_child(_lista)
	_carregar()


func _abas() -> void:
	if _oficios and is_instance_valid(_oficios):
		_col.remove_child(_oficios)
		_oficios.queue_free()
		_oficios = null
	var principal := "producao" if _cat.begins_with("producao") else _cat
	var faixa := UiKit.abas([
		["nivel", "Nível"], ["magia", "Magia"], ["producao", "Produção"], ["dano", "Dano/s"], ["cura", "Cura/s"],
	], principal, _trocar)
	faixa.name = "AbasRank"
	var velha := _col.get_node_or_null("AbasRank")
	if velha:
		_col.remove_child(velha)
		velha.queue_free()
	_col.add_child(faixa)
	_col.move_child(faixa, 1)
	if _cat.begins_with("producao"):
		_oficios = UiKit.abas([
			["producao", "Geral"], ["producao:mineracao", "Mineração"], ["producao:marcenaria", "Madeira"],
			["producao:ferraria", "Ferraria"], ["producao:joalheria", "Joalheria"], ["producao:alfaiataria", "Tecido"],
			["producao:encadernacao", "Livros"], ["producao:criacao", "Criação"], ["producao:cultivo", "Cultivo"],
			["producao:curtume", "Curtume"],
		], _cat, _trocar)
		_col.add_child(_oficios)
		_col.move_child(_oficios, 2)


func _trocar(cat: String) -> void:
	_cat = cat
	_abas()
	_carregar()


func _carregar() -> void:
	for c in _lista.get_children():
		c.queue_free()
	_eu.text = "Carregando..."
	if nome == "":
		nome = Chars.nome
	var r: Dictionary = await Conta.ranking(_cat)
	if not is_inside_tree():
		return
	if not r.get("ok", false):
		_eu.text = str(r.get("erro", "Sem internet."))
		return
	var eu: Dictionary = r.get("eu", {})
	_eu.text = "Você está em %dº, com %s." % [int(eu.get("pos", 0)), _valor(int(eu.get("valor", 0)))] if not eu.is_empty() else "Seu personagem ainda não entrou nesta lista."
	var lista: Array = r.get("lista", [])
	if lista.is_empty():
		_lista.add_child(UiKit.label("Ninguém nesta lista ainda.", 15, UiKit.DIM))
		return
	for item in lista:
		if not item is Dictionary:
			continue
		var meu := str(item.get("nome", "")).to_lower() == nome.strip_edges().to_lower() and nome != ""
		var linha := UiKit.label("%d.  %s    %s" % [int(item.get("pos", 0)), item.get("nome", ""), _valor(int(item.get("valor", 0)))], 15, Color(1, 0.9, 0.55) if meu else UiKit.GOLD)
		_lista.add_child(linha)


func _valor(n: int) -> String:
	if _cat == "dano" or _cat == "cura":
		return Medidor.texto(n) + "/s"
	return "nível " + str(n)
