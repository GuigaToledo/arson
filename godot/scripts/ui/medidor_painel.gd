extends Control
## Aba acima do chat. Um clique abre o dano, a cura por segundo e os recordes
## e o painel fica aberto até outro clique. O HUD posiciona. Sem class_name.

const FECHADO := 26.0
const ABERTO := 130.0

var _aberto := false
var _corpo: Control
var _zerar: Button
var _dps: Label
var _minuto: Label
var _hps: Label
var _hit: Label
var _cura: Label

signal alternar(aberto: bool)


func altura() -> float:
	return ABERTO if _aberto else FECHADO


## Não avisa o HUD: serve para abrir já no estado salvo, antes do primeiro clique.
func abrir(b: bool) -> void:
	_aberto = b
	if _corpo:
		_corpo.visible = b
	if _zerar:
		_zerar.visible = b


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := Panel.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.025, 0.78)
	sb.border_color = Color(0.5, 0.38, 0.22, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	fundo.add_theme_stylebox_override("panel", sb)
	add_child(fundo)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 4
	caixa.offset_top = 3
	caixa.offset_right = -4
	caixa.offset_bottom = -3
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("separation", 1)
	add_child(caixa)

	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_theme_constant_override("separation", 4)
	caixa.add_child(topo)
	var aba := Button.new()
	aba.text = "DPS"
	aba.focus_mode = Control.FOCUS_NONE
	aba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aba.custom_minimum_size = Vector2(0, 20)
	aba.tooltip_text = "Dano e cura por segundo dos últimos 5 s, média de dano do último minuto, maior golpe e maior cura. Fica aberto acima do chat."
	_estilar(aba)
	aba.pressed.connect(_clicar)
	topo.add_child(aba)
	_zerar = Button.new()
	_zerar.text = "Zerar"
	_zerar.focus_mode = Control.FOCUS_NONE
	_zerar.custom_minimum_size = Vector2(52, 20)
	_zerar.tooltip_text = "Limpa o maior golpe e a maior cura"
	_estilar(_zerar)
	_zerar.pressed.connect(func(): Medidor.zerar())
	topo.add_child(_zerar)

	_corpo = VBoxContainer.new()
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo.add_theme_constant_override("separation", 0)
	caixa.add_child(_corpo)
	_dps = _linha(Color(1, 0.55, 0.35))
	_minuto = _linha(Color(1, 0.72, 0.4))
	_hps = _linha(Color(0.45, 1, 0.55))
	_hit = _linha(Color(1, 0.85, 0.45))
	_cura = _linha(Color(0.7, 1, 0.75))
	abrir(_aberto)


func _clicar() -> void:
	abrir(not _aberto)
	alternar.emit(_aberto)


func _process(_d: float) -> void:
	if not _aberto or _dps == null:
		return
	_dps.text = "DPS  %s" % Medidor.texto(Medidor.dps())
	_minuto.text = "1 min  %s" % Medidor.texto(Medidor.dps_minuto())
	_hps.text = "Cura/s  %s" % Medidor.texto(Medidor.hps())
	_hit.text = "Maior hit  %s" % Medidor.texto(Medidor.maior_hit)
	_cura.text = "Maior cura  %s" % Medidor.texto(Medidor.maior_cura)


func _linha(cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corpo.add_child(l)
	return l


func _estilar(b: Button) -> void:
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.92, 0.82, 0.6))
	b.add_theme_color_override("font_hover_color", Color(1, 0.92, 0.7))
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.16, 0.1, 0.05, 0.95) if st == "hover" else (Color(0.3, 0.14, 0.05, 0.95) if st == "pressed" else Color(0.08, 0.06, 0.05, 0.9))
		s.border_color = Color(0.5, 0.38, 0.22)
		s.set_border_width_all(1)
		s.set_corner_radius_all(4)
		s.set_content_margin_all(2)
		b.add_theme_stylebox_override(st, s)
