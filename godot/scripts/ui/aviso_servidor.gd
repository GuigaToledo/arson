extends CanvasLayer
## Faixa no alto da tela com um recado do servidor: aviso da administração, reinício com contagem, por que saí do servidor.
## Uma de cada vez: a nova toma o lugar da anterior.
## Sem class_name: quem usa faz preload.

const COR := Color(0.95, 0.8, 0.5)
static var _atual: CanvasLayer = null
var _titulo: Label
var _texto: Label
var _corpo := ""
var _resta := 8.0
var _conta := false


static func mostrar(no: Node, titulo: String, texto: String, segundos := 8.0) -> void:
	_abrir(no, titulo, texto, segundos, false)


## Com contagem: "%d s" entra no texto a cada segundo.
static func contagem(no: Node, titulo: String, texto: String, segundos: int) -> void:
	_abrir(no, titulo, texto, float(segundos), true)


static func _abrir(no: Node, titulo: String, texto: String, segundos: float, conta: bool) -> void:
	if DisplayServer.get_name() == "headless" and not "--teste-aviso" in OS.get_cmdline_user_args():
		print("AVISO %s: %s" % [titulo, texto])
		return
	if is_instance_valid(_atual):
		_atual.queue_free()
	var a: CanvasLayer = load("res://scripts/ui/aviso_servidor.gd").new()
	a._resta = segundos
	a._conta = conta
	a._corpo = texto
	no.get_tree().root.add_child(a)
	a._titulo.text = titulo
	a._escrever()
	_atual = a


func _init() -> void:
	layer = 85
	process_mode = Node.PROCESS_MODE_ALWAYS
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.04, 0.05, 0.94)
	st.border_color = Color(0.79, 0.55, 0.24)
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 22
	st.content_margin_right = 22
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 92
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	_titulo = _linha(v, 19, COR)
	_texto = _linha(v, 15, Color(0.95, 0.92, 0.86))
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(430, 0)
	p.modulate.a = 0.0
	ready.connect(func(): p.create_tween().tween_property(p, "modulate:a", 1.0, 0.25))


func _linha(v: Node, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return l


func _escrever() -> void:
	var falta := maxi(0, ceili(_resta))
	_texto.text = _corpo + ("\nFaltam %d s." % falta if _conta and falta < 60 else ("\nFaltam %d min %02d s." % [int(falta / 60.0), falta % 60] if _conta else ""))
	_texto.visible = _texto.text != ""


func _process(delta: float) -> void:
	var antes := ceili(_resta)
	_resta -= delta
	if _conta and ceili(_resta) != antes:
		_escrever()
	if _resta <= 0.0:
		queue_free()
