class_name UiKit
## Estilo comum de todos os menus: noite com névoa violeta, aço frio e gemas arcanas, com o jogo aparecendo por trás.
## O quente do Arson (a brasa) fica só no que é principal; o dourado, só em dinheiro. Cor de janela sai daqui, nunca escrita à mão.

# fundos
const NOITE := Color(0.030, 0.033, 0.066, 0.92)      # janela
const NOITE2 := Color(0.055, 0.058, 0.110, 0.84)     # painel dentro da janela
const POCO := Color(0.014, 0.016, 0.036, 0.90)       # campo de texto, casa vazia, trilho de barra
const REALCE := Color(0.115, 0.100, 0.235, 0.95)     # com o mouse em cima
const APERTO := Color(0.190, 0.150, 0.420, 0.96)     # apertado ou escolhido
# fios de metal e luz
const FIO := Color(0.270, 0.300, 0.430)
const FIO_LUZ := Color(0.560, 0.620, 0.850)
const ARCANO := Color(0.560, 0.450, 1.000)           # escolhido, foco e barras
const ARCANO_LUZ := Color(0.780, 0.720, 1.000)
# textos
const TEXTO := Color(0.880, 0.900, 0.980)
const TITULO := Color(0.800, 0.760, 1.000)
const DIM := Color(0.620, 0.650, 0.780)
const MOEDA := Color(1.000, 0.840, 0.420)            # só ouro
const BRASA := Color(1.000, 0.520, 0.200)            # só a ação principal
const AVISO := Color(1.000, 0.740, 0.520)
const RUIM := Color(1.000, 0.450, 0.420)
const BOM := Color(0.520, 0.950, 0.680)
# nomes antigos, ainda usados em muitas telas
const GOLD := TEXTO
const EMBER := BRASA
const PAPEL := TEXTO

const Moldura := preload("res://scripts/ui/moldura.gd")
static var _fonte: Font = null


static func box(bg := NOITE, border := FIO, radius := 6, margin := 12, bw := 1) -> StyleBoxFlat:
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
	Foco.janela(janela, cb)
	return b


static func inner(bg := NOITE2, border := FIO, radius := 5, margin := 10) -> StyleBoxFlat:
	var sb := box(bg, border, radius, margin, 1)
	sb.shadow_size = 0
	return sb


## Tamanho de letra dos menus: no computador é 20% menor que no celular.
static func fs(size: int) -> int:
	return size if Settings.is_mobile() else maxi(8, roundi(float(size) * 0.8))


## Letra dos títulos: serifa do próprio Windows, um pouco aberta. Sem ela no computador, entra a letra comum.
static func fonte_titulo() -> Font:
	if _fonte == null:
		var s := SystemFont.new()
		s.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Constantia", "Georgia", "serif"])
		s.font_weight = 700
		s.multichannel_signed_distance_field = false
		var v := FontVariation.new()
		v.base_font = s
		v.spacing_glyph = 1
		_fonte = v
	return _fonte


static func label(text: String, size := 15, col := TEXTO, outline := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiKit.fs(size))
	l.add_theme_color_override("font_color", col)
	if outline:
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0.010, 0.010, 0.030, 0.9))
	return l


static func title(text: String, size := 20, cor := TITULO) -> Label:
	var l := label(text, size, cor, true)
	l.add_theme_font_override("font", fonte_titulo())
	l.add_theme_color_override("font_shadow_color", Color(0.36, 0.24, 0.95, 0.38))
	l.add_theme_constant_override("shadow_outline_size", 7)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	return l


static func button(text: String, cb: Callable, size := 15, accent := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	vestir_botao(b, size, accent)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## Botão liso (sem a chapa de metal): lista, filtro, opção. "forte" é a ação principal; "aceso", o escolhido.
static func vestir_botao(b: Button, size := 15, forte := false, aceso := false, margem := 8) -> void:
	b.add_theme_font_size_override("font_size", UiKit.fs(size))
	b.add_theme_color_override("font_color", Color.WHITE if aceso else TEXTO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.55))
	var base := Color(0.235, 0.080, 0.045, 0.95) if forte else (APERTO if aceso else NOITE2)
	var borda := BRASA if forte else (ARCANO if aceso else FIO)
	b.add_theme_stylebox_override("normal", inner(base, borda, 5, margem))
	b.add_theme_stylebox_override("hover", inner(Color(0.340, 0.120, 0.060, 0.97) if forte else (APERTO.lightened(0.08) if aceso else REALCE), Color(1.0, 0.70, 0.40) if forte else FIO_LUZ, 5, margem))
	b.add_theme_stylebox_override("pressed", inner(Color(0.420, 0.150, 0.070, 0.98) if forte else APERTO, Color(1.0, 0.78, 0.50) if forte else ARCANO_LUZ, 5, margem))
	b.add_theme_stylebox_override("disabled", inner(Color(POCO, 0.6), Color(FIO, 0.45), 5, margem))


static func sep() -> HSeparator:
	var s := HSeparator.new()
	var st := StyleBoxLine.new()
	st.color = Color(FIO, 0.7)
	st.thickness = 1
	s.add_theme_stylebox_override("separator", st)
	return s


## Área de jogo livre no meio da tela (entre o joystick e os botões de ataque, acima da barra de magias).
static func center_rect(vp: Vector2, want: Vector2) -> Rect2:
	var w := clampf(minf(want.x, vp.x - 2.0 * 316.0), minf(470.0, vp.x - 20.0), want.x)
	var h := minf(want.y, vp.y - 120.0)
	return Rect2(Vector2(floor((vp.x - w) * 0.5), floor(maxf(54.0, (vp.y - 64.0 - h) * 0.5))), Vector2(w, h))


# ------------------------------------------------------------ janelas de loja, missão, conversa, leilão, troca e baú
## Janela grande: noite com névoa, moldura de aço com chifres e caveiras nos cantos.
static func janela() -> StyleBox:
	var m := Moldura.new()
	m.fundo = "noite"
	m.arte = "janela"
	m.recuo = 9.0
	m.canto = 132.0
	m.sobra = 4.0
	return m.margens(30.0, 28.0)


## Quadro pequeno de metal (vitrine, detalhe, alvo da missão).
static func quadro(margem := 12.0) -> StyleBox:
	var m := Moldura.new()
	m.fundo = "noite"
	m.arte = "quadro"
	m.recuo = 4.0
	m.canto = 52.0
	return m.margens(margem, margem)


## Página escura de grimório, de beira gasta, para texto corrido (missão, baú).
static func pergaminho(margem := 24.0) -> StyleBox:
	var m := Moldura.new()
	m.arte = "folha"
	m.canto = 70.0
	return m.margens(margem, margem * 0.8)


## Cartão de escolha (vaga, raça, classe, linha de lista); aceso = o escolhido.
static func cartao(aceso := false, margem := 12.0) -> StyleBox:
	var m := Moldura.new()
	m.arte = "cartao_on" if aceso else "cartao"
	m.canto = 30.0
	m.sobra = 5.0
	return m.margens(margem, margem)


## Aba do alto do menu; a acesa sobe um pouco e ilumina a linha de baixo.
static func aba_caixa(acesa := false) -> StyleBox:
	var m := Moldura.new()
	m.arte = "aba_on" if acesa else "aba"
	m.canto = 30.0
	m.canto_y = 28.0
	return m.margens(8.0, 4.0)


static func _placa(nome: String) -> StyleBox:
	var m := Moldura.new()
	m.arte = nome
	m.canto = 46.0
	m.canto_y = 30.0
	return m.margens(16.0, 4.0)


## Botão de metal com gemas; "forte" é o de brasa, para a ação principal.
static func botao(text: String, cb: Callable, size := 14, forte := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", fs(size))
	b.add_theme_color_override("font_color", Color(1.0, 0.93, 0.84) if forte else TEXTO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.84, 0.66) if forte else ARCANO_LUZ)
	b.add_theme_color_override("font_disabled_color", Color(DIM, 0.6))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_outline_color", Color(0.010, 0.010, 0.030, 0.9))
	b.add_theme_stylebox_override("normal", _placa("botao_ouro" if forte else "botao"))
	b.add_theme_stylebox_override("hover", _placa("botao_ouro_luz" if forte else "botao_luz"))
	b.add_theme_stylebox_override("pressed", _placa("botao_ouro" if forte else "botao"))
	b.add_theme_stylebox_override("disabled", _placa("botao_off"))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func _enfeite(nome: String, alto: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Moldura.tex(nome)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(0, alto)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func divisor() -> TextureRect:
	return _enfeite("divisor", 14)


## Fio de metal com gema no meio, mais discreto que o divisor.
static func fio(alto := 12.0) -> TextureRect:
	return _enfeite("fio", alto)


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
	h.add_theme_constant_override("separation", 6)
	h.set_meta("foco_abas", true)
	for a in lista:
		var b := aba_botao(str(a[1]), trocar.bind(str(a[0])), str(a[0]) == atual)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	return h


static func aba_botao(texto: String, cb: Callable, acesa := false, size := 14) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", fs(size))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_color_override("font_outline_color", Color(0.010, 0.010, 0.030, 0.85))
	vestir_aba(b, acesa)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func vestir_aba(b: Button, acesa: bool) -> void:
	b.set_meta("aba_acesa", acesa)
	b.add_theme_color_override("font_color", Color.WHITE if acesa else DIM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	for st in ["normal", "hover", "pressed"]:
		var m: StyleBox = aba_caixa(acesa)
		if st == "hover" and not acesa:
			m.set("tom", Color(1.9, 1.7, 2.6))
		b.add_theme_stylebox_override(st, m)


## Jogo desfocado e escuro por trás de uma tela cheia de menu.
static func veu(escuro := 0.70, desfoque := 2.0) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/veu.gdshader")
	m.set_shader_parameter("escuro", escuro)
	m.set_shader_parameter("desfoque", desfoque)
	r.material = m
	r.resized.connect(func(): m.set_shader_parameter("lado", r.size))
	return r


## Campo de texto dos menus.
static func campo(dica := "", tamanho := 15, maximo := 0) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = dica
	le.max_length = maximo
	le.custom_minimum_size = Vector2(0, 34)
	vestir_campo(le, tamanho)
	return le


static func vestir_campo(le: LineEdit, tamanho := 15) -> void:
	le.add_theme_font_size_override("font_size", fs(tamanho))
	le.add_theme_color_override("font_color", TEXTO)
	le.add_theme_color_override("font_placeholder_color", Color(DIM, 0.65))
	le.add_theme_color_override("caret_color", ARCANO_LUZ)
	le.add_theme_color_override("selection_color", Color(ARCANO, 0.45))
	le.add_theme_stylebox_override("normal", inner(POCO, FIO, 5, 8))
	le.add_theme_stylebox_override("read_only", inner(Color(POCO, 0.5), Color(FIO, 0.5), 5, 8))
	le.add_theme_stylebox_override("focus", inner(Color(0, 0, 0, 0), ARCANO, 5, 8))


## Barra de progresso fina.
static func barra(valor: float, maximo := 1.0, cor := ARCANO, alto := 6.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = maxf(maximo, 0.0001)
	b.step = 0.0
	b.value = valor
	b.custom_minimum_size = Vector2(0, alto)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", inner(POCO, FIO, 3, 0))
	b.add_theme_stylebox_override("fill", inner(cor, cor.lightened(0.25), 3, 0))
	return b


## Tecla desenhada com o que ela faz ao lado: [["Enter", "Confirmar"], ["Esc", "Voltar"]].
static func teclas(lista: Array, tamanho := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in lista:
		var par := HBoxContainer.new()
		par.add_theme_constant_override("separation", 5)
		par.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for k in str(t[0]).split("|"):
			par.add_child(tecla(k, tamanho))
		if str(t[1]) != "":
			var l := label(str(t[1]), tamanho, DIM)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			par.add_child(l)
		h.add_child(par)
	return h


static func tecla(nome: String, tamanho := 12) -> PanelContainer:
	var p := PanelContainer.new()
	var m := Moldura.new()
	m.arte = "tecla"
	m.canto = 14.0
	p.add_theme_stylebox_override("panel", m.margens(7.0, 2.0))
	p.custom_minimum_size = Vector2(22, 20)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(nome, tamanho, TEXTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


# ------------------------------------------------------------ peças padrão do Godot (campo, lista, barra de rolagem, caixinha)
static var _vestido := false


## Veste o tema padrão do Godot uma vez, para o que não tem estilo próprio também sair escuro. Chamado ao abrir o jogo.
static func vestir_tema() -> void:
	if _vestido:
		return
	_vestido = true
	var t := ThemeDB.get_default_theme()
	if t == null:
		return
	var nada := StyleBoxEmpty.new()
	for tipo in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", tipo, inner(NOITE2, FIO, 5, 7))
		t.set_stylebox("hover", tipo, inner(REALCE, FIO_LUZ, 5, 7))
		t.set_stylebox("pressed", tipo, inner(APERTO, ARCANO_LUZ, 5, 7))
		t.set_stylebox("disabled", tipo, inner(Color(POCO, 0.6), Color(FIO, 0.45), 5, 7))
		t.set_stylebox("focus", tipo, inner(Color(0, 0, 0, 0), ARCANO, 5, 7))
		t.set_color("font_color", tipo, TEXTO)
		for c in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, tipo, Color.WHITE)
		t.set_color("font_disabled_color", tipo, Color(DIM, 0.55))
	for tipo in ["CheckBox", "CheckButton"]:
		for e in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			var s := StyleBoxEmpty.new()
			s.set_content_margin_all(4)
			t.set_stylebox(e, tipo, s)
		t.set_color("font_color", tipo, TEXTO)
		for c in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			t.set_color(c, tipo, Color.WHITE)
		t.set_color("font_disabled_color", tipo, Color(DIM, 0.55))
	t.set_icon("unchecked", "CheckBox", icone_caixa(false))
	t.set_icon("checked", "CheckBox", icone_caixa(true))
	t.set_icon("unchecked_disabled", "CheckBox", icone_caixa(false))
	t.set_icon("checked_disabled", "CheckBox", icone_caixa(true))
	for n in ["unchecked", "unchecked_disabled", "unchecked_mirrored"]:
		t.set_icon(n, "CheckButton", icone_chave(false))
	for n in ["checked", "checked_disabled", "checked_mirrored"]:
		t.set_icon(n, "CheckButton", icone_chave(true))
	for tipo in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", tipo, inner(POCO, FIO, 5, 7))
		t.set_stylebox("read_only", tipo, inner(Color(POCO, 0.5), Color(FIO, 0.5), 5, 7))
		t.set_stylebox("focus", tipo, inner(Color(0, 0, 0, 0), ARCANO, 5, 7))
		t.set_color("font_color", tipo, TEXTO)
		t.set_color("font_placeholder_color", tipo, Color(DIM, 0.65))
		t.set_color("caret_color", tipo, ARCANO_LUZ)
		t.set_color("selection_color", tipo, Color(ARCANO, 0.45))
	t.set_stylebox("panel", "PopupMenu", box(Color(NOITE, 0.98), FIO_LUZ, 5, 6))
	t.set_stylebox("hover", "PopupMenu", inner(APERTO, ARCANO, 4, 4))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", Color(DIM, 0.55))
	t.set_font_size("font_size", "PopupMenu", fs(15))
	t.set_stylebox("panel", "PopupPanel", box(Color(NOITE, 0.98), FIO_LUZ, 5, 6))
	t.set_stylebox("panel", "TooltipPanel", box(Color(NOITE, 0.98), FIO_LUZ, 5, 7))
	t.set_color("font_color", "TooltipLabel", TEXTO)
	t.set_font_size("font_size", "TooltipLabel", fs(14))
	t.set_stylebox("panel", "AcceptDialog", box(Color(NOITE, 1.0), FIO, 0, 10))
	t.set_stylebox("embedded_border", "Window", box(Color(NOITE, 1.0), FIO_LUZ, 6, 8))
	t.set_stylebox("embedded_unfocused_border", "Window", box(Color(NOITE, 1.0), FIO, 6, 8))
	t.set_color("title_color", "Window", TITULO)
	for tipo in ["HScrollBar", "VScrollBar"]:
		var trilho := inner(Color(POCO, 0.55), Color(FIO, 0.35), 4, 0)
		trilho.content_margin_left = 4
		trilho.content_margin_right = 4
		trilho.content_margin_top = 4
		trilho.content_margin_bottom = 4
		t.set_stylebox("scroll", tipo, trilho)
		t.set_stylebox("scroll_focus", tipo, trilho)
		t.set_stylebox("grabber", tipo, inner(Color(0.30, 0.30, 0.50, 0.95), Color(FIO_LUZ, 0.6), 4, 0))
		t.set_stylebox("grabber_highlight", tipo, inner(Color(0.46, 0.40, 0.80), FIO_LUZ, 4, 0))
		t.set_stylebox("grabber_pressed", tipo, inner(ARCANO, ARCANO_LUZ, 4, 0))
	var tri := inner(POCO, FIO, 3, 0)
	tri.content_margin_top = 3
	tri.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", tri)
	t.set_stylebox("grabber_area", "HSlider", inner(ARCANO.darkened(0.25), ARCANO, 3, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", inner(ARCANO, ARCANO_LUZ, 3, 0))
	t.set_icon("grabber", "HSlider", icone_gema(16, false))
	t.set_icon("grabber_highlight", "HSlider", icone_gema(16, true))
	t.set_icon("grabber_disabled", "HSlider", icone_gema(16, false))
	t.set_stylebox("background", "ProgressBar", inner(POCO, FIO, 3, 0))
	t.set_stylebox("fill", "ProgressBar", inner(ARCANO, ARCANO_LUZ, 3, 0))
	t.set_stylebox("focus", "ScrollContainer", nada)


## Losango facetado (pega do controle deslizante).
static func icone_gema(lado: int, acesa: bool) -> ImageTexture:
	var im := Image.create(lado * 2, lado * 2, false, Image.FORMAT_RGBA8)
	var c := float(lado) - 0.5
	for y in lado * 2:
		for x in lado * 2:
			var d := float(lado) - 1.0 - (absf(x - c) + absf(y - c))
			if d < -0.5:
				continue
			var luz := 0.55 + (0.22 if y < c else -0.18) + (0.12 if x < c else -0.10)
			var cor := ARCANO.lerp(Color.WHITE, 0.35 if acesa else 0.0) * luz * 1.35
			if d < 2.6:
				cor = FIO_LUZ.lerp(Color.WHITE, 0.25) * (1.0 if y < c else 0.55)
			cor.a = clampf(d + 0.5, 0.0, 1.0)
			im.set_pixel(x, y, cor)
	im.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)


## Caixinha de marcar: moldura de aço e, ligada, a gema acesa dentro.
static func icone_caixa(ligada: bool, lado := 18) -> ImageTexture:
	var k := 3
	var n := lado * k
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := (n - 1) * 0.5
	for y in n:
		for x in n:
			var d := minf(minf(x, n - 1 - x), minf(y, n - 1 - y)) - 1.0 * k
			var corte := (minf(x, n - 1 - x) + minf(y, n - 1 - y) - 5.0 * k) * 0.707
			d = minf(d, corte)
			if d < -0.5:
				continue
			var cor := Color(POCO, 0.95)
			if d < 1.5 * k:
				cor = (FIO_LUZ if ligada else FIO.lightened(0.2)) * (1.0 if y < x else 0.72)
			elif ligada:
				var g := 5.2 * k - (absf(x - c) + absf(y - c))
				if g > 0.0:
					cor = (ARCANO.lerp(Color.WHITE, 0.30 if y < c else 0.0)) * (1.1 if x < c else 0.85)
				else:
					cor = POCO.lerp(ARCANO, clampf(0.45 + g / (6.0 * k), 0.0, 0.45))
			cor.a = clampf(d + 0.5, 0.0, 1.0)
			im.set_pixel(x, y, cor)
	im.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)


## Chave de ligar: trilho escuro e a gema que anda para o lado aceso.
static func icone_chave(ligada: bool, w := 36, h := 18) -> ImageTexture:
	var k := 3
	var im := Image.create(w * k, h * k, false, Image.FORMAT_RGBA8)
	var r := h * k * 0.5
	var cx := (w * k - r) if ligada else r
	for y in h * k:
		for x in w * k:
			var px := clampf(float(x), r, w * k - r)
			var d := r - 1.0 * k - Vector2(x - px, y - r + 0.5).length()
			var g := r - 2.5 * k - (absf(x - cx) + absf(y - r + 0.5)) * 0.92
			var cor := Color(0, 0, 0, 0)
			if d > -0.5:
				cor = (ARCANO.darkened(0.55) if ligada else POCO)
				if d < 1.3 * k:
					cor = ARCANO if ligada else FIO
				cor.a = clampf(d + 0.5, 0.0, 1.0)
			if g > -0.5:
				var base := ARCANO_LUZ if ligada else Color(0.46, 0.49, 0.62)
				cor = base * (1.05 if y < r else 0.72)
				cor.a = 1.0
			im.set_pixel(x, y, cor)
	im.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(im)
