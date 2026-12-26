## Parte 2 de 2 de game_menu.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name GameMenu
extends "res://scripts/ui/game_menu_p1.gd"

## Menu do jogo em tela cheia (Esc, Start ou botão "Menu"): faixa com lugar, relógio e personagem no alto, abas logo
## abaixo, conteúdo grande e as teclas no rodapé. O foco (setas, Enter, Q/E e controle) é do foco.gd.

const ABAS := [["mapa", "Mapa"], ["missoes", "Missões"], ["personagem", "Personagem"], ["inventario", "Inventário"], ["transmog", "Transmog"], ["magias", "Magias"],
	["sabio", "Grande Sábio"], ["grupo", "Grupo"], ["rank", "Top Rank"], ["ajustes", "Ajustes"], ["sistema", "Sistema"]]
## Números das páginas do menu antigo: _show(número) continua valendo para os atalhos e os testes.
const ANTIGAS := ["personagem", "magias", "inventario", "sabio", "ajustes", "sistema", "sistema"]
## Tecla que, com o menu aberto, pula para a aba dela (e fecha o menu se já estiver nela).
const ATALHOS := {KEY_M: "mapa", KEY_P: "personagem", KEY_I: "inventario", KEY_B: "inventario", KEY_J: "grupo"}

var aba := "mapa"
var _raiz: Control
var _corpo: MarginContainer
var _paginas := {}
var _botoes := {}
var _dicas: HBoxContainer
var _lugar: Label
var _hora: Label
var _quem: Label
var _ouro: Label
var _vida: ProgressBar
var _mana: ProgressBar
var _mapa: Control
var _missoes: Control
var _transmog: Control
var _rank_onde: Control
var _grupo_onde: HBoxContainer
var _ajustes := {}
var _sistema := {}
var _t := 0.0


# ------------------------------------------------------------ sair e trocar
## A tela inicial; "personagens" abre direto na escolha de personagem.
func _go_title(pagina := "") -> void:
	Settings.save()
	if player != null and not player.is_queued_for_deletion():
		player.save()
	TitleScreen.abrir_em = pagina
	get_tree().reload_current_scene()


func _sair_da_conta() -> void:
	# quem sai da conta de verdade é a tela inicial, sem o personagem no mundo (senão ele se salvaria fora da conta)
	_go_title("sair_conta")


func _alert(t: String) -> void:
	push_warning(t)


## Só para o painel de GM: não há mais botão disto no menu (o progresso agora viaja pela conta).
func import_code(code: String) -> void:
	code = code.strip_edges()
	if not code.begins_with("ARSON2:"):
		_alert("Código inválido: ele começa com ARSON2:")
		return
	var text := Marshalls.base64_to_utf8(code.substr(7))
	var c := ConfigFile.new()
	if c.parse(text) != OK or not c.has_section("jogador"):
		_alert("Código inválido ou incompleto.")
		return
	if str(c.get_value("jogador", "nome", "")) == "":
		c.set_value("jogador", "nome", Chars.nome)
	c.save(Chars.path())
	if str(c.get_value("jogador", "classe", player.classe)) != player.classe or str(c.get_value("jogador", "vocacao", "")) != player.vocacao:
		# outra classe: volta à tela inicial para carregar o personagem certo (sem gravar o de agora por cima)
		get_tree().reload_current_scene()
		return
	player.reload()
	_refresh_char()
	CombatText.add(player.global_position + Vector2(0, -130), "Progresso importado!", Color(0.5, 1, 0.5), true)


# ------------------------------------------------------------ montagem
func _build() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_raiz.add_child(UiKit.veu(0.74, 2.4))
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for m in [["left", 26], ["right", 26], ["top", 12], ["bottom", 10]]:
		margem.add_theme_constant_override("margin_" + str(m[0]), int(m[1]))
	_raiz.add_child(margem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margem.add_child(col)
	col.add_child(_faixa())
	col.add_child(_fila())
	_corpo = MarginContainer.new()
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("margin_top", 4)
	col.add_child(_corpo)
	_dicas = Dicas.new()
	_dicas.custom_minimum_size = Vector2(0, 24)
	col.add_child(_dicas)
	Foco.janela(_raiz, _voltar, {"prende": true, "abas": _vizinha, "start": toggle, "teclas": _atalho})


## Faixa do alto: onde a pessoa está, vida e mana (o jogo não para), quem ela é, relógio e ouro.
func _faixa() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	_lugar = UiKit.title("", 27)
	_lugar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lugar.clip_text = true
	h.add_child(_lugar)
	var barras := VBoxContainer.new()
	barras.custom_minimum_size = Vector2(190, 0)
	barras.alignment = BoxContainer.ALIGNMENT_CENTER
	barras.add_theme_constant_override("separation", 4)
	_vida = UiKit.barra(1.0, 1.0, Color(0.80, 0.17, 0.20), 9.0)
	_mana = UiKit.barra(1.0, 1.0, Color(0.20, 0.38, 0.92), 9.0)
	barras.add_child(_vida)
	barras.add_child(_mana)
	h.add_child(barras)
	var dir := VBoxContainer.new()
	dir.add_theme_constant_override("separation", 0)
	dir.alignment = BoxContainer.ALIGNMENT_CENTER
	_quem = UiKit.label("", 16, Color.WHITE, true)
	_quem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dir.add_child(_quem)
	var baixo := HBoxContainer.new()
	baixo.alignment = BoxContainer.ALIGNMENT_END
	baixo.add_theme_constant_override("separation", 16)
	_hora = UiKit.label("", 14, UiKit.TITULO, true)
	_ouro = UiKit.label("", 14, UiKit.MOEDA, true)
	baixo.add_child(_hora)
	baixo.add_child(_ouro)
	dir.add_child(baixo)
	h.add_child(dir)
	return h


func _fila() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var q: HBoxContainer = Dicas.new()
	h.add_child(q)
	q.mostrar([["Q", "", "LB"]])
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 3)
	abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(abas)
	for a in ABAS:
		var b := UiKit.aba_botao(str(a[1]), abrir.bind(str(a[0])), false, 15)
		b.custom_minimum_size.y = 36
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abas.add_child(b)
		_botoes[str(a[0])] = b
	var e: HBoxContainer = Dicas.new()
	h.add_child(e)
	e.mostrar([["E", "", "RB"]])
	return h


## Cada página nasce na primeira vez que a aba é aberta.
func _pagina(chave: String) -> Control:
	if _paginas.has(chave):
		return _paginas[chave]
	var p: Control
	match chave:
		"mapa":
			_mapa = preload("res://scripts/ui/menu_mapa.gd").new()
			_mapa.hud = hud
			_mapa.player = player
			_mapa.foi = toggle
			p = _mapa
		"missoes":
			_missoes = preload("res://scripts/ui/menu_missoes.gd").new()
			_missoes.hud = hud
			_missoes.player = player
			_missoes.foi = toggle
			p = _rolo(_missoes)
		"personagem":
			p = _page_char()
		"inventario":
			p = MarginContainer.new()
			p.add_theme_constant_override("margin_left", 90)
			p.add_theme_constant_override("margin_right", 90)
		"transmog":
			_transmog = preload("res://scripts/ui/transmog_pagina.gd").new()
			_transmog.player = player
			p = _transmog
		"magias":
			p = _page_spells()
		"sabio":
			p = _page_auto()
		"grupo":
			p = _page_grupo()
		"rank":
			_rank_onde = MarginContainer.new()
			p = _rank_onde
		"ajustes":
			p = _secoes(_ajustes, [["graficos", "Gráficos", _page_graphics], ["teclas", "Teclas e controle", _page_teclas], ["conta", "Conta", _page_conta]])
		"sistema":
			p = _secoes(_sistema, [["jogo", "Voltar ao jogo", toggle], ["trocar", "Trocar de personagem", _page_trocar], ["titulo", "Tela inicial", _page_titulo],
				["sair", "Sair do jogo", _page_sair], ["diag", "Diagnóstico", _page_diag]])
	p.visible = false
	_corpo.add_child(p)
	_paginas[chave] = p
	return p


# ------------------------------------------------------------ abrir, trocar de aba, voltar
func abrir(chave: String) -> void:
	if not visible:
		toggle()
	var nova := _pagina(chave)
	if aba != chave:
		_largar(aba)
	aba = chave
	_cur = ANTIGAS.find(chave)
	for k in _paginas:
		_paginas[k].visible = _paginas[k] == nova
	for k in _botoes:
		UiKit.vestir_aba(_botoes[k], k == chave)
	Foco.esquecer(_raiz)
	match chave:
		"mapa": _mapa.atualizar()
		"missoes": _missoes.atualizar(true)
		"personagem": _refresh_char()
		"transmog": _transmog.atualizar()
		"inventario":
			if hud != null and hud.panel != null:
				hud.panel.embutir(nova)
		"sabio": _fill_trainer()
		"grupo":
			if hud != null and hud.grupo_painel != null:
				hud.grupo_painel.embutir(_grupo_onde)
		"rank": _abrir_rank()
		"ajustes": _secao(_ajustes, str(_ajustes.get("atual", "graficos")))
		"sistema": _secao(_sistema, "")
	var l := [["Setas", "Escolher", "Direcional"], ["Enter", "Confirmar", "A"], ["Q|E", "Trocar de aba", "LB|RB"]]
	if chave in ["personagem", "rank", "mapa", "ajustes"]:
		l.append(["PgUp|PgDn", "Rolar", "Analógico direito"])
	l.append(["Esc", "Voltar ao jogo", "B"])
	_dicas.mostrar(l)
	_atualizar_faixa()


## Sai de uma aba que pegou emprestada uma janela rápida.
func _largar(chave: String) -> void:
	if hud == null:
		return
	if chave == "inventario" and hud.panel != null:
		hud.panel.soltar()
	elif chave == "grupo" and hud.grupo_painel != null:
		hud.grupo_painel.soltar()


func _show(i: int) -> void:
	abrir(ANTIGAS[clampi(i, 0, ANTIGAS.size() - 1)])
	_cur = i
	if i == 6:
		_secao(_sistema, "diag")


func _vizinha(s: int) -> void:
	var i := 0
	for k in ABAS.size():
		if str(ABAS[k][0]) == aba:
			i = k
	abrir(str(ABAS[posmod(i + s, ABAS.size())][0]))


func _atalho(kc: int) -> bool:
	if not ATALHOS.has(kc):
		return false
	if aba == str(ATALHOS[kc]):
		toggle()
	else:
		abrir(str(ATALHOS[kc]))
	return true


## Esc / B: sai primeiro da pergunta aberta (Sistema), depois fecha o menu.
func _voltar() -> void:
	if aba == "sistema" and str(_sistema.get("atual", "")) != "":
		var era := str(_sistema.atual)
		_secao(_sistema, "")
		Foco.focar(_sistema.botoes[era])
		return
	toggle()


func toggle() -> void:
	visible = not visible
	Perf.force_full = visible
	if perf:
		perf.apply()
	if hud != null:
		hud.visible = not visible       # o menu ocupa a tela toda: barras e bate-papo não aparecem borrados por trás
	if visible:
		if hud != null and hud.panel != null and hud.panel.panel.visible:
			hud.panel.toggle()
		abrir(aba)
		if _zoom_slider != null:
			_zoom_slider.set_value_no_signal(Settings.zoom)
	else:
		_largar(aba)


# ------------------------------------------------------------ páginas com lista à esquerda (Ajustes e Sistema)
func _secoes(d: Dictionary, lista: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var esq := _vbox(7)
	esq.size_flags_horizontal = Control.SIZE_FILL
	esq.custom_minimum_size = Vector2(250, 0)
	h.add_child(esq)
	var onde := MarginContainer.new()
	onde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onde.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(onde)
	d.onde = onde
	d.fazer = {}
	if is_same(d, _sistema):
		d.fazer[""] = _page_resumo
	d.botoes = {}
	d.paginas = {}
	for s in lista:
		var chave := str(s[0])
		var b := Button.new()
		b.text = str(s[1])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiKit.vestir_botao(b, 16, false, false, 14)
		esq.add_child(b)
		d.fazer[chave] = s[2]
		d.botoes[chave] = b
		if chave == "jogo":
			b.pressed.connect(s[2])
		else:
			b.pressed.connect(func(): _secao(d, chave))
	return h


func _secao(d: Dictionary, chave: String) -> void:
	d.atual = chave
	for k in d.botoes:
		UiKit.vestir_botao(d.botoes[k], 16, false, k == chave, 14)
		d.botoes[k].remove_meta("foco_primeiro")
	if d.botoes.has(chave):
		d.botoes[chave].set_meta("foco_primeiro", true)
	for k in d.paginas:
		d.paginas[k].visible = k == chave
	if chave == "" and not d.fazer.has(""):
		return
	if not d.paginas.has(chave):
		var dentro: Control = (d.fazer[chave] as Callable).call()
		var p := _folha(dentro if chave == "diag" else _rolo(dentro))
		d.onde.add_child(p)
		d.paginas[chave] = p
	if chave == "graficos":
		_refresh_quality()
	elif chave == "diag":
		_refresh_diag()
	elif chave in ["trocar", "titulo", "sair"]:
		for b in d.paginas[chave].find_children("*", "Button", true, false):
			if b.has_meta("sim"):
				Foco.focar.call_deferred(b)


# ------------------------------------------------------------ Sistema
## O que aparece antes de escolher: quem está jogando e onde o progresso está guardado.
func _page_resumo() -> Control:
	var v := _vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(0, 330)
	var onde := "Este personagem fica só neste computador."
	if Conta.logado():
		onde = {"guardando": "Guardando no servidor...", "sem_internet": "Sem internet: o progresso fica neste computador até a rede voltar."}.get(Conta.estado(), "Guardado na conta de %s." % Conta.usuario())
	for x in [[UiKit.title(_nome(), 28), 0], [UiKit.divisor(), 0], [_lbl("%s, nível %d" % [MageClass.display_name(player.vocacao), player.level], 17), 0], [_lbl(onde, 15, DIM), 0], [_lbl("O jogo é online e não para com o menu aberto.", 14, DIM), 0]]:
		if x[0] is Label:
			x[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(x[0])
	return v


func _pergunta(titulo: String, texto: String, sim: String, cb: Callable) -> Control:
	var v := _vbox(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size = Vector2(0, 330)
	var t := UiKit.title(titulo, 24)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.add_child(UiKit.divisor())
	var l := _lbl(texto, 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	var b := UiKit.botao(sim, cb, 15, true)
	b.set_meta("sim", true)
	b.pressed.connect(func(): b.disabled = true)
	var n := UiKit.botao("Ficar", _voltar, 15)
	for x in [n, b]:
		x.custom_minimum_size = Vector2(210, 40)
		h.add_child(x)
	v.add_child(h)
	return v


func _page_trocar() -> Control:
	return _pergunta("Trocar de personagem", "%s é salvo agora e a escolha de personagem abre em seguida." % _nome(), "Trocar", _go_title.bind("personagens"))


func _page_titulo() -> Control:
	return _pergunta("Voltar à tela inicial", "%s é salvo agora. Quem estiver jogando com você continua." % _nome(), "Ir para a tela inicial", _go_title)


func _page_sair() -> Control:
	return _pergunta("Sair do jogo", "%s é salvo antes de o jogo fechar." % _nome(), "Sair do jogo", Conta.fechar_jogo)


func _nome() -> String:
	return player.display_name if player.display_name != "" else Chars.nome


# ------------------------------------------------------------ Grupo e Top Rank
func _page_grupo() -> Control:
	_grupo_onde = HBoxContainer.new()
	_grupo_onde.add_theme_constant_override("separation", 12)
	var lado := PanelContainer.new()
	lado.custom_minimum_size = Vector2(330, 0)
	lado.add_theme_stylebox_override("panel", UiKit.cartao(false, 18.0))
	_grupo_onde.add_child(lado)
	var v := _vbox(10)
	lado.add_child(v)
	v.add_child(UiKit.title("Com outros jogadores", 19))
	for b in [["Amigos VIP", "Quem está no jogo agora, carta e mercadoria para cada um.", func(): if hud.cidade_painel: hud.cidade_painel.abrir("amigos", ["amigos", "correio"])],
		["A cidade", "Encomendas do dia, obra coletiva, feira, correio, guilda e arena.", func(): if hud.cidade_painel: hud.cidade_painel.abrir()],
		["Leilão", "Compre e venda com todos do servidor.", func(): if hud.leilao_painel: hud.leilao_painel.toggle()],
			["Trocar com quem está perto", "Os dois precisam aceitar.", func(): if hud.troca_painel: hud.troca_painel.pedir()],
			["Bate-papo", "Escreva para todos.", func(): if on_chat.is_valid(): on_chat.call()]]:
		var abre: Callable = b[2]
		v.add_child(_btn(str(b[0]), func():
			toggle()
			abre.call(), 15))
		v.add_child(_lbl(str(b[1]), 13, DIM))
	return _grupo_onde


func _abrir_rank() -> void:
	for c in _rank_onde.get_children():
		_rank_onde.remove_child(c)
		c.queue_free()
	var r: VBoxContainer = preload("res://scripts/ui/menu_rank.gd").new()
	r.nome = _nome()
	r.vocacao = player.vocacao
	_rank_onde.add_child(r)


# ------------------------------------------------------------ vida do menu
func bind(p: Player, pf: Perf) -> void:
	player = p
	perf = pf
	layer = 4
	_build()
	visible = false


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and get_viewport().gui_get_focus_owner() == null:
		toggle()
		get_viewport().set_input_as_handled()


func _atualizar_faixa() -> void:
	var ilha := get_parent()
	_lugar.text = str(ilha.nome_regiao(player.global_position)) if ilha != null and ilha.has_method("nome_regiao") else "Arson"
	_hora.text = DayNight.clock_text()
	_quem.text = "%s  ·  %s  ·  nível %d" % [_nome(), MageClass.display_name(player.vocacao), player.level]
	_ouro.text = "Ouro " + player.Posses.texto_ouro(player)
	_vida.value = clampf(float(player.hp) / maxf(1.0, float(player.max_hp)), 0.0, 1.0)
	_mana.value = clampf(float(player.mp) / maxf(1.0, float(player.max_mp)), 0.0, 1.0)


func _process(d: float) -> void:
	if not visible or player == null:
		return
	_t += d
	if _t < 0.25:
		return
	_t = 0.0
	_atualizar_faixa()
	if aba == "ajustes" and str(_ajustes.get("atual", "")) == "graficos":
		_refresh_quality()
