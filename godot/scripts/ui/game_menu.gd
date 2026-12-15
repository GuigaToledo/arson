## Parte 2 de 2 de game_menu.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name GameMenu
extends "res://scripts/ui/game_menu_p1.gd"


func _download() -> void:
	var code := _export_code()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(code.to_utf8_buffer(), "arson-%s-%s.txt" % [Chars.nome, Time.get_date_string_from_system()], "text/plain")
	else:
		DisplayServer.clipboard_set(code)
	CombatText.add(player.global_position + Vector2(0, -130), "Progresso exportado", Color(1, 0.85, 0.4), true)


func _copy() -> void:
	DisplayServer.clipboard_set(_export_code())
	CombatText.add(player.global_position + Vector2(0, -130), "Código copiado", Color(1, 0.85, 0.4), true)


func _go_title() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("location.reload()")
	else:
		get_tree().reload_current_scene()


func _alert(t: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("alert(%s)" % JSON.stringify(t))
	else:
		push_warning(t)


func import_code(code: String) -> void:
	code = code.strip_edges()
	if not code.begins_with("ARSON2:"):
		_alert("Código inválido: ele começa com ARSON2:")
		return
	var text := Marshalls.base64_to_utf8(code.substr(7))
	var c := ConfigFile.new()
	if c.parse(text) != OK or not c.has_section("jogador"):
		_alert("Código inválido ou incompleto.")
		return
	if str(c.get_value("jogador", "nome", "")) == "":
		c.set_value("jogador", "nome", Chars.nome)
	c.save(Chars.path())
	if str(c.get_value("jogador", "classe", player.classe)) != player.classe:
		# outra classe: volta à tela inicial para carregar o personagem certo
		_go_title()
		return
	player.reload()
	_refresh_char()
	CombatText.add(player.global_position + Vector2(0, -130), "Progresso importado!", Color(0.5, 1, 0.5), true)


func _paste() -> void:
	if not OS.has_feature("web"):
		import_code(DisplayServer.clipboard_get())
		return
	var s = JavaScriptBridge.eval("prompt('Cole aqui o código de progresso (começa com ARSON2:)') || ''", true)
	if str(s).strip_edges() == "":
		return
	var ok = JavaScriptBridge.eval("confirm('Importar vai substituir o progresso DESTE personagem. Continuar?')", true)
	if ok:
		import_code(str(s))


# ------------------------------------------------------------ Progresso
func _page_save() -> Control:
	var v := _vbox(12)
	v.add_child(_lbl("O progresso é salvo sozinho neste navegador a cada poucos segundos. Para não perder nada se o navegador limpar os dados (ou para jogar em outro aparelho), exporte e guarde o código ou o arquivo.", 14, DIM))
	var h1 := HBoxContainer.new()
	h1.add_theme_constant_override("separation", 8)
	for b in [_btn("Baixar arquivo de progresso", _download), _btn("Copiar código", _copy), _btn("Importar (colar código)", _paste)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h1.add_child(b)
	v.add_child(h1)
	return v


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			toggle())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiKit.box(Color(0.06, 0.045, 0.035, 0.98), Color(0.66, 0.48, 0.26), 12, 10))
	_box = box
	_fit()
	get_viewport().size_changed.connect(_fit)
	center.add_child(box)
	UiKit.fechar_x(box, func(): if visible: toggle())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)

	# abas na lateral
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(160, 0)
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	var t := _lbl("ARSON", 24, Color(1, 0.62, 0.22))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(t)
	var names := ["Personagem", "Magias", "Inventário", "Automação", "Gráficos", "Progresso", "Diagnóstico"]
	for i in names.size():
		var b := _btn(names[i], func(): _tab(i), 16)
		_tab_btns.append(b)
		side.add_child(b)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(sp)
	side.add_child(_btn("Trocar de personagem", func():
		player.save()
		_go_title(), 14))
	var bf := _btn("Tela cheia", func():
		if on_full.is_valid(): on_full.call(), 14)
	side.add_child(bf)
	var close := _btn("Voltar ao jogo", toggle, 16)
	close.add_theme_stylebox_override("normal", _style(Color(0.4, 0.14, 0.04), Color(1, 0.6, 0.25), 8, 8))
	side.add_child(close)

	# conteúdo
	var content := PanelContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_stylebox_override("panel", _style(Color(0.09, 0.065, 0.05), Color(0.35, 0.26, 0.15), 8, 14))
	row.add_child(content)
	for pg in [_page_char(), _page_spells(), _page_equip(), _page_auto(), _page_graphics(), _page_save(), _page_diag()]:
		content.add_child(pg)
		_pages.append(pg)
	# X no canto de cima à direita (por cima de tudo, só o botão recebe toque)
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(over)
	var x := UiKit.button("X", toggle, 20, true)
	x.custom_minimum_size = Vector2(46, 42)
	x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	x.offset_left = -40
	x.offset_top = -6
	x.offset_right = 6
	x.offset_bottom = 36
	over.add_child(x)
	_show(0)


func bind(p: Player, pf: Perf) -> void:
	player = p
	perf = pf
	layer = 4
	_build()
	visible = false


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and get_viewport().gui_get_focus_owner() == null:
		toggle()
		get_viewport().set_input_as_handled()


func _process(_d: float) -> void:
	if visible and _cur == 4:
		_refresh_quality()


func _bar_row(name: String, lv: int, f: float, txt: String, col: Color) -> Control:
	var v := _vbox(2)
	var h := HBoxContainer.new()
	var n := _lbl(name, 16, col.lightened(0.2))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	h.add_child(_nowrap(_lbl(str(lv), 18, Color(1, 0.85, 0.35))))
	v.add_child(h)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 1
	bar.value = clampf(f, 0, 1)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.6), Color(0.3, 0.22, 0.12), 4, 0))
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	v.add_child(_lbl(txt, 12, DIM))
	return v
