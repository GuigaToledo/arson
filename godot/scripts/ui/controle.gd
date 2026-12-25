extends Control
## Controle (Xbox) no computador: ao usar o controle o jogo mostra os controles de celular; ao
## usar teclado ou mouse volta ao visual de PC. Janela aberta (bolsa, menu, conversa...) é do ajudante
## de foco (foco.gd); o cursor daqui só entra numa tela que não esteja nele.
## Sem class_name: quem usa faz preload.

## Marca os cliques criados pelo cursor do controle, para não parecerem mouse de verdade.
const APARELHO := 77
const MORTO := 0.24
const CURSOR_VEL := 620.0
## botão do controle -> casa da barra (sem o gatilho direito / com ele)
const CASAS := {JOY_BUTTON_A: 0, JOY_BUTTON_X: 1, JOY_BUTTON_Y: 2, JOY_BUTTON_B: 3, JOY_BUTTON_RIGHT_SHOULDER: 4}
const CASAS_RT := {JOY_BUTTON_A: 5, JOY_BUTTON_X: 6, JOY_BUTTON_Y: 7}
## letras desenhadas em cima dos botões de magia e poções
const ROTULOS := ["A", "X", "Y", "B", "RB", "RT+A", "RT+X", "RT+Y", "D <", "D >"]

var hud: Hud
var ativo := false
var cursor := Vector2.ZERO
var _eixos := {}
var _seguros := {}
var _cursor_on := false
var _clicando := false
var _andando := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 100


func _eixo(a: int) -> float:
	return float(_eixos.get(a, 0.0))


func _analogico(x: int, y: int) -> Vector2:
	var v := Vector2(_eixo(x), _eixo(y))
	return Vector2.ZERO if v.length() < MORTO else v.limit_length(1.0)


func usar(sim: bool) -> void:
	if ativo == sim:
		return
	ativo = sim
	# no celular o visual já é o de toque: nada muda
	if not Settings.is_mobile():
		hud._set_mobile(sim)
	if not sim:
		_soltar_tudo()
	_rotular()


func _rotular() -> void:
	hud.wheel.controle = ativo
	hud.wheel.queue_redraw()
	hud.esq_btn.text = "Esquiva\nLB" if ativo else "Esquiva"
	hud.run_btn.text = "Correr\nL3" if ativo else "Correr"
	hud.esq_btn.queue_redraw()
	hud.run_btn.queue_redraw()


func _soltar_tudo() -> void:
	for b in _seguros:
		hud._hold.erase(_seguros[b])
	_seguros.clear()
	_eixos.clear()
	if _andando and hud.player != null:
		hud.player.joy = Vector2.ZERO
		hud.joystick.reset()
	_andando = false
	_cursor_on = false
	if hud.player != null:
		hud.player.rev_segura = false
	queue_redraw()


## A tela aberta por cima do jogo ("" = nenhuma).
func tela_aberta() -> String:
	if hud._mapa_g != null:
		return "mapa"
	if NpcDialog.talking:
		return "conversa"
	if hud.game_menu != null and hud.game_menu.visible:
		return "menu"
	if hud.panel != null and hud.panel.panel != null and hud.panel.panel.visible:
		return "bolsa"
	if hud.troca_painel != null and hud.troca_painel.aberta:
		return "troca"
	return ""


func _fechar(tela: String) -> void:
	match tela:
		"mapa":
			hud.mapa_grande()
		"menu":
			hud.game_menu.toggle()
		"bolsa":
			hud.panel.toggle()
		_:
			# conversas, baú e troca fecham com Esc
			for apertado in [true, false]:
				var k := InputEventKey.new()
				k.device = APARELHO
				k.keycode = KEY_ESCAPE
				k.physical_keycode = KEY_ESCAPE
				k.pressed = apertado
				get_viewport().push_input(k, true)


func _input(ev: InputEvent) -> void:
	if hud == null or hud.player == null or ev.device == APARELHO:
		return
	var jm := ev as InputEventJoypadMotion
	if jm:
		var antes := _eixo(jm.axis)
		_eixos[jm.axis] = jm.axis_value
		if absf(jm.axis_value) > 0.45:
			usar(true)
		# gatilho esquerdo: mira no inimigo mais perto
		if ativo and jm.axis == JOY_AXIS_TRIGGER_LEFT and antes < 0.5 and jm.axis_value >= 0.5 and tela_aberta() == "":
			hud.player.target_nearest()
		return
	var jb := ev as InputEventJoypadButton
	if jb:
		if jb.pressed:
			usar(true)
		_botao(jb.button_index, jb.pressed)
		get_viewport().set_input_as_handled()
		return
	# teclado ou mouse de verdade: volta para o visual de computador
	if not ativo:
		return
	var tecla := ev is InputEventKey and (ev as InputEventKey).pressed
	var clique := ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and ev.device != InputEvent.DEVICE_ID_EMULATION
	if tecla or clique:
		usar(false)


func _botao(b: int, apertado: bool) -> void:
	var p := hud.player
	var tela := tela_aberta()
	if not apertado:
		if _seguros.has(b):
			hud._hold.erase(_seguros[b])
			_seguros.erase(b)
		if b == JOY_BUTTON_A:
			p.rev_segura = false
			if _clicando:
				_clicar(false)
		return
	if tela != "":
		match b:
			JOY_BUTTON_A:
				_clicar(true)
			JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK:
				_fechar(tela)
		return
	match b:
		JOY_BUTTON_START:
			if hud.game_menu:
				hud.game_menu.toggle()
		JOY_BUTTON_BACK:
			hud._toggle_panel()
		JOY_BUTTON_DPAD_UP:
			hud.mapa_grande()
		JOY_BUTTON_DPAD_DOWN:
			p.retornar()
		JOY_BUTTON_DPAD_LEFT:
			p.use_pot("hp")
		JOY_BUTTON_DPAD_RIGHT:
			p.use_pot("mp")
		JOY_BUTTON_LEFT_SHOULDER:
			hud.esq_btn.flash()
			p.esquivar()
		JOY_BUTTON_LEFT_STICK:
			p.run_toggle = not p.run_toggle
		JOY_BUTTON_RIGHT_STICK:
			if hud.troca_painel:
				hud.troca_painel.pedir()
		_:
			if b == JOY_BUTTON_A and _interagir():
				return
			var rt := _eixo(JOY_AXIS_TRIGGER_RIGHT) >= 0.5
			var casa: int = CASAS_RT.get(b, -1) if rt else CASAS.get(b, -1)
			if casa < 0:
				return
			hud.wheel.flash(casa)
			p.cast_slot(casa)
			_seguros[b] = 2000 + b
			hud._hold[2000 + b] = casa


## A perto de alguém caído reanima; perto de um morador ou baú (sem inimigo marcado) conversa.
func _interagir() -> bool:
	var p := hud.player
	if p.rev_alvo != null and not p.dead:
		p.rev_segura = true
		return true
	if p.foe != null and is_instance_valid(p.foe) and not p.foe.dead:
		return false
	var perto: Node2D = null
	var d_perto := 2.6
	for g in ["npcs", "casas"]:
		for n in get_tree().get_nodes_in_group(g):
			if g == "casas" and not n.jogador_dentro():
				continue
			var d := Rules.gdist(p.global_position, n.global_position)
			if d < (d_perto if g == "npcs" else maxf(d_perto, 3.2)):
				d_perto = d
				perto = n
	if perto == null:
		return false
	p._open_npc(perto)
	return true


func _clicar(apertado: bool) -> void:
	_clicando = apertado
	var m := InputEventMouseButton.new()
	m.device = APARELHO
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = apertado
	m.position = cursor
	m.global_position = cursor
	get_viewport().push_input(m, true)


func _process(delta: float) -> void:
	if not ativo or hud == null or hud.player == null:
		return
	var tela := tela_aberta()
	if Foco.ativo():
		_parar()
		return
	if tela != "":
		if not _cursor_on:
			_cursor_on = true
			cursor = size * 0.5
			hud.player.joy = Vector2.ZERO
			hud.joystick.reset()
			_andando = false
		var v := _analogico(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		if v != Vector2.ZERO:
			cursor = (cursor + v * v.length() * CURSOR_VEL * delta).clamp(Vector2.ZERO, size)
			var m := InputEventMouseMotion.new()
			m.device = APARELHO
			m.position = cursor
			m.global_position = cursor
			get_viewport().push_input(m, true)
		# analógico direito rola as listas
		var rolar := _eixo(JOY_AXIS_RIGHT_Y)
		if absf(rolar) > 0.5 and Engine.get_process_frames() % 6 == 0:
			var r := InputEventMouseButton.new()
			r.device = APARELHO
			r.button_index = MOUSE_BUTTON_WHEEL_DOWN if rolar > 0.0 else MOUSE_BUTTON_WHEEL_UP
			r.pressed = true
			r.position = cursor
			r.global_position = cursor
			get_viewport().push_input(r, true)
		queue_redraw()
		return
	if _cursor_on:
		_cursor_on = false
		queue_redraw()
	var anda := _analogico(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if anda != Vector2.ZERO:
		_andando = true
		hud.player.joy = anda
		hud.player.target = null
		hud.joystick.knob = anda * hud.joystick.R
		hud.joystick.queue_redraw()
	elif _andando:
		_andando = false
		hud.player.joy = Vector2.ZERO
		hud.joystick.reset()


## Janela sob o foco: o personagem para e o cursor some.
func _parar() -> void:
	if _cursor_on:
		_cursor_on = false
		queue_redraw()
	if _andando:
		_andando = false
		hud.player.joy = Vector2.ZERO
		hud.joystick.reset()
	_eixos.clear()


func _draw() -> void:
	if not _cursor_on:
		return
	var pts := PackedVector2Array([cursor, cursor + Vector2(0, 22), cursor + Vector2(6, 17), cursor + Vector2(15, 16)])
	draw_colored_polygon(pts, UiKit.ARCANO_LUZ)
	pts.append(cursor)
	draw_polyline(pts, Color.BLACK, 2.0, true)
	draw_arc(cursor, 12.0, 0, TAU, 24, Color(UiKit.ARCANO_LUZ, 0.6), 1.5, true)
