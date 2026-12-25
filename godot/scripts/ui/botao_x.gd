extends Button
## "✕" no canto de cima à direita da janela onde está (o pai). Não entra no leiaute do pai
## (top_level), só acompanha o canto dele. Use UiKit.fechar_x.

var fechar: Callable


func _init() -> void:
	text = "✕"
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(30, 30)
	size = Vector2(30, 30)
	top_level = true
	z_index = 200
	set_meta("foco_pula", true)      # Esc e B já fecham
	add_theme_font_size_override("font_size", UiKit.fs(16))
	add_theme_color_override("font_color", UiKit.TEXTO)
	add_theme_color_override("font_hover_color", Color.WHITE)
	add_theme_stylebox_override("normal", UiKit.inner(Color(UiKit.NOITE2, 0.95), UiKit.FIO, 5, 2))
	add_theme_stylebox_override("hover", UiKit.inner(Color(0.32, 0.06, 0.10, 1.0), UiKit.RUIM, 5, 2))
	add_theme_stylebox_override("pressed", UiKit.inner(Color(0.46, 0.08, 0.12, 1.0), Color(1.0, 0.66, 0.62), 5, 2))


func _ready() -> void:
	pressed.connect(func(): if fechar.is_valid(): fechar.call())
	_acompanhar()


func _process(_d: float) -> void:
	_acompanhar()


func _acompanhar() -> void:
	var p := get_parent() as Control
	if p == null:
		return
	visible = p.is_visible_in_tree()
	global_position = p.global_position + Vector2(p.size.x - size.x - 6.0, 6.0)
