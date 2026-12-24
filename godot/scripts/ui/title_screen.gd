## Parte 2 de 2 de title_screen.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name TitleScreen
extends "res://scripts/ui/title_screen_p1.gd"

const Mostra := preload("res://scripts/ui/mostra.gd")


## Menu principal: botões embaixo do nome, à esquerda; à direita, a vitrine do que existe no jogo.
func _show_menu() -> void:
	_confirm_del = -1
	if _page:
		_page.queue_free()
	var tela := get_viewport().get_visible_rect().size
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	_page = raiz
	if _abertura:
		_abertura.pagina(false)
	var larg := minf(tela.x * 0.36, 430.0)
	var topo := 40.0 + larg * 0.47
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	col.position = Vector2(34.0 + larg * 0.5 - 150.0, topo)
	col.custom_minimum_size = Vector2(300, 0)
	raiz.add_child(col)
	var jogar := UiKit.botao("JOGAR", _show_slots, 25, true)
	jogar.custom_minimum_size = Vector2(300, 62)
	col.add_child(jogar)
	var itens := [["Atualizações", _show_updates], ["Wiki do jogo", _wiki]]
	if _abertura:
		itens.append(["Rever a abertura", _rever])
	if AppUpdate.no_pc():
		itens.append(["Sair", func(): get_tree().quit()])
	for l in itens:
		var b := UiKit.botao(l[0], l[1], 16)
		b.custom_minimum_size = Vector2(300, 42)
		col.add_child(b)
	var log := _log()
	if not log.is_empty():
		var v := _lbl("Versão %s · %s" % [log[0].get("versao", ""), log[0].get("titulo", "")], 13, Color(0.95, 0.8, 0.58), false)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.add_theme_constant_override("outline_size", 7)
		v.position = Vector2(20, tela.y - 30)
		raiz.add_child(v)
	var mo := Mostra.new()
	raiz.add_child(mo)
	mo.montar(Rect2(tela, Vector2.ZERO).grow_individual(tela.x * 0.27 + 22.0, 292.0, -22.0, -22.0))
	raiz.modulate.a = 0.0
	raiz.create_tween().tween_property(raiz, "modulate:a", 1.0, 0.5)


func _rever() -> void:
	if _page:
		_page.queue_free()
		_page = null
	_abertura.rever()


func setup() -> void:
	layer = 10
	Chars.migrate()
	if DisplayServer.get_name() == "headless":      # sem tela não há o que pintar
		_show_menu()
		return
	_abertura = Abertura.new()
	add_child(_abertura)
	_abertura.montar(Settings.abertura_vista)
	_abertura.pronto.connect(func():
		if not Settings.abertura_vista:
			Settings.abertura_vista = true
			Settings.save()
		if _page == null:
			_show_menu())
