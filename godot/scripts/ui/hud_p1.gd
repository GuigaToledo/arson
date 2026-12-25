## Parte 1 de 3 de hud.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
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
## As barras são desenhadas numa imagem (12x/s) e a tela só mostra a imagem: o retrato animado e os
## textos com contorno custavam uns 5 ms por quadro.
var bars_sv: SubViewport
var bars_view: TextureRect
const BARS_AREA := Vector2(360, 420)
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
var barra_chefe: Control
var _npc_fala_t := 6.0
var _npc_fala_i := {}
var chat_input: LineEdit
## Foto de cada invocação embaixo do retrato, na ordem em que surgiram: chave -> [cor, vida, cor clara, quadros, segundos até voltar]
var _inv_fotos := {}
var names: NameTags
var spellbar: SpellBar
var grupos_recarga: Control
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


var _mapa_g: Control = null
var game_menu: GameMenu
var _joy_idx := -1


const FALAS_SOLTAS := {
	"mercador": ["Poções fresquinhas! Quem vai caçar leva duas.", "Compro couro, osso, gosma... o que a caçada der.", "Conjuntos novos na prateleira!"],
	"sacerdotisa": ["Que a luz acompanhe quem sai pelos portões.", "O templo cura, mas a prudência cura antes.", "Rezei pelos caçadores desta manhã."],
	"elfa": ["A guilda tem trabalho para quem tem coragem.", "Ouvi falar de um chefe rondando o continente.", "Quem completa missão carrega mochila maior."],
}


const FomeMedidor := preload("res://scripts/ui/fome_medidor.gd")
var fome: Control
var sede: Control
## Poções de vida e de mana, em cima da sede e da fome (no celular elas ficam no leque).
var pot_vida: Control
var pot_mana: Control
var grupo_painel: Node
var persegue_btn: Button
var pausa_aviso: Label
var leilao_painel: Node
var cidade_painel: Node


## Botões de magia segurados (toque/mouse -> casa): relança sempre que a recarga zera.
var _hold := {}


func set_map(m) -> void:
	if minimap_box == null or m == null or not ResourceLoader.exists("res://scripts/ui/minimap.gd"):
		return
	minimap = load("res://scripts/ui/minimap.gd").new()
	minimap.size = Vector2(MINIMAP, MINIMAP)
	minimap.neblina = preload("res://scripts/ui/neblina.gd").new()
	minimap.slot = Chars.slot
	minimap_box.add_child(minimap)
	minimap.setup(m, player)


var _mapa_toque := -1000


## Abre ou fecha o mapa grande. No celular um toque chega duas vezes (o toque e o clique de mouse
## que o motor imita): sem a pausa, o mapa abria e fechava na mesma hora.
func _toque_mapa(e: InputEvent) -> void:
	if not ((e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed):
		return
	if Time.get_ticks_msec() - _mapa_toque < 300:
		return
	mapa_grande()
	# conta depois de montar o mapa (leva uns décimos de segundo): o segundo evento chega em seguida
	_mapa_toque = Time.get_ticks_msec()


## Clique no minimapa: no computador leva o personagem até o ponto; no celular abre o mapa
## grande para escolher o ponto.
func _clique_minimapa(e: InputEvent) -> void:
	if not ((e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed):
		return
	if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT:
		return
	if Settings.is_mobile():
		if _mapa_g == null:
			_toque_mapa(e)
		return
	if minimap != null and player != null:
		var alvo_mundo: Vector2 = minimap.local_para_mundo(e.position)
		if alvo_mundo != Vector2.INF:
			player.ir_para(alvo_mundo)


## Clique no mapa grande: vai até o ponto e o mapa continua aberto (fecha no X ou na tecla M).
func _clique_mapa_grande(e: InputEvent) -> void:
	if not ((e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed):
		return
	if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT:
		return
	if Time.get_ticks_msec() - _mapa_toque < 400 or _mapa_g == null or player == null:
		return  # o segundo evento do mesmo toque (celular) não conta
	var m: Control = _mapa_g.get_child(0)
	var alvo_mundo: Vector2 = m.local_para_mundo(e.position - m.position)
	if alvo_mundo != Vector2.INF:
		player.ir_para(alvo_mundo)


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
	fundo.gui_input.connect(_clique_mapa_grande)
	minimap_box.get_parent().add_child(fundo)
	var tela := get_viewport().get_visible_rect().size
	var m: Control = load("res://scripts/ui/minimap.gd").new()
	m.inteiro = true
	m.neblina = minimap.neblina
	m.position = Vector2(tela.x * 0.04, tela.y * 0.05)
	m.size = Vector2(tela.x * 0.92, tela.y * 0.9)
	fundo.add_child(m)
	m.setup(minimap.map, player)
	UiKit.fechar_x(m, mapa_grande)
	_mapa_g = fundo
	_mapa_toque = Time.get_ticks_msec()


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
	b.add_theme_font_size_override("font_size", UiKit.fs(13))
	b.add_theme_color_override("font_color", UiKit.TEXTO)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UiKit.NOITE, 0.85) if st != "pressed" else Color(UiKit.REALCE, 0.9)
		sb.border_color = UiKit.FIO
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	return b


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
	for par in [[pot_vida, sede], [pot_mana, fome]]:
		var pot: Control = par[0]
		pot.visible = not mobile
		pot.offset_left = par[1].offset_left
		pot.offset_right = par[1].offset_right
		pot.offset_bottom = baixo - lado - 4.0
		pot.offset_top = baixo - lado * 2.0 - 4.0


## Troca os controles: celular = joystick, correr e leque de magias; PC = só a barra (teclado).
func _set_mobile(on: bool) -> void:
	mobile = on
	_ajustar_fome()
	if bars_view != null:
		bars_view.scale = Vector2.ONE * (0.75 * (1.15 if on else 1.0))  # celular: avatar com vida e mana 15% maior
	joystick.visible = on
	run_btn.visible = on
	esq_btn.visible = on
	wheel.visible = on
	spellbar_view.visible = not on
	grupos_recarga.visible = not on
	if troca_btn:
		troca_btn.text = "Trocar" if on else "Trocar\nG"
		troca_btn.queue_redraw()
	if troca_painel:
		troca_painel.botao_na_tela = on
		troca_painel._atualizar_botao()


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


## Códigos de teste do chat, só para quem pode ser GM.
const CODIGOS := {"explosaodeki": "explosao_de_ki", "acaboumeuki": "acabou_o_ki", "explosaodemateria": "explosao_de_materia",
	"explosaodefarm": "explosao_de_farm", "explosaoinstantanea": "explosao_instantanea"}


func _on_submit(text: String) -> void:
	text = text.strip_edges()
	if GameMaster.tentar(text, player):
		text = ""  # comando do Game Master: não vai para o chat
	elif CODIGOS.has(text.to_lower()) and not GameMaster.ativo():
		if GameMaster.pode():
			player.call(CODIGOS[text.to_lower()])
		else:
			GameMaster.recusar()
		text = ""
	elif text.begins_with("/"):
		Registro.add("aviso", "Não conheço o comando \"%s\"." % text.get_slice(" ", 0))
		text = ""  # um comando digitado errado (ou uma chave) nunca vai para o chat
	if text != "":
		net.say(text)
	chat_input.text = ""
	chat_input.release_focus()
	chat_input.visible = false
