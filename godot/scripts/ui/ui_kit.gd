class_name UiKit
## Estilo comum dos menus (inventário, loja, menu do jogo): couro escuro, borda dourada,
## sombra e cantos arredondados, como as janelas do Diablo 2 com cara de desenho.

const GOLD := Color(0.95, 0.8, 0.5)
const DIM := Color(0.72, 0.66, 0.58)
const EMBER := Color(1, 0.6, 0.25)


static func box(bg := Color(0.07, 0.05, 0.04, 0.97), border := Color(0.66, 0.48, 0.26), radius := 12, margin := 12, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing = true
	return sb


## Põe o "✕" de fechar no canto de cima à direita de uma janela.
static func fechar_x(janela: Control, cb: Callable) -> Button:
	var b: Button = load("res://scripts/ui/botao_x.gd").new()
	b.fechar = cb
	janela.add_child(b)
	return b


static func inner(bg := Color(0.11, 0.08, 0.06), border := Color(0.34, 0.25, 0.15), radius := 8, margin := 10) -> StyleBoxFlat:
	var sb := box(bg, border, radius, margin, 1)
	sb.shadow_size = 0
	return sb


## Tamanho de letra dos menus: no computador é 20% menor que no celular.
static func fs(size: int) -> int:
	return size if Settings.is_mobile() else maxi(8, roundi(float(size) * 0.8))


static func label(text: String, size := 15, col := GOLD, outline := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiKit.fs(size))
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.0))
	return l


static func title(text: String, size := 20) -> Label:
	return label(text, size, Color(1, 0.72, 0.36), true)


static func button(text: String, cb: Callable, size := 15, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", UiKit.fs(size))
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.7))
	var base := Color(0.36, 0.13, 0.04) if accent else Color(0.15, 0.1, 0.06)
	var edge := Color(1, 0.6, 0.25) if accent else Color(0.55, 0.4, 0.22)
	b.add_theme_stylebox_override("normal", inner(base, edge, 8, 8))
	b.add_theme_stylebox_override("hover", inner(base.lightened(0.12), edge.lightened(0.2), 8, 8))
	b.add_theme_stylebox_override("pressed", inner(Color(0.42, 0.16, 0.05), Color(1, 0.7, 0.35), 8, 8))
	b.add_theme_stylebox_override("disabled", inner(Color(0.1, 0.08, 0.07), Color(0.25, 0.2, 0.15), 8, 8))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func sep() -> HSeparator:
	var s := HSeparator.new()
	var st := StyleBoxLine.new()
	st.color = Color(0.5, 0.36, 0.2, 0.6)
	st.thickness = 1
	s.add_theme_stylebox_override("separator", st)
	return s


## Área de jogo livre no meio da tela (entre o joystick e os botões de ataque, acima da barra de magias).
static func center_rect(vp: Vector2, want: Vector2) -> Rect2:
	var w := clampf(minf(want.x, vp.x - 2.0 * 316.0), minf(470.0, vp.x - 20.0), want.x)
	var h := minf(want.y, vp.y - 120.0)
	return Rect2(Vector2(floor((vp.x - w) * 0.5), floor(maxf(54.0, (vp.y - 64.0 - h) * 0.5))), Vector2(w, h))


# ------------------------------------------------------------ janelas de loja, missão, conversa, leilão, troca e baú
const Moldura := preload("res://scripts/ui/moldura.gd")
const PAPEL := Color(0.2, 0.09, 0.03)


## Janela grande: couro escuro, moldura de metal com chifres e caveiras nos cantos.
static func janela() -> StyleBox:
	var m := Moldura.new()
	m.fundo = "couro"
	m.arte = "janela"
	m.recuo = 9.0
	m.canto = 132.0
	m.sobra = 4.0
	return m.margens(30.0, 28.0)


## Quadro pequeno de metal (vitrine, detalhe, alvo da missão).
static func quadro(margem := 12.0) -> StyleBox:
	var m := Moldura.new()
	m.fundo = "couro"
	m.arte = "quadro"
	m.recuo = 4.0
	m.canto = 52.0
	m.tom_fundo = Color(0.72, 0.68, 0.68)
	return m.margens(margem, margem)


static func pergaminho(margem := 24.0) -> StyleBox:
	var m := Moldura.new()
	m.arte = "pergaminho"
	m.canto = 70.0
	return m.margens(margem, margem * 0.8)


static func _placa(nome: String) -> StyleBox:
	var m := Moldura.new()
	m.arte = nome
	m.canto = 46.0
	m.canto_y = 30.0
	return m.margens(16.0, 4.0)


## Botão de metal com gemas; "forte" é o vermelho, para a ação principal.
static func botao(text: String, cb: Callable, size := 14, forte := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", fs(size))
	b.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.8))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.8, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.46, 0.42))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_outline_color", Color(0.07, 0.02, 0.0))
	b.add_theme_stylebox_override("normal", _placa("botao_ouro" if forte else "botao"))
	b.add_theme_stylebox_override("hover", _placa("botao_ouro_luz" if forte else "botao_luz"))
	b.add_theme_stylebox_override("pressed", _placa("botao_ouro" if forte else "botao"))
	b.add_theme_stylebox_override("disabled", _placa("botao_off"))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func divisor() -> TextureRect:
	var t := TextureRect.new()
	t.texture = Moldura.tex("divisor")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(0, 14)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Janela grande no meio da tela, com o ✕; devolve a coluna onde entra o conteúdo (a janela é o pai dela).
static func montar_janela(onde: Node, lado: Vector2, fechar: Callable) -> VBoxContainer:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	onde.add_child(centro)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", janela())
	var vp := onde.get_viewport().get_visible_rect().size
	caixa.custom_minimum_size = Vector2(minf(lado.x, vp.x - 24.0), minf(lado.y, vp.y - 24.0))
	centro.add_child(caixa)
	fechar_x(caixa, fechar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	caixa.add_child(col)
	return col


## Título no meio, com o divisor de gema embaixo.
static func cabeca(texto: String, size := 22) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var l := title(texto, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(divisor())
	return v


## Fila de abas: [[chave, rótulo], ...]; "trocar" recebe a chave.
static func abas(lista: Array, atual: String, trocar: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for a in lista:
		var b := botao(str(a[1]), trocar.bind(str(a[0])), 14, str(a[0]) == atual)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h
