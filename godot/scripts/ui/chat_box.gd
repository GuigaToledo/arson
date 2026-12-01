extends Control
## Chat da tela principal, à esquerda dos botões de magia. "Falar" abre o campo de texto;
## "Maior" aumenta o quadro e deixa rolar o que já passou.
## Sem class_name: quem usa faz preload.

const Registro := preload("res://scripts/game/registro.gd")
const ALTO := 132.0
const ALTO_MAIOR := 300.0

var texto: RichTextLabel
var maior := false
var bt_falar: Button
var bt_maior: Button
var _visto := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := Panel.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.025, 0.55)
	sb.border_color = Color(0.5, 0.38, 0.22, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	fundo.add_theme_stylebox_override("panel", sb)
	add_child(fundo)
	texto = RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.scroll_following = true
	texto.scroll_active = false
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	texto.offset_left = 6
	texto.offset_right = -6
	texto.offset_top = 38
	texto.clip_contents = true
	texto.offset_bottom = -3
	texto.add_theme_font_size_override("normal_font_size", 11)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 3)
	add_child(texto)
	bt_falar = _botao("Falar", 4.0)
	bt_maior = _botao("Maior", 56.0)
	bt_maior.pressed.connect(alternar)


func _botao(nome: String, x: float) -> Button:
	var b := Button.new()
	b.text = nome
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(x, 2)
	b.size = Vector2(48, 19)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", Color(0.95, 0.84, 0.6))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.07, 0.05, 0.9)
		sb.border_color = Color(0.55, 0.42, 0.24)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(st, sb)
	add_child(b)
	return b


func alternar() -> void:
	maior = not maior
	bt_maior.text = "Menor" if maior else "Maior"
	texto.scroll_active = maior
	texto.mouse_filter = Control.MOUSE_FILTER_STOP if maior else Control.MOUSE_FILTER_IGNORE
	offset_top = offset_bottom - (ALTO_MAIOR if maior else ALTO)


## Está em cima de um botão do chat? (para o toque não virar passo)
func hit(pos: Vector2) -> bool:
	return visible and (bt_falar.get_global_rect().has_point(pos) or bt_maior.get_global_rect().has_point(pos) or (maior and get_global_rect().has_point(pos)))


func _process(_d: float) -> void:
	if _visto != Registro.versao:
		_visto = Registro.versao
		texto.text = "\n".join(PackedStringArray(Registro.linhas))
