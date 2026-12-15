extends Button
## "✕" no canto de cima à direita da janela onde está (o pai). Não entra no leiaute do pai
## (top_level), só acompanha o canto dele. Use UiKit.fechar_x.

var fechar: Callable


func _init() -> void:
	text = "✕"
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(34, 34)
	size = Vector2(34, 34)
	top_level = true
	z_index = 200
	add_theme_font_size_override("font_size", UiKit.fs(16))
	add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))
	add_theme_stylebox_override("normal", UiKit.inner(Color(0.22, 0.1, 0.07, 0.95), Color(0.66, 0.34, 0.22), 8, 2))
	add_theme_stylebox_override("hover", UiKit.inner(Color(0.4, 0.14, 0.09, 1.0), Color(1.0, 0.5, 0.3), 8, 2))
	add_theme_stylebox_override("pressed", UiKit.inner(Color(0.55, 0.12, 0.08, 1.0), Color(1.0, 0.6, 0.4), 8, 2))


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
