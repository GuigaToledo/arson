## Parte 3 de 3 de gm_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name GmPanel
extends "res://scripts/gm/gm_panel_p2.gd"


func _ready() -> void:
	layer = 30
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", UiKit.janela())
	_caixa.set_anchors_preset(Control.PRESET_CENTER)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_caixa)
	# letra 25% menor em todo o painel (o tema vale para tudo que não define o próprio tamanho)
	var th := Theme.new()
	th.default_font_size = 12
	_caixa.theme = th
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_caixa.add_child(v)
	v.add_child(_txt("GAME MASTER", 24, OURO, true))
	v.add_child(_txt("GM — DEUS SUPREMO DA DESTRUIÇÃO", 14, ROXO.lightened(0.3), true))
	v.add_child(_txt("LEVEL %d | MAGIC LEVEL %d     STATUS: GOD MODE" % [GameMaster.NIVEL, GameMaster.NIVEL], 13, Color(0.7, 1.0, 0.75), true))
	# menu lateral com as abas (com 11 abas a barra de cima não cabia) e a página ao lado
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 8)
	v.add_child(corpo)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size = Vector2(112, 0)
	menu.add_theme_constant_override("separation", 3)
	corpo.add_child(menu)
	var pagina := Control.new()
	pagina.custom_minimum_size = Vector2(640, 380)
	pagina.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(pagina)
	var abas := [["Servidor", preload("res://scripts/gm/gm_panel_servidor.gd").new().montar(self, gm)], ["Jogadores", _aba_jogadores()], ["Poderes", _aba_poderes()], ["Itens", _aba_itens()], ["Criaturas", _aba_criaturas()],
		["NPCs", _aba_npcs()], ["Mundo", _aba_mundo()], ["Laboratório", _aba_lab()], ["Teleporte", _aba_teleporte()],
		["Sandbox", _aba_sandbox()], ["Moderação", _aba_moderacao()], ["Sistema", _aba_sistema()]]
	var grupo := ButtonGroup.new()
	_paginas.clear()
	for i in abas.size():
		var pg: Control = abas[i][1]
		var sc: ScrollContainer
		if pg is ScrollContainer:
			sc = pg
		else:
			sc = ScrollContainer.new()
			sc.add_child(pg)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		var conteudo := sc.get_child(0) as Control
		conteudo.custom_minimum_size.x = 600
		conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.visible = i == 0
		pagina.add_child(sc)
		_paginas.append(sc)
		var b := Button.new()
		b.text = str(abas[i][0])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = i == 0
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx := i
		b.pressed.connect(func(): _mostrar(idx))
		menu.add_child(b)
		_botoes.append(b)
	v.add_child(_txt("F2 fecha este painel", 11, UiKit.DIM, true))
	_atualizar()
	Foco.janela(_caixa, gm._alternar_painel, {"abas": _aba_vizinha})


func _aba_vizinha(s: int) -> void:
	for i in _botoes.size():
		if _botoes[i].button_pressed:
			var k := posmod(i + s, _botoes.size())
			_botoes[k].button_pressed = true
			_mostrar(k)
			return


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.6:
		_t = 0.0
		_atualizar()
