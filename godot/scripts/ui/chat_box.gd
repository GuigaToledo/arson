extends Control
## Chat da tela principal, à esquerda das magias. O tamanho se ajusta arrastando a borda de cima
## ou a borda livre (no computador a direita; no celular a esquerda) e fica salvo. Enter escreve e
## envia; no celular, um toque no quadro abre o campo. A rodinha do mouse sobe o histórico.
## Sem class_name: quem usa faz preload.

const Registro := preload("res://scripts/game/registro.gd")
## Largura da faixa em volta da borda que serve para arrastar.
const PEGA := 12.0
const MINIMO := Vector2(120, 40)

## Toque curto dentro do quadro (o HUD abre o campo de texto no celular).
signal tocado

var texto: RichTextLabel
## true: a borda livre é a esquerda (celular); false: a direita (computador).
var borda_esquerda := false
var _visto := -1
## -1 = nenhum arrasto; senão o dedo (ou o mouse) que está arrastando.
var _dedo := -1
var _lados := Vector2i.ZERO
var _de := Vector2.ZERO
var _tam_de := Vector2.ZERO
var _toque := -1
var _toque_de := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := Panel.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.025, 0.27)
	sb.border_color = Color(0.5, 0.38, 0.22, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	fundo.add_theme_stylebox_override("panel", sb)
	add_child(fundo)
	texto = RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.scroll_following = true
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	texto.offset_left = 5
	texto.offset_right = -5
	texto.offset_top = 3
	texto.offset_bottom = -2
	texto.clip_contents = true
	texto.add_theme_font_size_override("normal_font_size", 10)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 3)
	add_child(texto)


func _ready() -> void:
	texto.get_v_scroll_bar().modulate.a = 0.0


## Quais bordas o ponto pega: x = -1/1 (esquerda/direita), y = -1 (cima). Zero = nenhuma.
func bordas(pos: Vector2) -> Vector2i:
	var r := get_global_rect()
	if not r.grow(PEGA * 0.5).has_point(pos):
		return Vector2i.ZERO
	var b := Vector2i.ZERO
	if borda_esquerda and absf(pos.x - r.position.x) <= PEGA:
		b.x = -1
	elif not borda_esquerda and absf(pos.x - r.end.x) <= PEGA:
		b.x = 1
	if absf(pos.y - r.position.y) <= PEGA:
		b.y = -1
	return b


## Com o menu (ou a bolsa) aberto o chat fica desativado: não recebe toque nem abre o campo de texto.
var bloqueado := false


func hit(pos: Vector2) -> bool:
	return visible and not bloqueado and (bordas(pos) != Vector2i.ZERO or get_global_rect().has_point(pos))


## Guarda o tamanho pedido, dentro do que cabe na tela.
func redimensionar(tam: Vector2) -> void:
	var tela := get_viewport_rect().size
	Settings.chat = Vector2(clampf(tam.x, MINIMO.x, tela.x * 0.65), clampf(tam.y, MINIMO.y, tela.y * 0.65))


func _apertou(pos: Vector2, dedo: int) -> bool:
	var b := bordas(pos)
	if b != Vector2i.ZERO:
		_dedo = dedo
		_lados = b
		_de = pos
		_tam_de = size
		return true
	if get_global_rect().has_point(pos):
		_toque = dedo
		_toque_de = pos
		return true
	return false


func _arrastou(pos: Vector2) -> void:
	var d := pos - _de
	var tam := _tam_de
	if _lados.x != 0:
		tam.x += d.x * _lados.x
	if _lados.y != 0:
		tam.y -= d.y
	redimensionar(tam)


func _soltou(pos: Vector2, dedo: int) -> bool:
	if dedo == _dedo:
		_dedo = -1
		Settings.save()
		return true
	if dedo == _toque:
		_toque = -1
		if pos.distance_to(_toque_de) < 10.0:
			tocado.emit()
		return true
	return false


func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or NpcDialog.talking or bloqueado:
		return
	var usado := false
	if ev is InputEventScreenTouch:
		usado = _apertou(ev.position, ev.index) if ev.pressed else _soltou(ev.position, ev.index)
	elif ev is InputEventScreenDrag:
		if ev.index == _dedo:
			_arrastou(ev.position)
			usado = true
	elif ev is InputEventMouseButton:
		if ev.device == InputEvent.DEVICE_ID_EMULATION:
			# o toque já foi tratado; o clique imitado não pode virar passo
			usado = ev.pressed and hit(ev.position)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			usado = _apertou(ev.position, 999) if ev.pressed else _soltou(ev.position, 999)
		elif ev.pressed and get_global_rect().has_point(ev.position) and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			texto.get_v_scroll_bar().value += -24.0 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 24.0
			usado = true
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if _dedo == 999:
			_arrastou(ev.position)
			usado = true
		var b := bordas(ev.position)
		if b != Vector2i.ZERO or _dedo == 999:
			var q := b if _dedo != 999 else _lados
			var forma := Input.CURSOR_VSIZE if q.x == 0 else (Input.CURSOR_HSIZE if q.y == 0 else (Input.CURSOR_FDIAGSIZE if q.x < 0 else Input.CURSOR_BDIAGSIZE))
			Input.set_default_cursor_shape(forma)
			_cursor = true
		elif _cursor:
			_cursor = false
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if usado:
		get_viewport().set_input_as_handled()


var _cursor := false


func _process(_d: float) -> void:
	if _visto != Registro.versao:
		_visto = Registro.versao
		texto.text = "\n".join(PackedStringArray(Registro.linhas))
