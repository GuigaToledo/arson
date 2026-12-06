class_name Hud
extends CanvasLayer
## Controles pensados para o celular (e que também funcionam no PC):
## - joystick à esquerda embaixo (ou toque no chão para andar)
## - botão grande de Bola de Fogo e botão de Correr à direita embaixo
## - retrato com vida e mana no canto superior esquerdo
## - botão "Menu" (tudo junto: personagem, magias, equipamento, automação, gráficos, chat, tela cheia) no canto superior direito

const EMU := InputEvent.DEVICE_ID_EMULATION
const MOUSE_JOY := 999

var player: Player
var net: NetSync
var panel: EquipmentPanel
var bars: StatusBars
var joystick: Joystick
var wheel: SpellWheel
## Celular (joystick + leque de magias) ou PC (teclado: barra 1-8, R corre, Shift dash).
var mobile := false
var run_btn: RoundButton
var esq_btn: RoundButton
var ret_btn: Button
var rev_btn: RoundButton
var desistir_btn: RoundButton
var troca_btn: RoundButton
var troca_painel
var caido_lbl: Label
var regiao_lbl: Label
## Nome da região numa posição do mundo (o mapa preenche).
var regiao_fn := Callable()
var _regiao := ""
var _regiao_vista := ""
var _regiao_t := 0.0
var _rev_idx := -99
var _ui_t := 0.0
## Chat da tela principal (jogadores, NPCs, itens e experiência).
const Registro := preload("res://scripts/game/registro.gd")
var chat: Control
## DPS, cura por segundo, maior golpe e maior cura. Fica acima do chat.
var medidor: Control
var _npc_fala_t := 6.0
var _npc_fala_i := {}
var chat_input: LineEdit
var rotate_msg: Label
var names: NameTags
var spellbar: SpellBar
## A barra de magias é desenhada uma vez numa textura (12 vezes por segundo); na tela vai só a imagem.
var spellbar_sv: SubViewport
var spellbar_view: TextureRect
var skill_panel: SkillPanel
## Missões abertas, embaixo do minimapa.
const QuestsHud := preload("res://scripts/ui/quests_hud.gd")
var quests: VBoxContainer
var controle: Control
var clock_lbl: Label
## Minimapa (lado de cima à direita): o script vem de ui/minimap.gd.
const MINIMAP := 132.0
var minimap_box: Control
var minimap: Control


func set_map(m) -> void:
	if minimap_box == null or m == null or not ResourceLoader.exists("res://scripts/ui/minimap.gd"):
		return
	minimap = load("res://scripts/ui/minimap.gd").new()
	minimap.size = Vector2(MINIMAP, MINIMAP)
	minimap.neblina = preload("res://scripts/ui/neblina.gd").new()
	minimap.slot = Chars.slot
	minimap_box.add_child(minimap)
	minimap.setup(m, player)


var _mapa_g: Control = null


## Mapa grande (tecla M ou toque no minimapa): tudo o que já foi explorado.
func mapa_grande() -> void:
	if _mapa_g != null:
		_mapa_g.queue_free()
		_mapa_g = null
		return
	if minimap == null:
		return
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			mapa_grande())
	minimap_box.get_parent().add_child(fundo)
	var tela := get_viewport().get_visible_rect().size
	var m: Control = load("res://scripts/ui/minimap.gd").new()
	m.inteiro = true
	m.neblina = minimap.neblina
	m.position = Vector2(tela.x * 0.04, tela.y * 0.05)
	m.size = Vector2(tela.x * 0.92, tela.y * 0.9)
	fundo.add_child(m)
	m.setup(minimap.map, player)
	_mapa_g = fundo
var game_menu: GameMenu
var _joy_idx := -1


func bind(p: Player, n: NetSync, eq_panel: EquipmentPanel = null) -> void:
	Medidor.zerar()
	layer = 2  # acima do pós-processamento
	player = p
	net = n
	panel = eq_panel
	_build()
	net.chat_received.connect(_on_chat)


func _label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _menu_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(78, 40)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.92, 0.82, 0.6))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.06, 0.05, 0.85) if st != "pressed" else Color(0.3, 0.12, 0.05, 0.9)
		sb.border_color = Color(0.5, 0.38, 0.22)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	names = NameTags.new()
	names.set_anchors_preset(Control.PRESET_FULL_RECT)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(names)

	bars = StatusBars.new()
	bars.position = Vector2(8, 8)
	bars.scale = Vector2(0.75, 0.75)  # pedido: foto do avatar e barras 25% menores
	bars.size = Vector2(280, 84)
	bars.portrait = load("res://assets/ui/retrato_mago.jpg")
	root.add_child(bars)

	# minimapa no canto de cima à direita; Menu e Bolsa pequenos, empilhados à esquerda dele
	minimap_box = Control.new()
	minimap_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap_box.offset_left = -8 - MINIMAP
	minimap_box.offset_right = -8
	minimap_box.offset_top = 8
	minimap_box.offset_bottom = 8 + MINIMAP
	# tocar no minimapa abre o mapa grande
	minimap_box.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap_box.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			mapa_grande())
	root.add_child(minimap_box)
	var menu := VBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	menu.offset_right = -8 - MINIMAP - 6
	menu.offset_top = 8
	menu.add_theme_constant_override("separation", 4)
	root.add_child(menu)
	var mb := _menu_btn("Menu", func(): if game_menu: game_menu.toggle())
	mb.custom_minimum_size = Vector2(62, 30)
	mb.add_theme_font_size_override("font_size", 12)
	menu.add_child(mb)
	var bb := _menu_btn("Bolsa", _toggle_panel)
	bb.custom_minimum_size = Vector2(62, 30)
	bb.add_theme_font_size_override("font_size", 12)
	menu.add_child(bb)
	var gb := _menu_btn("Grupo", func(): if grupo_painel: grupo_painel.toggle())
	gb.custom_minimum_size = Vector2(62, 30)
	gb.add_theme_font_size_override("font_size", 12)
	gb.tooltip_text = "Grupo: convidar jogadores e dividir a experiência (tecla J)"
	menu.add_child(gb)
	ret_btn = _menu_btn("Voltar", func(): player.retornar())
	ret_btn.custom_minimum_size = Vector2(62, 30)
	ret_btn.add_theme_font_size_override("font_size", 12)
	ret_btn.tooltip_text = "Voltar à sua casa ou ao templo (T vai direto ao templo)"
	menu.add_child(ret_btn)

	joystick = Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 10
	joystick.offset_top = -190
	joystick.offset_right = 190
	joystick.offset_bottom = -10
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(joystick)


	wheel = SpellWheel.new()
	wheel.player = player
	wheel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	wheel.offset_left = -308
	wheel.offset_top = -308
	wheel.offset_right = -8
	wheel.offset_bottom = -8
	root.add_child(wheel)

	fome = FomeMedidor.new()
	fome.player = player
	fome.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fome.tooltip_text = "Fome: come sozinho aos 10% (a comida fica na mochila). Barriga cheia = vida e mana em dobro."
	root.add_child(fome)
	sede = FomeMedidor.new()
	sede.tipo = "sede"
	sede.player = player
	sede.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sede.tooltip_text = "Sede: bebe do cantil sozinho aos 10%."
	root.add_child(sede)
	_ajustar_fome()

	run_btn = RoundButton.new()
	run_btn.text = "Correr"
	run_btn.color = Color(0.35, 0.3, 0.22)
	run_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	# em cima do joystick
	run_btn.offset_left = 69
	run_btn.offset_top = -262
	run_btn.offset_right = 131
	run_btn.offset_bottom = -200
	root.add_child(run_btn)

	# esquiva: ao lado do joystick (só no celular; no PC é a tecla C)
	esq_btn = RoundButton.new()
	esq_btn.text = "Esquiva"
	esq_btn.color = Color(0.2, 0.34, 0.46)
	esq_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	esq_btn.offset_left = 190
	esq_btn.offset_top = -150
	esq_btn.offset_right = 260
	esq_btn.offset_bottom = -80
	root.add_child(esq_btn)

	rev_btn = _botao_centro("Reanimar", Color(0.2, 0.5, 0.24), -150.0, 84.0)
	root.add_child(rev_btn)
	desistir_btn = _botao_centro("Desistir", Color(0.45, 0.14, 0.1), -150.0, 76.0)
	root.add_child(desistir_btn)
	# à esquerda do Reanimar, para o toque não cair no mesmo lugar
	troca_btn = _botao_centro("Trocar", Color(0.22, 0.32, 0.48), -140.0, 50.0)
	troca_btn.fonte = 11
	troca_btn.offset_left -= 150.0
	troca_btn.offset_right -= 150.0
	root.add_child(troca_btn)
	troca_painel = preload("res://scripts/ui/trade_panel.gd").new()
	troca_painel.player = player
	troca_painel.botao = troca_btn
	troca_painel.name = "Troca"
	add_child(troca_painel)
	grupo_painel = preload("res://scripts/ui/grupo_panel.gd").new()
	grupo_painel.player = player
	grupo_painel.name = "Grupo"
	add_child(grupo_painel)

	caido_lbl = _label(22, Color(1, 0.6, 0.45))
	caido_lbl.set_anchors_preset(Control.PRESET_CENTER)
	caido_lbl.offset_left = -300
	caido_lbl.offset_right = 300
	caido_lbl.offset_top = -150
	caido_lbl.offset_bottom = -90
	caido_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caido_lbl.visible = false
	root.add_child(caido_lbl)

	regiao_lbl = _label(34, Color(1, 0.84, 0.52))
	regiao_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	regiao_lbl.offset_left = -360
	regiao_lbl.offset_right = 360
	regiao_lbl.offset_top = 70
	regiao_lbl.offset_bottom = 120
	regiao_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	regiao_lbl.modulate.a = 0.0
	root.add_child(regiao_lbl)

	# dia, hora, estação e clima ficam embaixo do minimapa, na largura dele (duas linhas, letra pequena)
	clock_lbl = _label(10, Color(0.95, 0.88, 0.7))
	clock_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock_lbl.offset_left = -8 - MINIMAP
	clock_lbl.offset_right = -8
	clock_lbl.offset_top = 8 + MINIMAP + 2
	clock_lbl.offset_bottom = 8 + MINIMAP + 30
	clock_lbl.clip_text = true
	clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(clock_lbl)
	quests = QuestsHud.new()
	quests.player = player
	quests.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quests.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	quests.offset_left = -214
	quests.offset_right = -8
	quests.offset_top = 8 + MINIMAP + 33  # logo abaixo do relógio, sem encostar
	root.add_child(quests)

	skill_panel = SkillPanel.new()
	skill_panel.player = player
	skill_panel.position = Vector2(8, 96)
	skill_panel.size = Vector2(200, 84)
	skill_panel.visible = false  # os níveis ficam só no menu
	root.add_child(skill_panel)

	# barra de magias e poções (teclas 1-6 / Numpad, Q e E; também tocável)
	spellbar = SpellBar.new()
	spellbar.player = player
	var sb_tam := Vector2(SpellBar.METADE * 2.0, SpellBar.SZ * 2.0 + SpellBar.GAP)
	spellbar.position = Vector2.ZERO
	spellbar.size = sb_tam
	spellbar_sv = SubViewport.new()
	spellbar_sv.transparent_bg = true
	spellbar_sv.disable_3d = true
	spellbar_sv.gui_disable_input = true
	spellbar_sv.size = Vector2i(sb_tam * 2.0)
	spellbar_sv.size_2d_override = Vector2i(sb_tam)
	spellbar_sv.size_2d_override_stretch = true
	spellbar_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	spellbar_sv.add_child(spellbar)
	root.add_child(spellbar_sv)
	spellbar_view = TextureRect.new()
	spellbar_view.texture = spellbar_sv.get_texture()
	spellbar_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spellbar_view.stretch_mode = TextureRect.STRETCH_SCALE
	spellbar_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spellbar_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spellbar_view.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	spellbar_view.offset_left = -SpellBar.METADE
	spellbar_view.offset_right = SpellBar.METADE
	spellbar_view.offset_top = -(SpellBar.SZ * 2.0 + SpellBar.GAP + 10.0)
	spellbar_view.offset_bottom = -10
	spellbar.holder = spellbar_view
	root.add_child(spellbar_view)

	Registro.limpar()
	# diz qual versão está rodando (o app atualiza sozinho e reinicia: assim dá para conferir)
	var versoes = JSON.parse_string(FileAccess.get_file_as_string("res://app/changelog.json" if FileAccess.file_exists("res://app/changelog.json") else "res://web/changelog.json"))
	if versoes is Array and not versoes.is_empty():
		Registro.add("aviso", "Versão %s: %s" % [versoes[0].get("versao", "?"), versoes[0].get("titulo", "")])
	chat = preload("res://scripts/ui/chat_box.gd").new()
	# sem botões: Enter escreve; no celular basta tocar no quadro
	chat.tocado.connect(func():
		if mobile:
			_open_chat())
	root.add_child(chat)
	medidor = preload("res://scripts/ui/medidor_painel.gd").new()
	medidor.alternar.connect(func(aberto: bool):
		Settings.medidor_aberto = aberto
		Settings.save())
	medidor.abrir(Settings.medidor_aberto)
	root.add_child(medidor)

	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Escreva e aperte Enter"
	chat_input.max_length = 120
	chat_input.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	chat_input.offset_left = -220
	chat_input.offset_right = 220
	chat_input.offset_top = -104
	chat_input.offset_bottom = -66
	chat_input.visible = false
	chat_input.text_submitted.connect(_on_submit)
	root.add_child(chat_input)

	_set_mobile(Settings.is_mobile())
	# o cursor do controle fica acima de todas as telas
	var topo := CanvasLayer.new()
	topo.layer = 50
	add_child(topo)
	controle = preload("res://scripts/ui/controle.gd").new()
	controle.hud = self
	topo.add_child(controle)

	rotate_msg = _label(26, Color(1, 0.75, 0.4))
	rotate_msg.text = "Vire o celular\npara a horizontal"
	rotate_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotate_msg.set_anchors_preset(Control.PRESET_CENTER)
	rotate_msg.visible = false
	root.add_child(rotate_msg)


func _botao_centro(texto: String, cor: Color, dy: float, lado: float) -> RoundButton:
	var b := RoundButton.new()
	b.text = texto
	b.color = cor
	b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	b.offset_left = -lado * 0.5
	b.offset_right = lado * 0.5
	b.offset_top = dy - lado * 0.5
	b.offset_bottom = dy + lado * 0.5
	b.visible = false
	return b


func _posicionar_chat() -> void:
	var vs := get_viewport().get_visible_rect().size
	chat.borda_esquerda = mobile
	var tam := Vector2(minf(Settings.chat.x * (2.0 if mobile else 1.0), vs.x * 0.65), minf(Settings.chat.y, vs.y * 0.65))  # celular: chat com o dobro da largura
	if not mobile:
		# no computador o chat se estica até quase encostar na primeira casa de magia
		tam.x = maxf(Settings.chat.x, vs.x * 0.5 - SpellBar.METADE - 22.0)
	# no computador fica no canto; no celular encosta no leque de magias
	var esq := 8.0
	var baixo := -6.0
	if mobile:
		# no celular o chat fica no meio da tela (na direita ficava feio, em cima do leque de magias)
		esq = (vs.x - tam.x) * 0.5
	elif tam.x > vs.x * 0.5 - SpellBar.METADE - 8.0:
		tam.x = vs.x * 0.5 - SpellBar.METADE - 22.0  # nunca por cima da barra
	chat.anchor_left = 0.0
	chat.anchor_right = 0.0
	chat.anchor_top = 1.0
	chat.anchor_bottom = 1.0
	chat.offset_left = esq
	chat.offset_right = esq + tam.x
	chat.offset_bottom = baixo
	chat.offset_top = baixo - tam.y
	if medidor != null and medidor.has_method("altura"):
		var alt: float = medidor.altura()
		var largura := maxf(tam.x, 170.0) * 0.7
		if medidor.has_method("largura_minima"):
			largura = maxf(largura, float(medidor.largura_minima()))
		largura = minf(largura, vs.x - 12.0)
		var esquerda := clampf(esq + (tam.x - largura) * 0.5, 6.0, maxf(6.0, vs.x - largura - 6.0))
		medidor.anchor_left = 0.0
		medidor.anchor_right = 0.0
		medidor.anchor_top = 1.0
		medidor.anchor_bottom = 1.0
		medidor.offset_left = esquerda
		medidor.offset_right = esquerda + largura
		var base := chat.offset_top - 14.0
		var topo := base - alt
		if topo < -vs.y + 8.0:
			topo = -vs.y + 8.0
			base = topo + alt
		medidor.offset_top = topo
		medidor.offset_bottom = base


const FALAS_SOLTAS := {
	"mercador": ["Poções fresquinhas! Quem vai caçar leva duas.", "Compro couro, osso, gosma... o que a caçada der.", "Conjuntos novos na prateleira!"],
	"sacerdotisa": ["Que a luz acompanhe quem sai pelos portões.", "O templo cura, mas a prudência cura antes.", "Rezei pelos caçadores desta manhã."],
	"elfa": ["A guilda tem trabalho para quem tem coragem.", "Ouvi falar de um chefe rondando o continente.", "Quem completa missão carrega mochila maior."],
}


## De vez em quando alguém por perto solta uma frase: balão sobre a cabeça e linha no chat.
func _falar_npc() -> void:
	var perto := []
	for n in get_tree().get_nodes_in_group("npcs"):
		if not n.visible or Rules.gdist(player.global_position, n.global_position) > 12.0:
			continue
		var f: Array = n.falas if not n.falas.is_empty() else FALAS_SOLTAS.get(n.role, [])
		if not f.is_empty():
			perto.append([n, f])
	if perto.is_empty():
		return
	var quem: Array = perto[randi() % perto.size()]
	var n: Npc = quem[0]
	var lista: Array = quem[1]
	var i := (int(_npc_fala_i.get(n.display_name, randi() % lista.size())) + 1) % lista.size()
	_npc_fala_i[n.display_name] = i
	n.fala = str(lista[i])
	n.fala_ate = Time.get_ticks_msec() + 6000
	Registro.add("npc", "%s: %s" % [n.display_name, lista[i]])


## Esquiva, reanimação, aviso de caído e nome da região.
func _tick_extras(delta: float) -> void:
	if run_btn.active != player.run_toggle:
		run_btn.active = player.run_toggle
		run_btn.queue_redraw()
	var rt := "Voltar" if player.ret_t <= 0.0 else "%d s..." % int(ceil(player.ret_t))
	if ret_btn.text != rt:
		ret_btn.text = rt
	var caiu := player.caido_t > 0.0
	desistir_btn.visible = caiu
	caido_lbl.visible = caiu
	if caiu:
		caido_lbl.text = "Você caiu · %d s para ser reanimado%s" % [int(ceil(player.caido_t)), "" if mobile else "  (R desiste)"]
	var pode := player.rev_alvo != null and not player.dead
	rev_btn.visible = pode
	if pode:
		var falta := Player.REVIVER_TEMPO - player.rev_prog
		var txt := "Reanimar" if player.rev_prog <= 0.0 else "Reanimar\n%.1f s" % falta
		if not mobile and player.rev_prog <= 0.0:
			txt = "Reanimar\nsegure F"
		if rev_btn.text != txt:
			rev_btn.text = txt
			rev_btn.queue_redraw()
	else:
		_rev_idx = -99
		player.rev_segura = false
	var livre := player.esq_cd <= 0.0 and not player.dead
	if esq_btn.enabled != livre:
		esq_btn.enabled = livre
		esq_btn.queue_redraw()
	if not regiao_fn.is_valid():
		return
	_regiao_t -= delta
	if _regiao_t > 0.0:
		return
	_regiao_t = 0.6
	var r: String = regiao_fn.call(player.global_position)
	# só anuncia depois de duas leituras iguais (não pisca na divisa)
	if r != "" and r == _regiao_vista and r != _regiao:
		_regiao = r
		regiao_lbl.text = r
		var tw := create_tween()
		tw.tween_property(regiao_lbl, "modulate:a", 1.0, 0.5)
		tw.tween_interval(2.2)
		tw.tween_property(regiao_lbl, "modulate:a", 0.0, 1.0)
	_regiao_vista = r


const FomeMedidor := preload("res://scripts/ui/fome_medidor.gd")
var fome: Control
var sede: Control
var grupo_painel: Node


## No celular as caixinhas ficam em cima do leque de magias; no PC, no canto de baixo.
func _ajustar_fome() -> void:
	if fome == null:
		return
	var baixo := -316.0 if mobile else -14.0
	var lado := FomeMedidor.LADO
	fome.offset_right = -10.0
	fome.offset_left = -10.0 - lado
	fome.offset_bottom = baixo
	fome.offset_top = baixo - lado
	sede.offset_right = -10.0 - lado - 4.0
	sede.offset_left = -10.0 - lado * 2.0 - 4.0
	sede.offset_bottom = baixo
	sede.offset_top = baixo - lado


## Troca os controles: celular = joystick, correr e leque de magias; PC = só a barra (teclado).
func _set_mobile(on: bool) -> void:
	mobile = on
	_ajustar_fome()
	if bars != null:
		bars.scale = Vector2.ONE * (0.75 * (1.15 if on else 1.0))  # celular: avatar com vida e mana 15% maior
	joystick.visible = on
	run_btn.visible = on
	esq_btn.visible = on
	wheel.visible = on
	spellbar_view.visible = not on
	if troca_btn:
		troca_btn.text = "Trocar" if on else "Trocar\nG"
		troca_btn.queue_redraw()


# ------------------------------------------------------------ toque e mouse
func _input(ev: InputEvent) -> void:
	if player == null:
		return
	# com o menu ou uma conversa aberta, os toques são dos botões deles (os botões de magia
	# ficam por baixo e roubavam o toque, ex.: a casa 8 da barra no menu de magias)
	if (game_menu and game_menu.visible) or NpcDialog.talking:
		return
	var st := ev as InputEventScreenTouch
	if st and not mobile:
		_set_mobile(true)  # tocou na tela: é celular/tablet
	if st:
		if st.pressed:
			if _start(st.position, st.index):
				get_viewport().set_input_as_handled()
		elif st.index == _rev_idx:
			_soltar_reanimar()
			get_viewport().set_input_as_handled()
		elif _hold.has(st.index):
			_hold.erase(st.index)
			get_viewport().set_input_as_handled()
		elif st.index == _joy_idx:
			_release_joy()
			get_viewport().set_input_as_handled()
		return
	var sd := ev as InputEventScreenDrag
	if sd:
		if sd.index == _joy_idx:
			_move_joy(sd.position)
			get_viewport().set_input_as_handled()
		return
	var mb := ev as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.device == EMU:
			if mb.pressed and _over_controls(mb.position):
				get_viewport().set_input_as_handled()
			return
		if mb.pressed and _start(mb.position, MOUSE_JOY):
			get_viewport().set_input_as_handled()
		elif not mb.pressed and _rev_idx == MOUSE_JOY:
			_soltar_reanimar()
		elif not mb.pressed and _hold.has(MOUSE_JOY):
			_hold.erase(MOUSE_JOY)
		elif not mb.pressed and _joy_idx == MOUSE_JOY:
			_release_joy()
			get_viewport().set_input_as_handled()
		return
	var mm := ev as InputEventMouseMotion
	if mm:
		if mm.device == EMU and _joy_idx >= 0:
			get_viewport().set_input_as_handled()
		elif mm.device != EMU and _joy_idx == MOUSE_JOY:
			_move_joy(mm.position)
			get_viewport().set_input_as_handled()


## Casa da barra com magia liberada? (casas vazias ou bloqueadas nem aparecem)
static func slot_ready(pl: Player, i: int) -> bool:
	return pl != null and i >= 0 and i < pl.bar.size() and str(pl.bar[i]) != "" and pl.spell_unlocked(str(pl.bar[i]))


func _soltar_reanimar() -> void:
	_rev_idx = -99
	player.rev_segura = false


func _over_controls(pos: Vector2) -> bool:
	if chat != null and chat.hit(pos):
		return true
	if (rev_btn.visible and rev_btn.hit(pos)) or (desistir_btn.visible and desistir_btn.hit(pos)):
		return true
	if troca_btn and troca_btn.visible and troca_btn.hit(pos):
		return true
	if mobile and esq_btn.hit(pos):
		return true
	if not mobile:
		return spellbar.slot_at(pos) >= 0
	return joystick.hit(pos) or run_btn.hit(pos) or wheel.slot_at(pos) >= 0


## Botões de magia segurados (toque/mouse -> casa): relança sempre que a recarga zera.
var _hold := {}


func _start(pos: Vector2, idx: int) -> bool:
	if rev_btn.visible and rev_btn.hit(pos):
		_rev_idx = idx
		player.rev_segura = true
		return true
	if desistir_btn.visible and desistir_btn.hit(pos):
		player.desistir()
		return true
	if troca_btn and troca_btn.visible and troca_btn.hit(pos):
		troca_btn.flash()
		if troca_painel:
			troca_painel.pedir()
		return true
	if mobile and esq_btn.hit(pos):
		esq_btn.flash()
		player.esquivar()
		return true
	var si := wheel.slot_at(pos) if mobile else spellbar.slot_at(pos)
	if si >= 0 and mobile:
		# leque do celular: botões 0 a 7 são magias; 8 e 9 são as poções
		wheel.flash(si)
		if si == 8:
			player.use_pot("hp")
		elif si == 9:
			player.use_pot("mp")
		else:
			player.cast_slot(si)
			_hold[idx] = si
		return true
	if si >= 0:
		if si >= SpellBar.FILA2:
			# fileira de cima: casas 9 a 16 da barra
			player.cast_slot(si - SpellBar.FILA2 + SpellBar.N)
			_hold[idx] = si - SpellBar.FILA2 + SpellBar.N
		elif si < SpellBar.N:
			player.cast_slot(si)
			_hold[idx] = si
		elif si == SpellBar.N:
			player.use_pot("hp")
		else:
			player.use_pot("mp")
		return true
	if not mobile:
		return false
	if run_btn.hit(pos):
		player.run_toggle = not player.run_toggle
		run_btn.active = player.run_toggle
		run_btn.queue_redraw()
		return true
	if joystick.hit(pos) and _joy_idx == -1:
		_joy_idx = idx
		_move_joy(pos)
		return true
	return false


func _move_joy(pos: Vector2) -> void:
	player.joy = joystick.set_point(pos)
	player.target = null


func _release_joy() -> void:
	_joy_idx = -1
	joystick.reset()
	player.joy = Vector2.ZERO


func _process(_d: float) -> void:
	var t0 := Prof.t()
	_process_hud(_d)
	Prof.add("hud", t0)


func _process_hud(_d: float) -> void:
	if player == null:
		return
	_tick_extras(_d)
	if chat != null:
		chat.bloqueado = (game_menu != null and game_menu.visible) or (panel != null and panel.panel != null and panel.panel.visible)
	_npc_fala_t -= _d
	if _npc_fala_t <= 0.0:
		_npc_fala_t = randf_range(11.0, 20.0)
		_falar_npc()
	_posicionar_chat()
	# magias seguradas (dedo/mouse em cima do botão, ou teclas 1-8)
	if (game_menu and game_menu.visible) or NpcDialog.talking:
		_hold.clear()
	var held := _hold.values()
	if not mobile:
		for k in 10:
			var tecla := KEY_1 + k if k < 9 else KEY_0
			if Input.is_physical_key_pressed(tecla) and not (game_menu and game_menu.visible):
				held.append(k + (Player.POR_FILEIRA if Input.is_physical_key_pressed(KEY_ALT) else 0))
	for si in held:
		var sid: String = str(player.bar[si]) if si < player.bar.size() else ""
		if sid != "" and float(player.cds.get(sid, 0.0)) <= 0.0 and player._action_time <= 0.0 and player.spell_unlocked(sid) and player.mp >= float(Spells.get_spell(sid, player.classe).get("mana", 0)):
			player.cast_slot(si)
			if mobile:
				wheel.flash(si)
	var online := ("%d online%s" % [net.online_count, " · anfitrião" if net.is_host else ""]) if net.enabled else ""
	if Engine.get_process_frames() % 30 == 0:
		clock_lbl.text = ("Noite  " if DayNight.is_night_now() else "Dia  ") + DayNight.clock_text() + ("  ·  %s
%s" % [WorldTime.nome_estacao(), Weather.NOMES[Weather.inst.estado]] if Weather.inst != null else "")
	bars.hp = player.hp / player.max_hp
	bars.mp = player.mp / player.max_mp
	bars.hp_txt = "%d / %d" % [int(ceil(player.hp)), int(player.max_hp)]
	bars.mp_txt = "%d / %d" % [int(player.mp), int(player.max_mp)]
	bars.sh = player.shield_hp / maxf(1.0, player.shield_max) if player.shield_hp > 0.0 else 0.0
	bars.sh_col = player.shield_col
	bars.sh_txt = str(int(ceil(player.shield_hp)))
	bars.title = "%s · nível %d" % [player.display_name if player.display_name != "" else MageClass.info(player.classe).nome, player.level]
	var a := Rules.xp_to_reach(player.level)
	var b := Rules.xp_to_reach(player.level + 1)
	bars.xp = float(player.xp - a) / float(maxi(1, b - a))
	bars.gold = player.gold
	# a linha de status é curta (o registro completo fica na aba Diagnóstico do menu)
	var stt: String = net.status
	# sem conexão, mostra o motivo mais por extenso
	var limite := 30 if net.net_ready or not net.enabled else 70
	if stt.length() > limite:
		stt = stt.substr(0, limite - 1) + "…"
	bars.sub = "%s %s" % [stt, online]
	bars.fps = int(Engine.get_frames_per_second())
	var inv: Array = []
	for sm in player.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			var lk: Dictionary = Summon.LOOK[sm.els[0]]
			inv.append([lk.under, sm.hp / maxf(1.0, sm.max_hp), lk.hair, sm])
	bars.invoc = inv
	bars.update_summons()
	var membros: Array = []
	if player.grupo != "":
		for rp in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(rp) and str(rp.grupo) == str(player.grupo):
				membros.append({"p": rp, "nome": str(rp.display_name).get_slice(" · caído", 0), "nivel": int(rp.level), "hp": float(rp.hp_pct) / 100.0, "mp": float(rp.mp_pct) / 100.0})
	bars.update_grupo(membros)
	bars.update_avatar(player)
	CombatText.step(get_process_delta_time())
	names.foe = player.foe
	names.player = player
	# barra, retrato e magias são desenhos caros: 12 vezes por segundo bastam (os nomes sobre as
	# cabeças seguem a câmera e continuam a cada quadro)
	_ui_t -= _d
	var redesenhar := _ui_t <= 0.0
	if redesenhar:
		_ui_t = 1.0 / 12.0
		quests.atualizar()
		var alvo: Vector2 = quests.alvo()
		if minimap != null:
			minimap.alvo = alvo
		if _mapa_g != null and _mapa_g.get_child_count() > 0:
			_mapa_g.get_child(0).alvo = alvo
		if spellbar_view.is_visible_in_tree():
			spellbar.queue_redraw()
			spellbar_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
		if skill_panel.visible:
			skill_panel.queue_redraw()
		bars.queue_redraw()
	if mobile:
		# poções em cima dos botões de magia
		var wr := wheel.get_global_rect()
		# poções no canto direito da tela (antes ficavam no meio do leque)
		wheel.pot_pos = [wr.position + Vector2(238, 112), wr.position + Vector2(238, 170)]
		if redesenhar or not wheel._flash.is_empty():
			wheel.queue_redraw()
	var vs := get_viewport().get_visible_rect().size
	rotate_msg.visible = vs.y > vs.x * 1.1
	names.queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_R and not chat_input.visible and player != null and player.caido_t > 0.0:
		player.desistir()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and not chat_input.visible:
		_open_chat()
		get_viewport().set_input_as_handled()
	# Alt + M: minimiza o jogo (só no computador)
	if k and k.pressed and not k.echo and k.alt_pressed and k.physical_keycode == KEY_M and not OS.has_feature("web") and not OS.has_feature("mobile"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		get_viewport().set_input_as_handled()
		return
	if k and k.pressed and not k.echo and not chat_input.visible and not NpcDialog.talking and get_viewport().gui_get_focus_owner() == null:
		if k.physical_keycode == KEY_M:
			mapa_grande()
			get_viewport().set_input_as_handled()
		elif k.physical_keycode == KEY_ESCAPE and _mapa_g != null:
			mapa_grande()
			get_viewport().set_input_as_handled()
		elif k.physical_keycode == KEY_P and game_menu:
			if game_menu.visible and game_menu._cur == 0:
				game_menu.toggle()
			else:
				if not game_menu.visible:
					game_menu.toggle()
				game_menu._show(0)
			get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_J and not chat_input.visible and not NpcDialog.talking and grupo_painel:
		grupo_painel.toggle()
		get_viewport().set_input_as_handled()
	if k and k.pressed and not k.echo and k.physical_keycode == KEY_G and not chat_input.visible and not NpcDialog.talking and not (game_menu and game_menu.visible):
		if troca_btn and troca_btn.visible and troca_painel:
			troca_painel.pedir()
			get_viewport().set_input_as_handled()


func _toggle_panel() -> void:
	if panel:
		panel.toggle()


func _open_chat() -> void:
	# o campo aparece junto do chat, logo acima dele
	var r := chat.get_global_rect()
	var vs := get_viewport().get_visible_rect().size
	var larg := maxf(r.size.x, 300.0)
	chat_input.anchor_left = 0.0
	chat_input.anchor_right = 0.0
	chat_input.anchor_top = 0.0
	chat_input.anchor_bottom = 0.0
	chat_input.position = Vector2(clampf(r.position.x, 4.0, vs.x - larg - 4.0), r.position.y - 38.0)
	chat_input.size = Vector2(larg, 34.0)
	chat_input.visible = true
	chat_input.grab_focus()


func _on_submit(text: String) -> void:
	text = text.strip_edges()
	if GameMaster.tentar(text, player):
		text = ""  # comando do Game Master: não vai para o chat
	elif text.to_lower() == "explosaodeki" and not GameMaster.ativo():
		player.explosao_de_ki()  # TEMPORÁRIO (testes): remover depois
		text = ""
	if text != "":
		net.say(text)
	chat_input.text = ""
	chat_input.release_focus()
	chat_input.visible = false


func _on_chat(who: String, text: String) -> void:
	# a fala aparece também em cima da cabeça de quem falou, por 15 segundos
	for a in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
		var nm := str(a.display_name).get_slice(" · ", 0)
		if nm == who:
			a.fala = text
			a.fala_ate = Time.get_ticks_msec() + 15000
	Registro.add("jogador", "%s: %s" % [who, text])


func _fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## Joystick virtual: base redonda e "pino" que segue o dedo.
class Joystick:
	extends Control
	const R := 62.0
	var knob := Vector2.ZERO

	func center() -> Vector2:
		return get_global_rect().get_center()

	func hit(pos: Vector2) -> bool:
		return pos.distance_to(center()) < R * 1.6

	func set_point(pos: Vector2) -> Vector2:
		knob = (pos - center()).limit_length(R)
		queue_redraw()
		return knob / R

	func reset() -> void:
		knob = Vector2.ZERO
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		ElemArt.circle(self, c, R, Color(0, 0, 0, 0.35))
		ElemArt.arc(self, c, R, 0, TAU, 48, Color(0.85, 0.7, 0.45, 0.5), 2.5)
		for a in 4:
			var d := Vector2.RIGHT.rotated(a * PI / 2) * (R - 10)
			ElemArt.circle(self, c + d, 3, Color(0.85, 0.7, 0.45, 0.4))
		ElemArt.circle(self, c + knob, 26, Color(0.55, 0.42, 0.28, 0.85))
		ElemArt.arc(self, c + knob, 26, 0, TAU, 32, Color(1, 0.85, 0.55, 0.8), 2.0)


## Botão redondo de ação.
class RoundButton:
	extends Control
	var text := ""
	var color := Color.RED
	var active := false
	var enabled := true
	var fonte := 14
	var _flash := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func hit(pos: Vector2) -> bool:
		var r := get_global_rect()
		return pos.distance_to(r.get_center()) < r.size.x * 0.55

	func flash() -> void:
		_flash = 1.0

	func _process(delta: float) -> void:
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 4.0)
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		var col := color if enabled else color.darkened(0.6)
		if active:
			col = col.lightened(0.35)
		ElemArt.circle(self, c, r, Color(0, 0, 0, 0.45))
		ElemArt.circle(self, c, r - 4, col.lerp(Color(1, 0.9, 0.6), _flash * 0.6))
		ElemArt.arc(self, c, r - 2, 0, TAU, 48, Color(0.95, 0.8, 0.5, 0.9), 3.0)
		var font := ThemeDB.fallback_font
		var lines := text.split("\n")
		for i in lines.size():
			var w := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x
			var y := c.y + fonte * 0.36 + (i - (lines.size() - 1) * 0.5) * (fonte + 2)
			draw_string_outline(font, Vector2(c.x - w * 0.5, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte, 4, Color.BLACK)
			draw_string(font, Vector2(c.x - w * 0.5, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fonte, Color(1, 0.95, 0.85))


## Celular: magias em leque em volta do botão principal (casa 1), poções no alto do leque.
class SpellWheel:
	extends Control
	var player: Player
	var _flash := {}
	const M := Vector2(262, 262)
	## Tamanho do leque (1 = o antigo).
	const K := 0.76
	## As poções ficam à esquerda, acima do joystick (posição na tela, preenchida pelo HUD).
	var pot_pos := [Vector2.ZERO, Vector2.ZERO]
	## Jogando com controle: cada botão mostra a tecla dele.
	var controle := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Centro e raio de cada botão: 0 = principal; 1-4 anel de dentro; 5-7 anel de fora; 8/9 poções.
	func _btn(i: int) -> Array:
		if i == 0:
			return [M, 50.0 * K]
		if i <= 4:
			return [M + Vector2.RIGHT.rotated(deg_to_rad(180 + (i - 1) * 30)) * 112 * K, 25.0 * K]
		if i <= 7:
			return [M + Vector2.RIGHT.rotated(deg_to_rad(190 + (i - 5) * 35)) * 196 * K, 25.0 * K]
		return [pot_pos[i - 8] - get_global_rect().position, 24.0 * K * 1.15]  # botões das poções 15% maiores

	func slot_at(pos: Vector2) -> int:
		if not visible:
			return -1
		var lp := pos - get_global_rect().position
		for i in 10:
			if i < 8 and not Hud.slot_ready(player, i):
				continue
			var b := _btn(i)
			if lp.distance_to(b[0]) <= float(b[1]) + 6:
				return i
		return -1

	func flash(i: int) -> void:
		_flash[i] = 1.0

	func _process(d: float) -> void:
		for k in _flash.keys():
			_flash[k] = float(_flash[k]) - d * 4.0
			if _flash[k] <= 0.0:
				_flash.erase(k)

	func _draw() -> void:
		if player == null:
			return
		var font := ThemeDB.fallback_font
		for i in 10:
			if i < 8 and not Hud.slot_ready(player, i):
				continue
			var b := _btn(i)
			var c: Vector2 = b[0]
			var r: float = b[1]
			var label := ""
			var sid := ""
			var col := Color(0.4, 0.35, 0.3)
			var dim := 0.0
			var cdf := 0.0
			if i < 8:
				var s := player.bar_spell(i)
				if not s.is_empty():
					col = s.color
					label = s.curto
					var id := str(player.bar[i])
					sid = id
					if not player.spell_unlocked(id):
						dim = 0.4
					else:
						var cd := float(player.cds.get(id, 0.0))
						if cd > 0.0:
							cdf = cd / float(s.cd)
						elif player.mp < float(s.mana):
							dim = 0.45
			else:
				var hpk := i == 8
				col = Color(0.85, 0.15, 0.12) if hpk else Color(0.2, 0.35, 0.95)
				label = str(player.hp_pot if hpk else player.mp_pot)
			ElemArt.circle(self, c, r + 3, Color(0, 0, 0, 0.5))
			if sid != "":
				SpellTree.icon_round(self, c, r, sid, player.classe, player.spell_unlocked(sid), Time.get_ticks_msec() / 1000.0)
				if _flash.has(i):
					ElemArt.circle(self, c, r, Color(1, 0.9, 0.6, float(_flash[i]) * 0.4))
			else:
				ElemArt.circle(self, c, r, col.darkened(0.55).lerp(Color(1, 0.9, 0.6), float(_flash.get(i, 0.0)) * 0.5))
				ElemArt.circle(self, c, r * 0.45, col)
				ElemArt.circle(self, c, r * 0.18, Color(1, 1, 0.92))
			if cdf > 0.0:
				ElemArt.arc(self, c, r * 0.75, -PI / 2, -PI / 2 + TAU * cdf, 32, Color(0, 0, 0, 0.7), r * 0.5)
			if dim > 0.0:
				ElemArt.circle(self, c, r, Color(0, 0, 0, dim))
			ElemArt.arc(self, c, r, 0, TAU, 40, Color(0.95, 0.8, 0.5, 0.9) if i == 0 else Color(col.lightened(0.3), 0.8), 3.0 if i == 0 else 2.0)
			if sid != "" and player.combo_vale(sid):
				var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
				ElemArt.arc(self, c, r + 5.0, 0, TAU, 40, Color(1.0, 0.85, 0.2, 0.55 + 0.45 * puls), 4.0)
			var fs := 12 if i == 0 else 9
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var ly := c.y + (r * 0.5 + 4 if i == 0 else r + 12)
			if i >= 8:
				ly = c.y + 4
			draw_string_outline(font, Vector2(c.x - w * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
			draw_string(font, Vector2(c.x - w * 0.5, ly), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.95, 0.85))
			if controle:
				var t: String = preload("res://scripts/ui/controle.gd").ROTULOS[i]
				var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var at := c + Vector2(r * 0.72, -r * 0.72)
				draw_rect(Rect2(at - Vector2(tw * 0.5 + 4, 8), Vector2(tw + 8, 16)), Color(0.05, 0.04, 0.03, 0.92))
				draw_rect(Rect2(at - Vector2(tw * 0.5 + 4, 8), Vector2(tw + 8, 16)), Color(1.0, 0.82, 0.4), false, 1.0)
				draw_string(font, at + Vector2(-tw * 0.5, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.95, 0.8))


## Barra de atalhos: 6 magias + 2 poções. Mostra recarga, nível bloqueado e falta de mana.
class SpellBar:
	extends Control
	const SZ := 31.0
	const GAP := 4.0
	## Casas de magia da fileira de baixo (depois delas, as 2 poções).
	const N := 12
	## Os números das casas da fileira de cima começam aqui (casa da barra = número - FILA2 + N).
	const FILA2 := 14
	## Meia largura da barra (da fileira de baixo com as poções).
	const METADE := ((N + 2) * (SZ + GAP) + 10.0) * 0.5
	var player: Player
	## Onde a barra aparece na tela (ela mesma é desenhada numa textura).
	var holder: Control

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Casa da barra do jogador de um número de casa (-1 = poção).
	func _casa(i: int) -> int:
		if i < N:
			return i
		return i - FILA2 + N if i >= FILA2 else -1

	func _rect(i: int) -> Rect2:
		var fila2 := i >= FILA2
		var col := (i - FILA2) if fila2 else i
		var x := col * (SZ + GAP) + (10.0 if (i >= N and not fila2) else 0.0)
		return Rect2(Vector2(x, 0.0 if fila2 else SZ + GAP), Vector2(SZ, SZ))

	func slot_at(pos: Vector2) -> int:
		if holder == null or not holder.is_visible_in_tree():
			return -1
		var lp := pos - holder.get_global_rect().position
		for i in FILA2 + N:
			if i < FILA2 and i >= N + 2:
				continue
			var c := _casa(i)
			if c >= 0 and not Hud.slot_ready(player, c):
				continue
			if _rect(i).has_point(lp):
				return i
		return -1

	func _draw() -> void:
		if player == null:
			return
		var font := ThemeDB.fallback_font
		var n := N
		for i in FILA2 + N:
			if i >= n + 2 and i < FILA2:
				continue
			var cb := _casa(i)
			if cb >= 0 and not Hud.slot_ready(player, cb):
				continue
			var r := _rect(i)
			draw_rect(r, Color(0.06, 0.05, 0.04, 0.88))
			var c := r.get_center() + Vector2(0, -5)
			var key := ""
			var label := ""
			if cb >= 0:
				var s: Dictionary = player.bar_spell(cb)
				key = str(cb + 1) if cb < N else "A%d" % (cb - N + 1)
				if s.is_empty():
					label = "vazio"
				else:
					var bid := str(player.bar[cb])
					SpellTree.icon(self, Rect2(r.position + Vector2(3, 2), Vector2(SZ - 6, SZ - 6)), bid, player.classe, player.spell_unlocked(bid), Time.get_ticks_msec() / 1000.0)
					label = s.curto
				var cd := float(player.cds.get(str(player.bar[cb]) if cb < player.bar.size() else "", 0.0))
				if s.is_empty():
					pass
				elif not player.spell_unlocked(str(player.bar[cb])):
					draw_rect(r, Color(0, 0, 0, 0.35))
				elif cd > 0.0:
					var f := cd / float(s.cd)
					draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - f)), Vector2(r.size.x, r.size.y * f)), Color(0, 0, 0, 0.65))
				elif player.mp < float(s.mana):
					draw_rect(r, Color(0, 0, 0.15, 0.5))
			else:
				var hpk := i == n
				var col2 := Color(0.85, 0.15, 0.12) if hpk else Color(0.2, 0.35, 0.95)
				draw_rect(Rect2(c + Vector2(-3, -12), Vector2(6, 6)), Color(0.6, 0.45, 0.3))
				ElemArt.circle(self, c + Vector2(0, 2), 9, col2)
				ElemArt.circle(self, c + Vector2(-3, -1), 3, Color(1, 1, 1, 0.5))
				key = "Q" if hpk else "E"
				label = str(player.hp_pot if hpk else player.mp_pot)
			draw_rect(r, Color(0.6, 0.46, 0.27), false, 1.5)
			if cb >= 0 and cb < player.bar.size() and player.combo_vale(str(player.bar[cb])):
				var puls := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
				draw_rect(r.grow(2.0), Color(1.0, 0.85, 0.2, 0.55 + 0.45 * puls), false, 3.0)
			draw_string_outline(font, r.position + Vector2(3, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
			draw_string(font, r.position + Vector2(3, 11), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.9, 0.6))
			# as magias da barra mostram só a imagem; só as poções mostram a quantidade
			if cb < 0:
				var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				draw_string_outline(font, Vector2(r.get_center().x - lw * 0.5, r.end.y - 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
				draw_string(font, Vector2(r.get_center().x - lw * 0.5, r.end.y - 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.9, 0.82))


## Habilidades (Magia, Defesa) com nível e barra de progresso. K esconde/mostra.
class SkillPanel:
	extends Control
	var player: Player

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if player == null:
			return
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.03, 0.7))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.38, 0.22, 0.8), false, 1.0)
		var y := 15.0
		for k in player.skills:
			var sk: Array = player.skills[k]
			var f := clampf(float(sk[1]) / float(Rules.skill_need(k, int(sk[0]))), 0, 1)
			draw_string_outline(font, Vector2(8, y), Rules.skill_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
			draw_string(font, Vector2(8, y), Rules.skill_name(k), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.92, 0.88, 0.8))
			draw_string_outline(font, Vector2(70, y), str(sk[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
			draw_string(font, Vector2(70, y), str(sk[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.82, 0.3))
			draw_rect(Rect2(98, y - 8, 94, 5), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(99, y - 7, 92 * f, 3), Color(1, 0.65, 0.2))
			y += 19.0


## Retrato + barras de vida e mana.
class StatusBars:
	extends Control
	var portrait: Texture2D
	var fps := 0
	## Invocações vivas: [cor, vida (0-1), cor do detalhe]. Vazio = nada é desenhado.
	var invoc: Array = []
	## Avatares das invocações: um por invocação viva, com o corpo dela se mexendo.
	var _inv_av: Array = []
	var _enquadre := {}
	const INV_LADO := 44.0
	## Membros do grupo: [{p, nome, hp, mp}] — avatar com os equipamentos, nome e nível em cima, vida e mana ao lado.
	var grupo: Array = []
	var _gr_cx: Array = []
	var _gr_key: Array = []
	const GR_LADO := 44.0

	func _gr_topo() -> float:
		return 88.0 + (INV_LADO + 10.0 if invoc.size() > 0 else 0.0) + 14.0

	func update_grupo(lista: Array) -> void:
		grupo = lista
		while _gr_cx.size() < grupo.size():
			var cx := Control.new()
			cx.size = Vector2(GR_LADO - 4, GR_LADO - 4)
			cx.clip_contents = true
			cx.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(cx)
			_gr_cx.append(cx)
			_gr_key.append("")
		for i in _gr_cx.size():
			var cx: Control = _gr_cx[i]
			cx.visible = i < grupo.size()
			if not cx.visible:
				continue
			cx.position = Vector2(4.0, _gr_topo() + 12.0 + i * (GR_LADO + 18.0) + 2.0)
			var p = grupo[i].p
			if not is_instance_valid(p) or p.visual == null or p.visual.body_item == null or p.visual.body_item.sprite_frames == null:
				continue
			var key := str(p.equipment.to_ids()) + str(p.visual.corpo_atual().get_instance_id())
			if key == _gr_key[i]:
				continue
			_gr_key[i] = key
			for ch in cx.get_children():
				ch.queue_free()
			var sf: SpriteFrames = p.visual.corpo_atual().sprite_frames
			if not sf.has_animation("idle_S"):
				continue
			_sprite_em(cx, sf, Color.WHITE)
			var ordem := [EquipSlot.Slot.CAPE, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET, EquipSlot.Slot.CHEST, EquipSlot.Slot.HANDS,
				EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.HEAD, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND]
			for s in ordem:
				var it = p.equipment.get_item(s)
				if it == null:
					continue
				var c := EquipLayer.camada(it, p.visual.com_escudo())
				if c.is_empty():
					continue
				for par in [["", c[1]], ["_ac", c[2]]]:
					var li := Actor.sprite_body(str(c[0]), par[0])
					if li == null or not li.sprite_frames.has_animation("idle_S"):
						continue
					_sprite_em(cx, li.sprite_frames, par[1])

	func _sprite_em(pai: Control, sf: SpriteFrames, col: Color) -> void:
		var sp := AnimatedSprite2D.new()
		sp.sprite_frames = sf
		sp.animation = "idle_S"
		sp.frame = 0
		sp.modulate = col
		var th := (sf.get_frame_texture("idle_S", 0) as Texture2D).get_size().y
		var sc := 0.78 / (th / 256.0) * (GR_LADO - 4.0) / 60.0
		sp.scale = Vector2(sc, sc)
		sp.position = Vector2((GR_LADO - 4.0) * 0.5, (GR_LADO - 4.0) * 0.5) + Vector2(0, 56.0 * 0.78 * (GR_LADO - 4.0) / 60.0)
		pai.add_child(sp)

	func update_summons() -> void:
		while _inv_av.size() < invoc.size():
			var caixa := Control.new()
			caixa.size = Vector2(INV_LADO - 4, INV_LADO - 4)
			caixa.position = Vector2(4.0 + _inv_av.size() * (INV_LADO + 4.0), 88)
			caixa.clip_contents = true
			caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sp := AnimatedSprite2D.new()
			caixa.add_child(sp)
			add_child(caixa)
			_inv_av.append(caixa)
		for i in _inv_av.size():
			var caixa: Control = _inv_av[i]
			var sp: AnimatedSprite2D = caixa.get_child(0)
			var sm = invoc[i][3] if i < invoc.size() else null
			var sf: SpriteFrames = null
			if sm != null and sm.visual != null and sm.visual.body_item != null:
				sf = sm.visual.body_item.sprite_frames
			caixa.visible = sf != null and sf.has_animation("idle_S")
			if not caixa.visible or sp.sprite_frames == sf:
				continue
			sp.sprite_frames = sf
			sp.animation = "idle_S"  # parado: o avatar não precisa de movimento
			sp.frame = 0
			var q := _quadro(sf)
			sp.scale = Vector2.ONE * q[0]
			sp.position = q[1]

	## [escala, posição] para enquadrar do peito para cima, seja qual for o tamanho do boneco.
	func _quadro(sf: SpriteFrames) -> Array:
		var chave := sf.get_instance_id()
		if not _enquadre.has(chave):
			var tex := sf.get_frame_texture("idle_S", 0)
			var tam := tex.get_size()
			# onde o boneco está dentro do quadro (o quadro costuma ser um recorte de uma folha)
			var usado := Rect2()
			var recorte := tex as AtlasTexture
			var img: Image = (recorte.atlas if recorte != null else tex).get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				if recorte != null:
					img = img.get_region(Rect2i(recorte.region))
				usado = Rect2(img.get_used_rect())
				if recorte != null:
					usado.position += recorte.margin.position
			if usado.size.x < 1.0 or usado.size.y < 1.0:
				usado = Rect2(Vector2.ZERO, tam)
			var lado := INV_LADO - 4.0
			var s := minf(lado / (usado.size.y * 0.62), lado / (usado.size.x * 0.75))
			var topo := Vector2(usado.get_center().x, usado.position.y) - tam * 0.5
			_enquadre[chave] = [s, Vector2(lado * 0.5, 2.0) - topo * s]
		return _enquadre[chave]
	## Avatar: o personagem renderizado (corpo + itens vestidos) do peito para cima.
	var _av: Control
	var _av_body: AnimatedSprite2D
	var _av_layers: Array = []
	var _av_key := ""

	func update_avatar(p: Player) -> void:
		if p == null or p.visual == null or p.visual.body_item == null or p.visual.body_item.sprite_frames == null:
			return
		var key := str(p.equipment.to_ids()) + str(p.visual.corpo_atual().get_instance_id())
		if key != _av_key:
			_av_key = key
			_build_avatar(p)
		for sp in _av_layers:
			(sp as AnimatedSprite2D).frame = _av_body.frame

	func _avatar_sprite(sf: SpriteFrames, col: Color) -> AnimatedSprite2D:
		var sp := AnimatedSprite2D.new()
		sp.sprite_frames = sf
		sp.animation = "idle_S"
		sp.modulate = col
		var th := (sf.get_frame_texture("idle_S", 0) as Texture2D).get_size().y
		var k := th / 256.0
		var sc := 0.78 / k
		sp.scale = Vector2(sc, sc)
		# enquadra do peito para cima: o ponto (128, 72) do quadro vai para o meio do retrato
		sp.position = Vector2(30, 30) + Vector2(0, 56.0 * 0.78)
		_av.add_child(sp)
		return sp

	func _build_avatar(p: Player) -> void:
		if _av == null:
			_av = Control.new()
			_av.position = Vector2(2, 2)
			_av.size = Vector2(60, 60)
			_av.clip_contents = true
			_av.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(_av)
		for ch in _av.get_children():
			ch.queue_free()
		_av_layers.clear()
		var sf := p.visual.corpo_atual().sprite_frames
		if not sf.has_animation("idle_S"):
			return
		_av_body = _avatar_sprite(sf, Color.WHITE)
		_av_body.frame = 0
		portrait = null
		var ordem := [EquipSlot.Slot.CAPE, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET, EquipSlot.Slot.CHEST, EquipSlot.Slot.HANDS,
			EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.ACCESSORIES, EquipSlot.Slot.HEAD, EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND]
		for s in ordem:
			var it := p.equipment.get_item(s)
			if it == null:
				continue
			var c := EquipLayer.camada(it, p.visual.com_escudo())
			if c.is_empty():
				continue
			var lp: String = c[0]
			for par in [["", c[1]], ["_ac", c[2]]]:
				var li := Actor.sprite_body(lp, par[0])
				if li == null or not li.sprite_frames.has_animation("idle_S"):
					continue
				var cc: Color = par[1]
				_av_layers.append(_avatar_sprite(li.sprite_frames, cc))
	var hp := 1.0
	var mp := 1.0
	var title := ""
	var sub := ""
	var xp := 0.0
	var gold := 0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	var hp_txt := ""
	var mp_txt := ""
	## escudo: fração que resta (0 = sem escudo), cor e pontos
	var sh := 0.0
	var sh_col := Color.WHITE
	var sh_txt := ""

	func _bar(pos: Vector2, w: float, v: float, col: Color, label: String) -> void:
		draw_rect(Rect2(pos, Vector2(w, 16)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(pos + Vector2(2, 2), Vector2((w - 4) * clampf(v, 0, 1), 12)), col)
		draw_rect(Rect2(pos + Vector2(2, 2), Vector2((w - 4) * clampf(v, 0, 1), 4)), col.lightened(0.3))
		draw_rect(Rect2(pos, Vector2(w, 16)), Color(0.6, 0.48, 0.3), false, 1.5)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, pos + Vector2(6, 13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
		draw_string(font, pos + Vector2(6, 13), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.95, 0.9))

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 64, 64), Color(0, 0, 0, 0.6))
		if _av:
			# fundo do avatar: luz quente de baixo, como a vitrine da ficha
			draw_rect(Rect2(2, 2, 60, 60), Color(0.08, 0.06, 0.05))
			ElemArt.circle(self, Vector2(32, 50), 30, Color(0.55, 0.35, 0.2, 0.25))
		if portrait:
			var ts := portrait.get_size()
			var side := minf(ts.x, ts.y * 0.66)
			draw_texture_rect_region(portrait, Rect2(2, 2, 60, 60), Rect2((ts.x - side) * 0.5, 0, side, side))
		draw_rect(Rect2(0, 0, 64, 64), Color(0.7, 0.55, 0.32), false, 2.0)
		var font := ThemeDB.fallback_font
		# FPS embaixo do avatar (verde bom, amarelo médio, vermelho ruim)
		var fc := Color(0.45, 1, 0.45) if fps >= 50 else (Color(1, 0.85, 0.3) if fps >= 30 else Color(1, 0.4, 0.35))
		var ft := "%d FPS" % fps
		var fw := font.get_string_size(ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string_outline(font, Vector2(32 - fw * 0.5, 78), ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
		draw_string(font, Vector2(32 - fw * 0.5, 78), ft, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, fc)
		# invocações abaixo do FPS: moldura, o boneco (nos filhos) e a vida
		for i in invoc.size():
			var ic: Color = invoc[i][0]
			var hf: float = invoc[i][1]
			var ix := 2.0 + i * (INV_LADO + 4.0)
			draw_rect(Rect2(ix, 86, INV_LADO, INV_LADO), Color(0.08, 0.06, 0.05, 0.9))
			ElemArt.circle(self, Vector2(ix + INV_LADO * 0.5, 86 + INV_LADO * 0.8), INV_LADO * 0.45, Color(ic, 0.22))
			draw_rect(Rect2(ix, 86, INV_LADO, INV_LADO), Color(0.7, 0.55, 0.32), false, 1.5)
			draw_rect(Rect2(ix, 87 + INV_LADO, INV_LADO, 5), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(ix + 1, 88 + INV_LADO, (INV_LADO - 2) * clampf(hf, 0, 1), 3), Color(0.35, 0.85, 0.3) if hf > 0.35 else Color(0.9, 0.25, 0.2))
		# membros do grupo abaixo das invocações: nome e nível em cima da foto, vida e mana ao lado
		for j in grupo.size():
			var y0 := _gr_topo() + j * (GR_LADO + 18.0)
			var nome := "%s · nv %d" % [str(grupo[j].nome), int(grupo[j].nivel)]
			draw_string_outline(font, Vector2(2, y0 + 9), nome, HORIZONTAL_ALIGNMENT_LEFT, 130, 10, 3, Color.BLACK)
			draw_string(font, Vector2(2, y0 + 9), nome, HORIZONTAL_ALIGNMENT_LEFT, 130, 10, Color(0.6, 1, 0.6))
			var fy := y0 + 12.0
			draw_rect(Rect2(2, fy, GR_LADO, GR_LADO), Color(0.08, 0.06, 0.05, 0.9))
			draw_rect(Rect2(2, fy, GR_LADO, GR_LADO), Color(0.7, 0.55, 0.32), false, 1.5)
			draw_rect(Rect2(GR_LADO + 8, fy + 4, 84, 12), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(GR_LADO + 9, fy + 5, 82 * clampf(float(grupo[j].hp), 0, 1), 10), Color(0.72, 0.08, 0.06))
			draw_rect(Rect2(GR_LADO + 8, fy + 4, 84, 12), Color(0.6, 0.48, 0.3), false, 1.0)
			draw_rect(Rect2(GR_LADO + 8, fy + 20, 84, 12), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(GR_LADO + 9, fy + 21, 82 * clampf(float(grupo[j].mp), 0, 1), 10), Color(0.12, 0.22, 0.8))
			draw_rect(Rect2(GR_LADO + 8, fy + 20, 84, 12), Color(0.6, 0.48, 0.3), false, 1.0)
		draw_string_outline(font, Vector2(72, 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(font, Vector2(72, 13), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.4, 0.95, 0.4))
		_bar(Vector2(72, 19), 190, hp, Color(0.72, 0.08, 0.06), "Vida " + hp_txt)
		if sh > 0.0:
			# barra do escudo por cima da vida, na cor do escudo, descendo com o dano
			var sp := Vector2(72, 19)
			draw_rect(Rect2(sp + Vector2(2, 2), Vector2(186 * clampf(sh, 0, 1), 12)), Color(sh_col, 0.78))
			draw_rect(Rect2(sp + Vector2(2, 2), Vector2(186 * clampf(sh, 0, 1), 3)), Color(sh_col.lightened(0.5), 0.9))
			draw_rect(Rect2(sp, Vector2(190, 16)), sh_col.lightened(0.3), false, 1.5)
			var fnt := ThemeDB.fallback_font
			draw_string_outline(fnt, sp + Vector2(6, 13), "Escudo " + sh_txt + "   Vida " + hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
			draw_string(fnt, sp + Vector2(6, 13), "Escudo " + sh_txt + "   Vida " + hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))
		_bar(Vector2(72, 39), 190, mp, Color(0.12, 0.22, 0.8), "Mana " + mp_txt)
		# experiência (barra fina dourada) e ouro
		draw_rect(Rect2(72, 58, 190, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(73, 59, 188 * clampf(xp, 0, 1), 3), Color(0.95, 0.72, 0.2))
		var gs := "%d ouro" % gold
		draw_string_outline(font, Vector2(268, 63), gs, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
		draw_string(font, Vector2(268, 63), gs, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.85, 0.35))
		draw_string_outline(font, Vector2(72, 76), sub, HORIZONTAL_ALIGNMENT_LEFT, 210, 10, 3, Color.BLACK)
		draw_string(font, Vector2(72, 76), sub, HORIZONTAL_ALIGNMENT_LEFT, 210, 10, Color(0.85, 0.78, 0.65))


## Nomes sobre as cabeças (verde para jogadores; branco para NPCs; monstros com barra de
## vida), anel no alvo selecionado e números de dano/experiência.
class NameTags:
	extends Control
	var foe: Node2D = null
	var player: Node2D = null

	## Balão de fala acima do nome (some aos poucos no último segundo).
	func _balao(font: Font, base: Vector2, texto: String, resta: int) -> void:
		var a := clampf(resta / 1000.0, 0.0, 1.0)
		var larg := 220.0
		var med := font.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, larg, 13)
		var w := minf(larg, med.x) + 16.0
		var r := Rect2(base + Vector2(-w * 0.5, -med.y - 12.0), Vector2(w, med.y + 10.0))
		draw_rect(r, Color(0.07, 0.05, 0.035, 0.86 * a))
		draw_rect(r, Color(0.75, 0.58, 0.32, 0.9 * a), false, 1.0)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-5, -2), base + Vector2(5, -2), base + Vector2(0, 5)]), Color(0.75, 0.58, 0.32, 0.9 * a))
		draw_multiline_string(font, r.position + Vector2(8, 18), texto, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 13, -1, Color(1.0, 0.95, 0.85, a))

	func _draw() -> void:
		var t0 := Prof.t()
		_draw_tags()
		Prof.add("nomes", t0)

	func _draw_tags() -> void:
		var font := ThemeDB.fallback_font
		var ct := get_viewport().get_canvas_transform()
		var zoom := ct.get_scale().x
		# anel no chão do alvo
		if foe != null and is_instance_valid(foe) and not foe.dead:
			var c: Vector2 = ct * foe.global_position
			var r := 20.0 * float(foe.info.scale) * zoom
			draw_set_transform(c, 0.0, Vector2(1, 0.5))
			ElemArt.arc(self, Vector2.ZERO, r, 0, TAU, 40, Color(1, 0.2, 0.12, 0.95), 2.5)
			ElemArt.arc(self, Vector2.ZERO, r + 3, 0, TAU, 40, Color(1, 0.4, 0.2, 0.35), 4.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for a in get_tree().get_nodes_in_group("actors"):
			var actor := a as Actor
			if actor == null or actor.display_name == "" or not actor.visible:
				continue
			if CharacterVisual.view_rect.size.x > 0.0 and not CharacterVisual.view_rect.grow(120.0).has_point(actor.global_position):
				continue  # longe da tela: nada de nome (barato, antes das contas de transformação)
			var mon := actor as Monster
			if mon != null and mon.dead:
				continue
			var h := 92.0 * (float(mon.info.scale) if mon else 1.0)
			if mon and mon.visual.body_item != null and mon.visual.body_item.has_meta("topo"):
				h = maxf(34.0, float(mon.visual.body_item.get_meta("topo")) + 6.0) * float(mon.info.scale)
				h -= mon.visual.position.y  # voando, o nome sobe junto
			var pos := actor.get_global_transform_with_canvas() * Vector2(0, -h)
			# fora da tela: nem calcula o nome
			if pos.x < -80.0 or pos.y < -40.0 or pos.x > size.x + 80.0 or pos.y > size.y + 140.0:
				continue
			var col := Color(0.92, 0.88, 0.78) if actor is Npc else Color(0.35, 0.95, 0.35)
			var fs := 8  # nomes 35% menores (eram 13)
			var txt := actor.display_name
			# outro jogador: passando o mouse em cima aparece o nível dele
			if actor.is_in_group("remote_players"):
				var mp := get_viewport().get_mouse_position()
				var esc := maxf(0.5, zoom)
				if absf(mp.x - pos.x) <= 26.0 * esc and mp.y >= pos.y - 10.0 and mp.y <= pos.y + 96.0 * esc:
					txt += "  ·  Nv %d" % int(actor.get("level"))
					col = col.lightened(0.4)
			var edge := col
			if mon:
				# cor pela curva de nível: cinza, verde, amarelo, laranja, vermelho (boneco fica verde)
				var dg := 2 if mon.info.get("dummy", false) else Rules.danger(mon.level, int(player.level) if player else 1)
				col = Rules.danger_color(dg)
				if not mon.info.get("dummy", false):
					txt = "%s  Nv %d" % [actor.display_name, mon.level]
				edge = Color(1, 0.35, 0.25) if mon.boss else (Color(1, 0.82, 0.3) if mon.elite else col)
				if mon.boss:
					fs = 10
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := pos + Vector2(-w * 0.5, 0)
			draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.9))
			draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			if mon == null and actor.fala != "" and Time.get_ticks_msec() < actor.fala_ate:
				_balao(font, pos + Vector2(0, -20), actor.fala, actor.fala_ate - Time.get_ticks_msec())
			if mon:
				var f := clampf(mon.hp / mon.max_hp, 0, 1)
				var bc := Color(0.25, 0.85, 0.25) if f > 0.6 else (Color(0.9, 0.75, 0.2) if f > 0.3 else Color(0.9, 0.2, 0.15))
				var bw := 80.0 if mon.boss else (52.0 if mon.elite else 40.0)
				draw_rect(Rect2(pos + Vector2(-bw * 0.5, 4), Vector2(bw, 5)), Color(0, 0, 0, 0.8))
				draw_rect(Rect2(pos + Vector2(-bw * 0.5 + 1, 5), Vector2((bw - 2) * f, 3)), bc)
				if mon.boss or mon.elite:
					draw_rect(Rect2(pos + Vector2(-bw * 0.5, 4), Vector2(bw, 5)), edge, false, 1.0)
		# números de dano, cura e experiência
		for it in CombatText.items:
			if it.t < 0.0:
				continue  # esperando a vez na cascata
			var life := 1.6 if it.big else 1.0
			var k: float = it.t / life
			var p: Vector2 = ct * it.p + Vector2(0, -k * 36.0)
			var sz := 9 if it.big else 7
			var tw := font.get_string_size(it.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			var c2: Color = it.c
			c2.a = 1.0 - k * k
			draw_string_outline(font, p + Vector2(-tw * 0.5, 0), it.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 2, Color(0, 0, 0, c2.a))
			draw_string(font, p + Vector2(-tw * 0.5, 0), it.text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c2)
