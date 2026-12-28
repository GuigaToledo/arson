## Parte 1 de 2 de game_menu.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends CanvasLayer

## Páginas do menu do jogo: ficha, magias, Grande Sábio, gráficos, teclas, conta e diagnóstico.
## Enquanto está aberto, desenha em resolução máxima (texto nítido). O jogo não pausa (é online); tudo vale na hora e fica salvo.

const GOLD := UiKit.TEXTO
const DIM := UiKit.DIM
const Dicas := preload("res://scripts/ui/dicas.gd")

var player: Player
var perf: Perf
var hud: Hud
## O HUD preenche: abrir o chat, o equipamento e alternar tela cheia.
var on_chat: Callable
var on_equip: Callable
var on_full: Callable

var _cur := 0
var _char_box: VBoxContainer
var _tree
var _q_info: Label
var _zoom_slider: HSlider


# ------------------------------------------------------------ Diagnóstico (testes)
var _diag_lbl: Label
var _diag_scroll: ScrollContainer
var _diag_t := 0.0


## Treino de magia: com a mana cheia, lança sozinho a magia escolhida (bom para subir a Luz curando).
var _train_opt: OptionButton


# ------------------------------------------------------------ peças
func _lbl(text: String, size := 15, col := GOLD) -> Label:
	var l := UiKit.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _btn(text: String, cb: Callable, size := 15) -> Button:
	return UiKit.botao(text, cb, size)


func _vbox(sep := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


## Página com rolagem própria (o conteúdo pode passar da tela em 1280 x 720).
func _rolo(dentro: Control) -> ScrollContainer:
	var r := ScrollContainer.new()
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(dentro)
	return r


func _folha(dentro: Control, margem := 18.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.quadro(margem))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(dentro)
	return p


## A ficha é refeita ao abrir a aba (o resto do tempo ela se atualiza sozinha).
func _refresh_char() -> void:
	if player == null or _char_box == null:
		return
	for c in _char_box.get_children():
		_char_box.remove_child(c)
		c.queue_free()
	var f := preload("res://scripts/ui/ficha.gd").new()
	f.player = player
	f.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_char_box.add_child(f)
	f.atualizar()
	_boneco.mostrar(player.classe, Transmog.ids(player), player.aparencia)
	_refresh_progresso()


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
	if AppUpdate.no_pc() or OS.get_cmdline_user_args().has("--rede"):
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


func _fill_trainer() -> void:
	if _train_opt == null or player == null:
		return
	_train_opt.clear()
	var cur := str(Settings.auto.get("treino_id", "luz:1"))
	var els := player.elementos_ativos()
	var ids := []
	for e in els:
		for t in range(1, 9):
			ids.append("%s:%d" % [e, t])
	for t in [3, 5, 7, 8]:
		ids.append("fus:%d" % t)
	if player.vocacao == "necromancer":
		ids = ["necro:osso", "necro:gole", "necro:armadura", "necro:escudo", "necro:espinhos", "necro:garras", "necro:sangria", "necro:medo", "necro:lanca", "necro:praga", "necro:cranios", "necro:cegueira", "necro:costelas", "necro:hemorragia", "necro:mare", "necro:olho", "necro:podridao", "necro:cemiterio", "necro:ceifa", "necro:procissao"]      # as outras dependem de corpos, feridos ou movem quem lança
		cur = "necro:gole" if cur == "luz:1" else cur
	for id in ids:
		var sp := Spells.get_spell(id, player.classe)
		if sp.is_empty() or not player.spell_unlocked(id) or sp.type == "summon":
			continue
		_train_opt.add_item("%s  (%d mana)" % [sp.nome, int(sp.mana)])
		_train_opt.set_item_metadata(_train_opt.item_count - 1, id)
		if id == cur:
			_train_opt.select(_train_opt.item_count - 1)


# ------------------------------------------------------------ Personagem
const Boneco := preload("res://scripts/ui/boneco.gd")
const Transmog := preload("res://scripts/game/transmog.gd")
const Prof := preload("res://scripts/game/profissoes.gd")
var _boneco: Control
var _progresso: VBoxContainer


func _page_char() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var esq := _vbox(6)
	esq.size_flags_horizontal = Control.SIZE_FILL
	esq.custom_minimum_size = Vector2(300, 0)
	h.add_child(esq)
	_boneco = Boneco.new()
	_boneco.escala = 3.0
	_boneco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_boneco.custom_minimum_size = Vector2(0, 190)
	esq.add_child(_boneco)
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 8)
	for par in [["« Girar", -1], ["Girar »", 1]]:
		var b := UiKit.botao(par[0], func(): _boneco.girar(int(par[1])), 13)
		b.custom_minimum_size.x = 130
		g.add_child(b)
	esq.add_child(g)
	var esp := UiKit.botao("Mudar aparência", func(): preload("res://scripts/ui/espelho.gd").abrir(get_tree().root, player), 13)
	esq.add_child(esp)
	_progresso = _vbox(4)
	esq.add_child(_progresso)
	_char_box = _vbox(8)
	_char_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(_folha(_char_box, 14.0))
	return h


## Barras do lado do personagem: nível, magia e a produção mais alta.
func _refresh_progresso() -> void:
	for c in _progresso.get_children():
		_progresso.remove_child(c)
		c.queue_free()
	var a := Rules.xp_to_reach(player.level)
	var b := Rules.xp_to_reach(player.level + 1)
	_progresso.add_child(_bar_row("Nível", player.level, float(player.xp - a) / maxf(1.0, float(b - a)), UiKit.BRASA))
	_progresso.add_child(_bar_row("Magia", player.magia(), float(player.skills.magia[1]) / maxf(1.0, float(Rules.skill_need("magia", player.magia()))), UiKit.ARCANO))
	_progresso.add_child(_bar_row("Defesa", int(player.skills.defesa[0]), float(player.skills.defesa[1]) / maxf(1.0, float(Rules.skill_need("defesa", int(player.skills.defesa[0])))), Color(0.42, 0.66, 0.95)))


func _bar_row(nome: String, lv: int, f: float, col: Color) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var n := UiKit.label(nome, 14, DIM)
	n.custom_minimum_size = Vector2(58, 0)
	h.add_child(n)
	var pb := UiKit.barra(clampf(f, 0.0, 1.0), 1.0, col, 8.0)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pb)
	var v := UiKit.label(str(lv), 16, Color.WHITE)
	v.custom_minimum_size = Vector2(36, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(v)
	return h


# ------------------------------------------------------------ Diagnóstico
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
	_diag_lbl.add_theme_color_override("font_color", UiKit.TEXTO)
	_diag_lbl.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_diag_lbl.custom_minimum_size = Vector2(640, 0)
	_diag_scroll.add_child(_diag_lbl)
	return v


# ------------------------------------------------------------ Magias
func _page_spells() -> Control:
	_tree = GrimorioEspiral.new()
	_tree.player = player
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return _tree


func _check(key: String, name: String, col: Color) -> CheckBox:
	var c := CheckBox.new()
	c.text = name
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = bool(Settings.auto[key])
	c.add_theme_color_override("font_color", col)
	c.add_theme_color_override("font_pressed_color", col)
	c.add_theme_color_override("font_hover_color", col.lightened(0.2))
	c.add_theme_color_override("font_hover_pressed_color", col.lightened(0.2))
	c.add_theme_font_size_override("font_size", UiKit.fs(15))
	c.toggled.connect(func(on):
		Settings.auto[key] = on
		Settings.save())
	return c


func _trainer() -> Control:
	var v := _vbox(4)
	v.add_child(_check("treino", "Treino de magia", UiKit.MOEDA))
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


# ------------------------------------------------------------ Grande Sábio (perguntas e o que ele faz sozinho)
var _sabio_fala: Label


func _page_auto() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var esq := _vbox(8)
	esq.add_child(UiKit.title("Pergunte ao Grande Sábio", 18))
	for q in [["O que faço agora?", 0], ["Como fico mais forte?", 1], ["Onde acho o monstro?", 2]]:
		esq.add_child(UiKit.botao(q[0], func(): _sabio_fala.text = str(Sabio.guia(player, int(q[1]))), 14))
	esq.add_child(UiKit.fio())
	_sabio_fala = _lbl("Escolha uma pergunta.", 14)
	esq.add_child(_rolo(_sabio_fala))
	esq.add_child(_toggle("sabio", "Avisos e análise durante o jogo", "Avisa de vida, mana, golpe de chefe e missão, e analisa o monstro marcado.", UiKit.ARCANO_LUZ))
	var f := _folha(esq)
	f.size_flags_stretch_ratio = 0.62
	h.add_child(f)
	var dir := _vbox(10)
	dir.add_child(UiKit.title("O que ele faz sozinho", 18))
	dir.add_child(_lbl("Ligue só o que quiser. Vale na hora e fica salvo. A tecla %s pausa e religa tudo de uma vez." % Player.Teclas.da("pausa") if Settings.pausa.is_empty() else "Tudo pausado. Aperte a mesma tecla de novo para religar o que estava ligado.", 13, DIM if Settings.pausa.is_empty() else Color(1.0, 0.72, 0.5)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 14)
	for w in [
		_toggle("alvo", "Alvo automático", "Mira sozinho o inimigo mais próximo (até 12 quadrados).", Color(1, 0.84, 0.42)),
		_toggle("perseguir", "Perseguir o alvo", "Anda sozinho até o alvo sempre que você mira em um. Andar na mão tem prioridade. Atalho: %s." % Player.Teclas.da("perseguir"), Color(1, 0.72, 0.5)),
		_toggle("ataque", "Magias de ataque automáticas", "Faz combos no alvo (e, sem mana para o combo, usa a magia mais forte que a mana pagar) e usa todas as magias de Luz: cura, renova as bênçãos quando acabam e protege você.", Color(1, 0.62, 0.36)),
		_pct("cura", "Cura automática", "quando a vida chegar a", Color(0.46, 1, 0.58)),
		_pct("pocao_vida", "Poção de vida automática", "quando a vida chegar a", Color(1, 0.50, 0.46)),
		_pct("pocao_mana", "Poção de mana automática", "quando a mana chegar a", Color(0.50, 0.72, 1)),
		_toggle("infinitas", "Poções infinitas", "As poções não acabam (pensado para celular e controle).", UiKit.TEXTO),
		_toggle("escudo_auto", "Escudo automático", "Se o escudo está na barra, ativa sozinho e ativa de novo quando quebra ou acaba.", Color(0.6, 0.85, 1)),
		_toggle("summon_auto", "Invocação automática", "Se a invocação está na barra, invoca sozinha e invoca de novo quando ela morre.", UiKit.TITULO),
		_toggle("summon_agressivo", "Invocação agressiva", "Ligado: ataca sozinha o seu alvo e os inimigos perto. Desligado: só revida.", UiKit.TITULO),
		_trainer(),
	]:
		w.custom_minimum_size = Vector2(240, 0)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(w)
	dir.add_child(_rolo(grid))
	h.add_child(_folha(dir))
	return h


## Rótulo curto que não pode quebrar letra por letra (números, "Longe", "Perto").
func _nowrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


# ------------------------------------------------------------ Gráficos
func _page_graphics() -> Control:
	var v := _vbox(12)
	var m60 := _check("modo60", "Modo 60 fps", UiKit.BOM)
	m60.toggled.connect(func(_on):
		if perf:
			perf.apply()
		_refresh_quality())
	v.add_child(m60)
	v.add_child(_lbl("Batalha mais simples para o jogo correr liso: menos faíscas, círculos e poças das magias, sem chuva ou neve durante a luta, uma luz só e resolução um pouco menor.", 13, DIM))
	v.add_child(_check("clarao_impacto", "Clarão de impacto", UiKit.TEXTO))
	v.add_child(_lbl("Mostra um clarão rápido quando uma magia atinge. Não muda dano nem gameplay (só visual).", 13, DIM))
	v.add_child(UiKit.title("Resolução do mundo", 17))
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.add_theme_font_size_override("font_size", UiKit.fs(15))
	opt.custom_minimum_size = Vector2(0, 40)
	for i in Settings.LEVEL_NAMES.size():
		opt.add_item(Settings.LEVEL_NAMES[i], i)
	opt.select(Settings.quality)
	opt.item_selected.connect(func(i):
		Settings.quality = i
		if i == 0:
			Settings.level_now = 1
		Settings.save()
		perf.apply()
		_refresh_quality())
	v.add_child(opt)
	_q_info = _lbl("", 13, DIM)
	v.add_child(_q_info)

	if AppUpdate.no_pc():
		_modo_video(v)
	v.add_child(UiKit.title("Distância de visão (zoom)", 17))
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
	var tc := _btn("Alternar tela cheia", func():
		if on_full.is_valid(): on_full.call())
	tc.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tc.custom_minimum_size.x = 220
	v.add_child(tc)
	return v


## Modo de vídeo: Automático ou um fixo. Só dá para escolher o que roda neste PC (os que ainda não foram usados são
## testados numa janelinha, com o menu aberto).
func _modo_video(v: VBoxContainer) -> void:
	v.add_child(UiKit.title("Modo de vídeo", 17))
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.add_theme_font_size_override("font_size", UiKit.fs(15))
	opt.custom_minimum_size = Vector2(0, 40)
	var modos: Array = ["auto"] + ModoVideo.ORDEM
	var info := _lbl("", 13, DIM)
	var abrir := _btn("Reabrir o jogo neste modo", func():
		AppUpdate.guardar_retorno(get_tree())
		AppUpdate.encerrar(get_tree(), AppUpdate.args_reabrir()))
	abrir.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	abrir.custom_minimum_size.x = 280
	abrir.visible = false
	var pinta := func(testando: String):
		var e := ModoVideo.ler()
		opt.clear()
		for i in modos.size():
			var m: String = modos[i]
			var roda: bool = m in ["auto", "opengl3", ModoVideo.atual()] or e.bons.has(m)
			var nota := "" if roda else (" · testando…" if m == testando else (" · não roda neste PC" if e.falhas.has(m) else " · ainda não testado"))
			opt.add_item(ModoVideo.NOMES[m] + nota, i)
			opt.set_item_disabled(i, not roda)
			if m == e.escolha:
				opt.select(i)
		info.text = "Em uso agora: %s. No Automático o jogo escolhe o melhor que a sua placa aguenta e troca sozinho se algum falhar." % ModoVideo.NOMES.get(ModoVideo.atual(), ModoVideo.atual())
	opt.item_selected.connect(func(i):
		var e := ModoVideo.ler()
		e.escolha = modos[i]
		ModoVideo.gravar(e)
		abrir.visible = ModoVideo.escolher(e) != ModoVideo.atual())
	v.add_child(opt)
	v.add_child(info)
	v.add_child(abrir)
	pinta.call("")
	# os testes só começam quando a página aparece, e um de cada vez
	var testa := func():
		if not is_instance_valid(opt) or not opt.is_visible_in_tree() or opt.has_meta("testou"):
			return
		opt.set_meta("testou", true)
		for m: String in ModoVideo.ORDEM:
			var e := ModoVideo.ler()
			if m in ["opengl3", ModoVideo.atual()] or e.bons.has(m) or e.falhas.has(m):
				continue
			pinta.call(m)
			await ModoVideo.testar(get_tree(), m)
			if not is_instance_valid(opt):
				return
			pinta.call("")
	opt.visibility_changed.connect(testa)
	testa.call_deferred()


# ------------------------------------------------------------ Teclas e controle
const TECLAS_JOGO := [["W|A|S|D", "Andar", "Analógico esquerdo"], ["1 a 0", "Magias da barra", "A, X, Y, B e RB"], ["Alt|1 a 0", "Segunda fileira", "RT com A, X, Y"], ["Espaço", "Marcar o inimigo perto", ""],
	["Shift", "Esquivar", "LB"], ["R", "Corrida automática", "Apertar o analógico esquerdo"], ["Q", "Poção de vida", "Direcional para a esquerda"], ["E", "Poção de mana", "Direcional para a direita"],
	["T", "Voltar ao templo", "Direcional para baixo"], ["F", "Levantar um amigo caído", "A"], ["Enter", "Bate-papo", ""]]
const TECLAS_JANELAS := [["Esc", "Menu", "Start"], ["M", "Mapa", "Direcional para cima"], ["I", "Bolsa", "Back"], ["P", "Ficha do personagem", ""], ["J", "Grupo", ""], ["L", "Leilão", ""], ["G", "Trocar com um jogador", "Apertar o analógico direito"],
	["F11", "Tela cheia", ""]]
const TECLAS_MENU := [["Setas", "Mover o destaque", "Direcional ou analógico"], ["Enter", "Confirmar", "A"], ["Esc", "Voltar", "B"], ["Q|E", "Trocar de aba", "LB e RB"], ["PgUp|PgDn", "Rolar", "Analógico direito"]]


func _page_teclas() -> Control:
	var v := _vbox(8)
	var m: VBoxContainer = preload("res://scripts/ui/menu_teclas.gd").new()
	m.player = player
	v.add_child(m)
	v.add_child(UiKit.fio())
	v.add_child(UiKit.title("Controle", 18))
	for bloco in [["No jogo", TECLAS_JOGO], ["Janelas", TECLAS_JANELAS], ["Dentro dos menus", TECLAS_MENU]]:
		v.add_child(UiKit.label(bloco[0], 15, UiKit.TITULO))
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 20)
		g.add_theme_constant_override("v_separation", 5)
		for t in bloco[1]:
			if str(t[2]) == "":
				continue
			var o := UiKit.label(str(t[1]), 14)
			o.custom_minimum_size = Vector2(190, 0)
			g.add_child(o)
			var c := UiKit.label(str(t[2]), 13, DIM)
			c.custom_minimum_size = Vector2(230, 0)
			g.add_child(c)
		v.add_child(g)
	return v


# ------------------------------------------------------------ Conta
var _conta_msg: Label


func _page_conta() -> Control:
	var v := _vbox(10)
	if not Conta.logado():
		v.add_child(UiKit.title("Jogando sem conta", 18))
		v.add_child(_lbl("Este personagem fica só neste computador. Com uma conta ele vai com você para qualquer lugar e entra no Top Rank. Volte à tela inicial e escolha Conta para criar uma.", 14, DIM))
		return v
	v.add_child(UiKit.title("Conta: " + Conta.usuario(), 18))
	v.add_child(_lbl("Seus personagens ficam guardados no servidor a cada minuto e meio e ao sair.", 14, DIM))
	v.add_child(UiKit.fio())
	v.add_child(_lbl("Trocar a senha", 16))
	var c1 := UiKit.campo("Senha de agora", 15, 60)
	var c2 := UiKit.campo("Senha nova", 15, 60)
	for c in [c1, c2]:
		c.secret = true
		c.custom_minimum_size.x = 320
		c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(c)
	_conta_msg = _lbl("", 14, UiKit.AVISO)
	var b := _btn("Trocar a senha", Callable())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 220
	b.pressed.connect(func():
		var erro := Conta.conferir_senha(Conta.usuario(), c2.text)
		if c1.text == "":
			erro = "Escreva a senha de agora."
		if erro != "":
			_dizer_conta(erro, false)
			return
		b.disabled = true
		_dizer_conta("Trocando...", true)
		var r: Dictionary = await Conta.trocar_senha(c1.text, c2.text)
		if not is_instance_valid(b):
			return
		b.disabled = false
		if bool(r.get("ok", false)):
			c1.text = ""
			c2.text = ""
		_dizer_conta("Senha trocada." if bool(r.get("ok", false)) else str(r.get("erro", "Não deu certo. Tente de novo.")), bool(r.get("ok", false))))
	v.add_child(b)
	v.add_child(_conta_msg)
	v.add_child(UiKit.fio())
	v.add_child(_lbl("Sair da conta guarda o personagem e volta à tela inicial.", 14, DIM))
	var s := _btn("Sair da conta", _sair_da_conta)
	s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	s.custom_minimum_size.x = 220
	v.add_child(s)
	return v


func _dizer_conta(t: String, bom: bool) -> void:
	_conta_msg.text = t
	_conta_msg.add_theme_color_override("font_color", UiKit.BOM if bom else UiKit.RUIM)


func _sair_da_conta() -> void:
	pass


func _export_code() -> String:
	player.save()
	var f := FileAccess.open(Chars.path(), FileAccess.READ)
	if f == null:
		return ""
	return "ARSON2:" + Marshalls.utf8_to_base64(f.get_as_text())
