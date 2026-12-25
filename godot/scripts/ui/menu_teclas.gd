extends VBoxContainer
## Ajustes, Teclas: a barra de magias com a tecla de cada casa, um jogo pronto por fileira e uma tecla para cada ação.
## Clique na casa ou na ação e aperte a tecla nova. As regras (troca, conflito, arquivo) são de game/teclas.gd.
## Sem class_name: quem usa faz preload.

const Teclas := preload("res://scripts/game/teclas.gd")
const BarraMagias := preload("res://scripts/game/barra_magias.gd")
const LADO := 46.0

var player: Player
var _casas := {}              # casa -> botão
var _acoes := {}              # ação -> botão
var _filas := {}              # fileira -> lista de jogos prontos
var _aviso: Label
var _volta: Button
var _quer = null              # casa (número) ou ação (texto) que espera a tecla
var _solta := 0               # Shift, Ctrl ou Alt apertado sozinho: vale quando soltar


## Uma casa da barra: o símbolo da magia e a tecla embaixo.
class Casa extends Button:
	var player: Player
	var casa := 0
	var ouvindo := false

	func _ready() -> void:
		custom_minimum_size = Vector2(LADO, LADO + 14.0)
		focus_mode = Control.FOCUS_NONE
		for e in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(1, 1, LADO - 2.0, LADO - 2.0)
		draw_rect(r, Color(UiKit.POCO, 0.95))
		var id := str(player.bar[casa]) if casa < player.bar.size() else ""
		if id != "":
			SpellTree.icon(self, r.grow(-4.0), id, player.classe, player.spell_unlocked(id))
		draw_rect(r, UiKit.ARCANO_LUZ if ouvindo else (UiKit.TITULO if is_hovered() else UiKit.FIO), false, 3.0 if ouvindo else 1.5)
		var f := ThemeDB.fallback_font
		var cod := Teclas.da_casa(casa)
		var t := "..." if ouvindo else (Teclas.nome(cod).replace(" + ", "+") if cod != 0 else "–")
		var tam := 12
		while tam > 8 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > LADO + 2.0:
			tam -= 1
		draw_string(f, Vector2(-2, LADO + 11.0), t, HORIZONTAL_ALIGNMENT_CENTER, LADO + 4.0, tam, UiKit.TITULO if cod != 0 else UiKit.DIM)


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(UiKit.title("Barra de magias", 18))
	_aviso = UiKit.label("", 14, UiKit.DIM)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_aviso)
	for f in [3, 2, 1, 0]:
		add_child(_fileira(f))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 8)
	h.add_child(UiKit.botao("Arrumar magias por elemento", _arrumar, 14))
	_volta = UiKit.botao("Voltar à ordem de antes", _desarrumar, 14)
	_volta.visible = not player.barra_antes.is_empty()
	h.add_child(_volta)
	h.add_child(UiKit.botao("Teclas de fábrica", func():
		_parar()
		Teclas.restaurar()
		_refazer("Todas as teclas voltaram ao que eram."), 14))
	add_child(h)
	add_child(UiKit.fio())
	add_child(UiKit.title("Ações", 18))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	for x: Array in Teclas.ACOES:
		var l := UiKit.label(str(x[1]), 14)
		l.custom_minimum_size = Vector2(215, 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(l)
		var b := UiKit.botao("", _ouvir.bind(str(x[0])), 14)
		b.custom_minimum_size = Vector2(130, 32)
		_acoes[x[0]] = b
		g.add_child(b)
	add_child(g)
	add_child(UiKit.label("Sempre iguais: Esc abre o menu, Enter abre o bate-papo, + e − mudam o zoom, F11 é tela cheia.", 13, UiKit.DIM))
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			_parar())
	tree_exiting.connect(_parar)
	_refazer()


func _fileira(f: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.custom_minimum_size = Vector2(150, 34)
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.add_theme_font_size_override("font_size", UiKit.fs(13))
	for j in Teclas.FILEIRAS.size():
		o.add_item(Teclas.FILEIRAS[j], j)
	o.add_item("Do meu jeito", Teclas.FILEIRAS.size())
	o.set_item_disabled(Teclas.FILEIRAS.size(), true)
	o.item_selected.connect(func(j):
		_parar()
		var a := Teclas.por_fileira(f, j)
		_refazer(a if a != "" else "Fileira trocada."))
	_filas[f] = o
	h.add_child(o)
	var l := Teclas.fileira(f)
	for c in l.size():
		if c == Teclas.POR_FILEIRA:
			var vao := Control.new()
			vao.custom_minimum_size.x = 6
			h.add_child(vao)
		var b := Casa.new()
		b.player = player
		b.casa = l[c]
		b.pressed.connect(_ouvir.bind(int(l[c])))
		_casas[l[c]] = b
		h.add_child(b)
	return h


func _refazer(texto := "", bom := true) -> void:
	_aviso.text = texto if texto != "" else "Clique em uma casa ou em uma ação e aperte a tecla nova. Vale usar Alt, Ctrl, Shift e os botões extras do mouse."
	_aviso.add_theme_color_override("font_color", UiKit.DIM if texto == "" else (UiKit.BOM if bom else UiKit.RUIM))
	for c in _casas:
		_casas[c].ouvindo = _quer is int and _quer == c
		_casas[c].queue_redraw()
	for a in _acoes:
		_acoes[a].text = "Aperte a tecla" if _quer is String and _quer == a else ("Sem tecla" if Teclas.da_acao(a) == 0 else Teclas.da(a))
	for f in _filas:
		var j := Teclas.jogo_da_fileira(f)
		_filas[f].select(j if j >= 0 else Teclas.FILEIRAS.size())


func _ouvir(quem) -> void:
	_solta = 0
	_quer = quem
	Teclas.esperando = true
	_refazer("Aperte a tecla nova. Esc desiste e Delete deixa sem tecla.")


func _parar() -> void:
	if _quer == null:
		return
	_quer = null
	# a tecla que acabou de ser escolhida ainda está apertada: o resto do jogo só volta a ouvir no próximo quadro
	(func(): Teclas.esperando = false).call_deferred()


func _input(ev: InputEvent) -> void:
	if _quer == null:
		return
	var k := ev as InputEventKey
	var mb := ev as InputEventMouseButton
	if k == null and (mb == null or not mb.pressed or Teclas.do_evento(mb) == 0):
		return
	get_viewport().set_input_as_handled()
	if k != null and k.echo:
		return
	var cod := Teclas.do_evento(ev)
	if k != null:
		var kc := cod & KEY_CODE_MASK
		if kc in Teclas.MODIFICADORES:
			if k.pressed:
				_solta = kc
				return
			if _solta != kc:
				return
		elif not k.pressed:
			return
		elif kc == KEY_ESCAPE:
			_parar()
			_refazer()
			return
		elif kc == KEY_DELETE or kc == KEY_BACKSPACE:
			cod = 0
	_solta = 0
	var nao := Teclas.recusa(cod, _quer is int) if cod != 0 else ""
	if nao != "":
		_refazer(nao, false)
		return
	var aviso: String = Teclas.por_casa(_quer, cod) if _quer is int else Teclas.por_acao(_quer, cod)
	_parar()
	_refazer(aviso if aviso != "" else ("Pronto: agora é %s." % Teclas.nome(cod) if cod != 0 else "Ficou sem tecla."))


func _arrumar() -> void:
	_parar()
	player.arrumar_barra()
	_volta.visible = not player.barra_antes.is_empty()
	_refazer("Cada fileira ficou com um braço da espiral. No Grimório você arrasta para mudar.")


func _desarrumar() -> void:
	_parar()
	player.desarrumar_barra()
	_refazer("A barra voltou à ordem de antes.")
