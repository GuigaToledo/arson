## Parte 1 de 2 de game_menu.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Menu único do jogo (botão "Menu" ou Esc). Abas na lateral: Personagem, Magias (árvore),
## Equipamento, Automação, Gráficos, Progresso; e atalhos para Chat e Tela cheia.
## Tudo cabe sem rolagem. Enquanto está aberto, desenha em resolução máxima (texto nítido).
## O jogo não pausa (é online); tudo vale na hora e fica salvo.

const GOLD := Color(0.92, 0.82, 0.6)
const DIM := Color(0.72, 0.66, 0.58)
const PANEL := Vector2(940, 520)

var player: Player
var perf: Perf
## O HUD preenche: abrir o chat, o equipamento e alternar tela cheia.
var on_chat: Callable
var on_equip: Callable
var on_full: Callable

var _pages: Array[Control] = []
var _tab_btns: Array[Button] = []
var _cur := 0
var _char_box: VBoxContainer
var _tree: SpellTree
var _q_info: Label
var _zoom_slider: HSlider
var _box: PanelContainer


# ------------------------------------------------------------ Diagnóstico (testes)
var _diag_lbl: Label
var _diag_scroll: ScrollContainer
var _diag_t := 0.0


## Treino de magia: com a mana cheia, lança sozinho a magia escolhida (bom para subir a Luz curando).
var _train_opt: OptionButton


static var _icons := {}


## Cabe em qualquer tela: no máximo o tamanho de desenho, sempre com margem.
func _fit() -> void:
	if _box == null:
		return
	var vp := get_viewport().get_visible_rect().size
	_box.custom_minimum_size = Vector2(minf(PANEL.x, vp.x - 16.0), minf(PANEL.y, vp.y - 16.0))


# ------------------------------------------------------------ peças
func _style(bg: Color, border: Color, radius := 10, margin := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


func _lbl(text: String, size := 15, col := GOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiKit.fs(size))
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _refresh_char() -> void:
	if player == null:
		return
	for c in _char_box.get_children():
		c.queue_free()
	var cd := MageClass.info(player.classe)
	_char_box.add_child(_lbl("%s — %s" % [player.display_name if player.display_name != "" else Chars.nome, cd.nome], 20, cd.cor.lightened(0.15)))
	var f := preload("res://scripts/ui/ficha.gd").new()
	f.player = player
	var alto := (_box.custom_minimum_size.y if _box != null else 420.0) - 90.0
	f.custom_minimum_size = Vector2(0, maxf(260.0, alto))
	_char_box.add_child(f)
	f.atualizar()


## Repete linhas iguais seguidas como "linha ×N".
func _juntar(linhas: Array) -> Array:
	var out := []
	var i := 0
	while i < linhas.size():
		var j := i
		while j + 1 < linhas.size() and linhas[j + 1] == linhas[i]:
			j += 1
		out.append(linhas[i] if j == i else "%s  ×%d" % [linhas[i], j - i + 1])
		i = j + 1
	return out


func _refresh_diag() -> void:
	if _diag_lbl == null:
		return
	var t := PackedStringArray()
	t.append("== App ==")
	var jogo := FileAccess.get_file_as_string("res://app/jogo.txt").strip_edges() if FileAccess.file_exists("res://app/jogo.txt") else "(navegador/teste)"
	t.append("jogo: %s  assinatura: %s" % [jogo, str(Boot.app_sig)])
	t.append("plataforma: %s  modelo: %s" % [OS.get_name(), OS.get_model_name()])
	t.append("motor: %s  vídeo: %s" % [Engine.get_version_info().string, RenderingServer.get_video_adapter_name()])
	t.append("pacote baixado carregado: %s  quedas: %d  parou em: %s" % [str(Boot.pack_loaded), int(Boot.crashes), str(Boot.last_step)])
	t.append("")
	t.append("== Desempenho ==")
	t.append("fps: %d  nível de qualidade: %d  celular: %s" % [int(Engine.get_frames_per_second()), Settings.level_now, str(Settings.is_mobile())])
	t.append("")
	t.append("== Rede ==")
	var ns: NetSync = NetSync.inst
	if ns == null:
		t.append("(rede não iniciada)")
	else:
		t.append("status: %s" % ns.status)
		t.append("habilitada: %s  anfitrião: %s  pronta: %s  online: %d" % [str(ns.enabled), str(ns.is_host), str(ns.net_ready), ns.online_count])
		var nomes := PackedStringArray()
		for id in ns.remotes:
			var rp = ns.remotes[id]
			if is_instance_valid(rp):
				nomes.append("%s (nv %d)" % [rp.display_name, int(rp.level)])
		t.append("outros jogadores: %s" % (", ".join(nomes) if nomes.size() > 0 else "nenhum"))
	if AppUpdate.nativo() or OS.get_cmdline_user_args().has("--rede"):
		t.append(load("res://scripts/net/net_nativo.gd").teste_webrtc())
	var rede := Array(NetSync.diag_lines)
	t.append("-- registro da rede (%d linhas) --" % rede.size())
	t.append_array(PackedStringArray(_juntar(rede.slice(maxi(0, rede.size() - 40)))))
	t.append("")
	t.append("== Erros do motor (registro atual) ==")
	var erros := []
	var d := DirAccess.open("user://logs")
	if d:
		var arqs := Array(d.get_files()).filter(func(x): return x.ends_with(".log"))
		arqs.sort()
		if arqs.size() > 0:
			for ln in FileAccess.get_file_as_string("user://logs/" + str(arqs[arqs.size() - 1])).split("\n", false):
				if (ln.contains("ERROR") or ln.contains("WARNING") or ln.contains("arson-net")) and not ln.contains("ARSONPERF"):
					erros.append(ln.strip_edges().substr(0, 220))
	if erros.is_empty():
		t.append("(nenhum erro registrado)")
	else:
		t.append_array(PackedStringArray(_juntar(erros.slice(maxi(0, erros.size() - 60)))))
	_diag_lbl.text = "\n".join(t)


func _refresh_quality() -> void:
	if _q_info == null:
		return
	var ws := get_window().size
	var lv := clampi(Settings.level_now, 1, 10)
	var pct := int(round(Settings.LEVELS[lv] * 100))
	var how := "Automática: começa no mais leve e vai subindo enquanto o jogo roda liso; baixa sozinha se engasgar." if Settings.quality == 0 else "Fixa no nível escolhido."
	_q_info.text = "%s\nNo jogo: nível %d (%d%% da tela) · %d FPS · janela %dx%d\n(Com o menu aberto, tudo é desenhado em resolução máxima.)" % [how, lv, pct, int(Perf.fps), ws.x, ws.y]


func _show(i: int) -> void:
	_cur = i
	for j in _pages.size():
		_pages[j].visible = j == i
		var on := j == i
		_tab_btns[j].add_theme_stylebox_override("normal", _style(
			Color(0.3, 0.13, 0.05) if on else Color(0.12, 0.08, 0.05),
			Color(1, 0.65, 0.3) if on else Color(0.5, 0.38, 0.22), 8, 8))
	if i == 0:
		_refresh_char()
	elif i == 4:
		_refresh_quality()
	elif i == 6:
		_refresh_diag()


func _fill_trainer() -> void:
	if _train_opt == null or player == null:
		return
	_train_opt.clear()
	var cur := str(Settings.auto.get("treino_id", "luz:1"))
	var els := Spellbook.elements_of(player.classe) + ["luz"]
	var ids := []
	for e in els:
		for t in range(1, 9):
			ids.append("%s:%d" % [e, t])
	for t in [3, 5, 7, 8]:
		ids.append("fus:%d" % t)
	for id in ids:
		var sp := Spells.get_spell(id, player.classe)
		if sp.is_empty() or not player.spell_unlocked(id) or sp.type == "summon":
			continue
		_train_opt.add_item("%s  (%d mana)" % [sp.nome, int(sp.mana)])
		_train_opt.set_item_metadata(_train_opt.item_count - 1, id)
		if id == cur:
			_train_opt.select(_train_opt.item_count - 1)


func toggle() -> void:
	visible = not visible
	Perf.force_full = visible
	if perf:
		perf.apply()
	if visible:
		_fit()
		_fill_trainer()
		_show(_cur)
		_zoom_slider.set_value_no_signal(Settings.zoom)


func _btn(text: String, cb: Callable, size := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", UiKit.fs(size))
	b.add_theme_color_override("font_color", GOLD)
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.7))
	b.add_theme_stylebox_override("normal", _style(Color(0.12, 0.08, 0.05), Color(0.5, 0.38, 0.22), 8, 8))
	b.add_theme_stylebox_override("hover", _style(Color(0.2, 0.12, 0.06), Color(0.75, 0.55, 0.3), 8, 8))
	b.add_theme_stylebox_override("pressed", _style(Color(0.35, 0.14, 0.05), Color(0.9, 0.6, 0.3), 8, 8))
	b.pressed.connect(cb)
	return b


func _tab(i: int) -> void:
	if i == 2:
		# Equipamento abre o painel de equipamento (fora do menu)
		toggle()
		if on_equip.is_valid():
			on_equip.call()
		return
	_show(i)


func _vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


# ------------------------------------------------------------ Personagem
func _page_char() -> Control:
	_char_box = _vbox(8)
	return _char_box


func _page_diag() -> Control:
	var v := _vbox(6)
	v.add_child(_lbl("Informações para testes: versão, rede, erros do motor e desempenho. Arraste para rolar.", 13, DIM))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	for b in [_btn("Atualizar", _refresh_diag), _btn("Copiar tudo", func():
			DisplayServer.clipboard_set(_diag_lbl.text)
			_diag_lbl.text = "(copiado)\n" + _diag_lbl.text)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(h)
	_diag_scroll = ScrollContainer.new()
	_diag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_diag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_diag_scroll.custom_minimum_size = Vector2(0, 280)
	v.add_child(_diag_scroll)
	_diag_lbl = Label.new()
	_diag_lbl.add_theme_font_size_override("font_size", UiKit.fs(11))
	_diag_lbl.add_theme_color_override("font_color", Color(0.85, 0.8, 0.72))
	_diag_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_diag_lbl.custom_minimum_size = Vector2(640, 0)
	_diag_scroll.add_child(_diag_lbl)
	return v


# ------------------------------------------------------------ Magias
func _page_spells() -> Control:
	_tree = SpellTree.new()
	_tree.player = player
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return _tree


# ------------------------------------------------------------ Equipamento (abre o painel)
func _page_equip() -> Control:
	return Control.new()


## Caixinha de marcar bem visível (o ícone padrão é escuro demais no fundo escuro).
func _box_icon(on: bool) -> Texture2D:
	if _icons.has(on):
		return _icons[on]
	var n := 22
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in n:
		for x in n:
			var edge := x < 2 or y < 2 or x >= n - 2 or y >= n - 2
			if edge:
				img.set_pixel(x, y, Color(1, 0.75, 0.4))
			elif on and x >= 5 and y >= 5 and x < n - 5 and y < n - 5:
				img.set_pixel(x, y, Color(1, 0.62, 0.2))
			else:
				img.set_pixel(x, y, Color(0.05, 0.035, 0.025))
	_icons[on] = ImageTexture.create_from_image(img)
	return _icons[on]


func _check(key: String, name: String, col: Color) -> CheckBox:
	var c := CheckBox.new()
	c.text = name
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = bool(Settings.auto[key])
	c.add_theme_color_override("font_color", col)
	c.add_theme_color_override("font_pressed_color", col)
	c.add_theme_color_override("font_hover_color", col.lightened(0.2))
	c.add_theme_color_override("font_hover_pressed_color", col.lightened(0.2))
	c.add_theme_font_size_override("font_size", UiKit.fs(16))
	c.add_theme_icon_override("checked", _box_icon(true))
	c.add_theme_icon_override("unchecked", _box_icon(false))
	c.toggled.connect(func(on):
		Settings.auto[key] = on
		Settings.save())
	return c


func _trainer() -> Control:
	var v := _vbox(4)
	v.add_child(_check("treino", "Treino de magia", Color(1, 0.93, 0.6)))
	_train_opt = OptionButton.new()
	_train_opt.focus_mode = Control.FOCUS_NONE
	_train_opt.add_theme_font_size_override("font_size", UiKit.fs(15))
	_train_opt.custom_minimum_size = Vector2(0, 38)
	_train_opt.item_selected.connect(func(i):
		Settings.auto["treino_id"] = str(_train_opt.get_item_metadata(i))
		Settings.save())
	v.add_child(_train_opt)
	v.add_child(_lbl("Com a mana cheia, lança a magia escolhida (funciona até na vila).", 13, DIM))
	_fill_trainer()
	return v


func _toggle(key: String, name: String, desc: String, col: Color) -> Control:
	var v := _vbox(2)
	v.add_child(_check(key, name, col))
	v.add_child(_lbl(desc, 13, DIM))
	return v


func _pct(key: String, name: String, when: String, col: Color) -> Control:
	var v := _vbox(2)
	v.add_child(_check(key, name, col))
	var h := HBoxContainer.new()
	var lab := _lbl("%s %d%%" % [when, Settings.auto[key + "_pct"]], 13, DIM)
	lab.custom_minimum_size = Vector2(190, 0)
	lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(lab)
	var s := HSlider.new()
	s.min_value = 5
	s.max_value = 95
	s.step = 5
	s.value = float(Settings.auto[key + "_pct"])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(x):
		Settings.auto[key + "_pct"] = int(x)
		lab.text = "%s %d%%" % [when, int(x)]
		Settings.save())
	h.add_child(s)
	v.add_child(h)
	return v


# ------------------------------------------------------------ Automação
func _page_auto() -> Control:
	var v := _vbox(12)
	v.add_child(_lbl("Ligue só o que quiser. Vale na hora e fica salvo.", 14, DIM))
	v.add_child(_toggle("sabio", "Grande Sábio (avisos e análise)", "Painel discreto com avisos de vida, mana, golpes de chefe e missão, e a análise do monstro.", Color(0.35, 0.92, 1.0)))
	var perg := HBoxContainer.new()
	perg.add_theme_constant_override("separation", 8)
	for q in [["O que faço agora?", 0], ["Como fico mais forte?", 1], ["Onde acho o monstro?", 2]]:
		perg.add_child(_btn(q[0], func(): player.sabio_pergunta(int(q[1])), 14))
	v.add_child(perg)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)
	for w in [
		_toggle("alvo", "Alvo automático", "Mira sozinho o inimigo mais próximo (até 12 quadrados).", Color(1, 0.82, 0.23)),
		_toggle("ataque", "Magias de ataque automáticas", "Faz combos no alvo (e, sem mana para o combo, usa a magia mais forte que a mana pagar) e usa todas as magias de Luz: cura, renova as bênçãos quando acabam e protege você.", Color(1, 0.54, 0.23)),
		_pct("cura", "Cura automática", "quando a vida chegar a", Color(0.36, 1, 0.48)),
		_pct("pocao_vida", "Poção de vida automática", "quando a vida chegar a", Color(1, 0.42, 0.35)),
		_pct("pocao_mana", "Poção de mana automática", "quando a mana chegar a", Color(0.42, 0.66, 1)),
		_toggle("infinitas", "Poções infinitas", "As poções não acabam (pensado para celular e controle).", Color(0.91, 0.86, 0.8)),
		_toggle("escudo_auto", "Escudo automático", "Se o escudo está na barra, ativa sozinho e ativa de novo quando quebra ou acaba.", Color(0.6, 0.85, 1)),
		_toggle("summon_auto", "Invocação automática", "Se a invocação está na barra, invoca sozinha e invoca de novo quando ela morre.", Color(1, 0.8, 0.5)),
		_toggle("summon_agressivo", "Invocação agressiva", "Ligado: ataca sozinha o seu alvo e os inimigos perto. Desligado: só revida.", Color(1, 0.7, 0.4)),
		_trainer(),
	]:
		w.custom_minimum_size = Vector2(340, 0)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(w)
	return v


## Rótulo curto que não pode quebrar letra por letra (números, "Longe", "Perto").
func _nowrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


# ------------------------------------------------------------ Gráficos
func _page_graphics() -> Control:
	var v := _vbox(12)
	var m60 := _check("modo60", "Modo 60 fps", Color(0.55, 1, 0.55))
	m60.toggled.connect(func(_on):
		if perf:
			perf.apply()
		_refresh_quality())
	v.add_child(m60)
	v.add_child(_lbl("Batalha mais simples para o jogo correr liso: menos faíscas, círculos e poças das magias, sem chuva ou neve durante a luta, uma luz só e resolução um pouco menor.", 13, DIM))
	v.add_child(_check("clarao_impacto", "Clarão de impacto", Color(1.0, 0.95, 0.7)))
	v.add_child(_lbl("Mostra um clarão rápido quando uma magia atinge. Não muda dano nem gameplay (só visual).", 13, DIM))
	v.add_child(_lbl("Resolução do mundo", 17))
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.add_theme_font_size_override("font_size", UiKit.fs(15))
	opt.custom_minimum_size = Vector2(0, 40)
	for i in Settings.LEVEL_NAMES.size():
		opt.add_item(Settings.LEVEL_NAMES[i], i)
	opt.select(Settings.quality)
	opt.item_selected.connect(func(i):
		Settings.quality = i
		# escolher a qualidade na mão desliga o modo leve de segurança
		if OS.has_feature("web"):
			JavaScriptBridge.eval("try{localStorage.removeItem('arson-leve')}catch(e){}", true)
		if i == 0:
			Settings.level_now = 1
		Settings.save()
		perf.apply()
		_refresh_quality())
	v.add_child(opt)
	_q_info = _lbl("", 13, DIM)
	v.add_child(_q_info)

	v.add_child(_lbl("Distância de visão (zoom)", 17))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(_nowrap(_lbl("Longe", 14, DIM)))
	_zoom_slider = HSlider.new()
	_zoom_slider.min_value = Settings.ZOOM_MIN
	_zoom_slider.max_value = Settings.ZOOM_MAX
	_zoom_slider.step = 0.05
	_zoom_slider.value = Settings.zoom
	_zoom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_slider.focus_mode = Control.FOCUS_NONE
	_zoom_slider.value_changed.connect(func(z):
		player.set_zoom(z)
		Settings.save())
	h.add_child(_zoom_slider)
	h.add_child(_nowrap(_lbl("Perto", 14, DIM)))
	v.add_child(h)
	v.add_child(_lbl("No PC também dá para usar a roda do mouse ou as teclas + e −.", 13, DIM))
	v.add_child(_btn("Alternar tela cheia", func():
		if on_full.is_valid(): on_full.call()))
	return v


func _export_code() -> String:
	player.save()
	var f := FileAccess.open(Chars.path(), FileAccess.READ)
	if f == null:
		return ""
	return "ARSON2:" + Marshalls.utf8_to_base64(f.get_as_text())


# ------------------------------------------------------------ Grimório em espiral (modo leitura)
func _page_grimorio() -> Control:
	var g := GrimorioEspiral.new()
	g.player = player
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return g
