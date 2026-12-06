## Parte 2 de 2 de title_screen.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name TitleScreen
extends "res://scripts/ui/title_screen_p1.gd"


## Tela inicial dos apps: nome do jogo, versão, jogar, atualizações, wiki, destaques e novidades.
func _show_inicio_app() -> void:
	var center := _clear()
	var fundo := Brasas.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(fundo)
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var tela := get_viewport().get_visible_rect().size
	rolagem.custom_minimum_size = Vector2(minf(980.0, tela.x - 20.0), tela.y - 12.0)
	center.add_child(rolagem)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(col)
	var logo := _lbl("ARSON", 78, Color(1.0, 0.68, 0.26))
	logo.add_theme_constant_override("outline_size", 12)
	logo.add_theme_color_override("font_outline_color", Color(0.22, 0.07, 0.02))
	logo.add_theme_color_override("font_shadow_color", Color(1.0, 0.35, 0.08, 0.35))
	logo.add_theme_constant_override("shadow_offset_y", 6)
	col.add_child(logo)
	col.add_child(_lbl("R P G   O N L I N E   D E   F A N T A S I A   S O M B R I A", 13, Color(0.79, 0.66, 0.45)))
	var log := _log()
	if not log.is_empty():
		col.add_child(_lbl("versão %s · %s" % [log[0].get("versao", ""), log[0].get("data", "")], 14, GOLD))
	var jogar := _button("JOGAR", _show_slots, true, 28)
	jogar.custom_minimum_size = Vector2(300, 58)
	jogar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(jogar)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 12)
	col.add_child(links)
	var itens := [["Atualizações", _show_updates], ["Wiki do jogo", _wiki]]
	if AppUpdate.no_pc():
		itens.append(["Sair", func(): get_tree().quit()])
	for l in itens:
		var b := _button(l[0], l[1], false, 16)
		b.custom_minimum_size = Vector2(180, 38)
		links.add_child(b)
	var grade := HBoxContainer.new()
	grade.add_theme_constant_override("separation", 8)
	col.add_child(grade)
	for c in CARTOES:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _style(Color(0.11, 0.07, 0.045, 0.92), Color(0.29, 0.2, 0.125), 1, 8))
		var v := VBoxContainer.new()
		p.add_child(v)
		var t := _lbl(c[0], 14, Color(0.94, 0.71, 0.38), false)
		t.custom_minimum_size = Vector2(150, 0)
		v.add_child(t)
		v.add_child(_lbl(c[1], 12, Color(0.85, 0.78, 0.67), false))
		grade.add_child(p)
	if not log.is_empty():
		var nov := PanelContainer.new()
		nov.add_theme_stylebox_override("panel", _style(Color(0.06, 0.035, 0.02, 0.9), Color(0.29, 0.2, 0.125), 1, 8))
		var v2 := VBoxContainer.new()
		nov.add_child(v2)
		v2.add_child(_lbl("Novidades da versão %s — %s" % [log[0].get("versao", ""), log[0].get("titulo", "")], 15, Color(0.94, 0.71, 0.38), false))
		for it in (log[0].get("itens", []) as Array).slice(0, 4):
			v2.add_child(_lbl("• " + str(it), 13, Color(0.9, 0.85, 0.76), false))
		col.add_child(nov)


func _show_menu() -> void:
	_confirm_del = -1
	if inicio_app:
		_show_inicio_app()
		return
	var center := _clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	col.add_child(_lbl("ARSON", 64, Color(1, 0.62, 0.22)))
	col.add_child(_lbl("RPG online de magos", 16, DIM))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 14)
	col.add_child(sp)
	for b in [["Jogar", _show_slots, true], ["Wiki do jogo", _wiki, false], ["Atualizações", _show_updates, false]]:
		var bt := _button(b[0], b[1], b[2], 22)
		bt.custom_minimum_size = Vector2(340, 56)
		col.add_child(bt)
	var v := _versao()
	if v != "":
		col.add_child(_lbl("versão " + v, 13, DIM))


func setup() -> void:
	layer = 10
	Chars.migrate()
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.012, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_show_menu()
