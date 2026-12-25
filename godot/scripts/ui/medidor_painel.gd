extends Control
## Texto solto acima do chat. Um clique em DPS abre os números e o painel fica
## aberto até outro clique. Os botões ficam embaixo. Sem fundo. Sem class_name.
## À direita do DPS de 5 s e do de 1 min fica o máximo já atingido. A largura
## cabe "10.000.000" dos dois lados, com um vão no meio.

const FECHADO := 30.0
const ABERTO := 204.0
const BOTAO := 30.0
## Uma linha da fonte entre a última letra e a caixa dos botões.
const LINHA := 24.0
## A descida da fonte fica vazia nestas palavras. Sem descontar ela, o vão
## ficaria maior que uma linha.
const DESCIDA := 7.0
## Vão mínimo entre o número da esquerda e o "max" da direita, mesmo com 10 milhões.
const VAO := 32.0
const DEZ_MILHOES := "10.000.000"

var _aberto := false
var _corpo: Control
var _zerar: Button
var _dps: Label
var _dps_max: Label
var _aliados: Label
var _minuto: Label
var _minuto_max: Label
var _hps: Label
var _hit: Label
var _cura: Label
var _fonte := 8
var _largura := 0.0

signal alternar(aberto: bool)


func altura() -> float:
	return ABERTO if _aberto else FECHADO


## Largura para os dois números de 10 milhões não se encostarem.
func largura_minima() -> float:
	return _largura


## Não avisa o HUD: serve para abrir já no estado salvo, antes do primeiro clique.
func abrir(b: bool) -> void:
	_aberto = b
	if _corpo:
		_corpo.visible = b
	if _zerar:
		_zerar.visible = b


func _ready() -> void:
	# o vazio e o texto não bloqueiam o jogo; só os botões recebem o clique
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escolher_fonte()

	_corpo = VBoxContainer.new()
	_corpo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_corpo.offset_left = 2
	_corpo.offset_top = 0
	_corpo.offset_right = -2
	_corpo.offset_bottom = -(BOTAO + LINHA - DESCIDA)
	_corpo.alignment = BoxContainer.ALIGNMENT_END
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo.add_theme_constant_override("separation", 0)
	add_child(_corpo)
	var par_dps := _par(Color(1, 0.55, 0.35))
	_dps = par_dps[0]
	_dps_max = par_dps[1]
	_aliados = _linha(Color(0.82, 0.68, 1))
	var par_min := _par(Color(1, 0.72, 0.4))
	_minuto = par_min[0]
	_minuto_max = par_min[1]
	_hps = _linha(Color(0.45, 1, 0.55))
	_hit = _linha(Color(1, 0.85, 0.45))
	_cura = _linha(Color(0.7, 1, 0.75))

	var botoes := HBoxContainer.new()
	botoes.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	botoes.offset_top = -BOTAO
	botoes.offset_bottom = 0
	botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	botoes.add_theme_constant_override("separation", 6)
	add_child(botoes)
	var aba := Button.new()
	aba.text = "DPS"
	aba.focus_mode = Control.FOCUS_NONE
	aba.alignment = HORIZONTAL_ALIGNMENT_CENTER
	aba.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	aba.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	aba.tooltip_text = "Dano e cura por segundo dos últimos 5 s (o DPS já soma os aliados; a linha Aliados mostra a parte deles), média de 1 minuto, e o máximo já atingido em cada um. Fica aberto acima do chat."
	_estilar(aba)
	aba.pressed.connect(_clicar)
	botoes.add_child(aba)
	var empurra := Control.new()
	empurra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	empurra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(empurra)
	_zerar = Button.new()
	_zerar.text = "Zerar"
	_zerar.focus_mode = Control.FOCUS_NONE
	_zerar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zerar.size_flags_horizontal = Control.SIZE_SHRINK_END
	_zerar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zerar.tooltip_text = "Limpa o maior golpe, a maior cura e o DPS máximo"
	_estilar(_zerar)
	_zerar.pressed.connect(func(): Medidor.zerar())
	botoes.add_child(_zerar)
	abrir(_aberto)


## Desce a letra só se 10 milhões dos dois lados não couber na tela.
func _escolher_fonte() -> void:
	var tela := get_viewport_rect().size.x
	# sem tela ainda (ou tela minúscula): fica na letra normal e a janela cresce
	var limite := tela - 16.0 if tela > 64.0 else 10000.0
	_fonte = 8
	while _fonte > 6 and _precisa(_fonte) > limite:
		_fonte -= 1
	_largura = _precisa(_fonte)


func _precisa(fonte: int) -> float:
	var esq := maxf(_px("DPS  " + DEZ_MILHOES, fonte), _px("1 min  " + DEZ_MILHOES, fonte))
	var dir := _px("max  " + DEZ_MILHOES, fonte)
	return esq + VAO + dir + 4.0


func _px(texto: String, fonte: int) -> float:
	# a borda preta desenha fora da letra
	return ThemeDB.fallback_font.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x + 6.0


func _clicar() -> void:
	abrir(not _aberto)
	alternar.emit(_aberto)


func _process(_d: float) -> void:
	# conta mesmo fechado, para o máximo não perder o que aconteceu com o painel recolhido
	var agora := Medidor.dps()
	var minuto := Medidor.dps_minuto()
	Medidor.hps()
	if not _aberto or _dps == null:
		return
	_dps.text = "DPS  %s" % Medidor.texto(agora)
	_dps_max.text = "max  %s" % Medidor.texto(Medidor.max_dps)
	_aliados.text = "Aliados  %s" % Medidor.texto(Medidor.dps_aliados())
	_minuto.text = "1 min  %s" % Medidor.texto(minuto)
	_minuto_max.text = "max  %s" % Medidor.texto(Medidor.max_minuto)
	_hps.text = "Cura/s  %s" % Medidor.texto(Medidor.hps())
	_hit.text = "Maior hit  %s" % Medidor.texto(Medidor.maior_hit)
	_cura.text = "Maior cura  %s" % Medidor.texto(Medidor.maior_cura)


func _par(cor: Color) -> Array:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", int(VAO))
	_corpo.add_child(box)
	var esq := _rotulo(cor)
	esq.custom_minimum_size.x = maxf(_px("DPS  " + DEZ_MILHOES, _fonte), _px("1 min  " + DEZ_MILHOES, _fonte))
	box.add_child(esq)
	var dir := _rotulo(cor)
	dir.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.custom_minimum_size.x = _px("max  " + DEZ_MILHOES, _fonte)
	box.add_child(dir)
	return [esq, dir]


func _linha(cor: Color) -> Label:
	var l := _rotulo(cor)
	_corpo.add_child(l)
	return l


func _rotulo(cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", _fonte)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 2)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _estilar(b: Button) -> void:
	b.add_theme_font_size_override("font_size", _fonte)
	b.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	b.add_theme_color_override("font_hover_color", Color(1, 0.95, 0.8))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.86, 0.55))
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 2)
	b.add_theme_stylebox_override("normal", _caixa(Color(0.1, 0.07, 0.04, 0.88), Color(0.72, 0.56, 0.3)))
	b.add_theme_stylebox_override("hover", _caixa(Color(0.2, 0.13, 0.06, 0.94), Color(0.9, 0.72, 0.4)))
	b.add_theme_stylebox_override("pressed", _caixa(Color(0.32, 0.16, 0.06, 0.96), Color(1, 0.78, 0.4)))
	b.add_theme_stylebox_override("focus", _caixa(Color(0.1, 0.07, 0.04, 0.88), Color(0.72, 0.56, 0.3)))
	# a caixa acompanha a palavra: uma margem curta, sem esticar na linha
	var medida := ThemeDB.fallback_font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fonte)
	b.custom_minimum_size = Vector2(medida.x + 16.0, medida.y)


func _caixa(fundo: Color, borda: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s
