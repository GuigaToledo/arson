class_name SabioPainel
extends CanvasLayer
## Painel do Grande Sábio: azul escuro translúcido, borda ciano com cantos cortados, detalhes dourados,
## texto letra por letra com a etiqueta entre 《 》. Pequeno e discreto; some sozinho.

const CIANO := Color(0.35, 0.92, 1.0)
const OURO := UiKit.TITULO
const LETRA := 0.028  # segundos por letra

var nivel := 1
var _fila: Array = []
var _atual := {}
var _t := 0.0
var _fade := 0.0
var _box: Control
var _tag: Label
var _txt: Label
var _chaves := {}


func _ready() -> void:
	layer = 18
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_box.position = Vector2(-128, 6)
	_box.size = Vector2(255, 66)
	_box.modulate.a = 0.0
	_box.draw.connect(_desenhar)
	add_child(_box)
	_tag = Label.new()
	_tag.position = Vector2(12, 4)
	_tag.add_theme_font_size_override("font_size", UiKit.fs(10))
	_tag.add_theme_color_override("font_color", OURO)
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_tag)
	_txt = Label.new()
	_txt.position = Vector2(12, 20)
	_txt.size = Vector2(231, 42)
	_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.add_theme_font_size_override("font_size", UiKit.fs(10))
	_txt.add_theme_color_override("font_color", Color(0.82, 0.96, 1.0))
	_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_txt)


## Fala uma frase. "chave" + "espera" evitam repetir o mesmo aviso (segundos).
func falar(etiqueta: String, texto: String, chave := "", espera := 0.0) -> void:
	if chave != "":
		var agora := Time.get_ticks_msec() / 1000.0
		if agora < float(_chaves.get(chave, 0.0)):
			return
		_chaves[chave] = agora + espera
	if _fila.size() >= 3:
		_fila.pop_front()
	_fila.append({"tag": etiqueta, "txt": texto})


func _process(d: float) -> void:
	visible = not Foco.prende()      # com o menu aberto o aviso cobria as abas; ele volta ao fechar
	if not visible:
		return
	if not _atual.is_empty():
		_t += d
		var n := int(_t / LETRA)
		_txt.visible_characters = n
		var total: int = str(_atual.txt).length()
		if n >= total and _t > total * LETRA + 3.2 + total * 0.02:
			_atual = {}
	if _atual.is_empty() and not _fila.is_empty():
		_atual = _fila.pop_front()
		_t = 0.0
		_tag.text = "《%s》" % _atual.tag
		_txt.text = str(_atual.txt)
		_txt.visible_characters = 0
	var quer := 1.0 if not _atual.is_empty() else 0.0
	_fade = move_toward(_fade, quer, d * 3.0)
	_box.modulate.a = _fade * 0.92
	_box.visible = _fade > 0.01
	if _box.visible:
		_box.queue_redraw()


func _desenhar() -> void:
	var s := _box.size
	var c := 8.0  # canto cortado
	var p := PackedVector2Array([Vector2(c, 0), Vector2(s.x - c, 0), Vector2(s.x, c), Vector2(s.x, s.y - c), Vector2(s.x - c, s.y), Vector2(c, s.y), Vector2(0, s.y - c), Vector2(0, c)])
	_box.draw_colored_polygon(p, Color(0.03, 0.07, 0.17, 0.78))
	# brilho cresce com o estágio
	var est := Sabio.estagio(nivel)
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	for k in est:
		var cc := CIANO
		cc.a = (0.10 + 0.05 * pulso) / float(k + 1)
		_box.draw_polyline(p + PackedVector2Array([p[0]]), cc, 2.0 + k * 2.0)
	_box.draw_polyline(p + PackedVector2Array([p[0]]), CIANO, 1.5)
	# detalhes dourados nos cantos cortados e friso embaixo da etiqueta
	for q in [[p[0], p[7]], [p[1], p[2]], [p[4], p[3]], [p[5], p[6]]]:
		_box.draw_line(q[0], q[1], OURO, 2.0)
	_box.draw_line(Vector2(12, 18), Vector2(s.x - 12, 18), Color(OURO.r, OURO.g, OURO.b, 0.35), 1.0)
