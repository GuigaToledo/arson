extends Node2D
## Laço de Captura: a magia que leva aranhas controladas e colmeias para o criadouro. Quando há
## um alvo perto aparece o botão (ou a tecla C). Também conta o tempo da fazenda. Filho do
## jogador. Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")

var pl: Node2D
var alvo: Node2D
var _botao: Button
var _t := 0.0
var _conta := 0.0
var _laco := 0.0            # animação do laço
var _ponto := Vector2.ZERO


func _ready() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 20
	add_child(camada)
	# os avisos sobre a aranha caída leem-se também de noite
	var claro := CanvasItemMaterial.new()
	claro.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = claro
	_botao = UiKit.button("", usar, 11, true)
	_botao.custom_minimum_size = Vector2(0, 24)
	_botao.visible = false
	camada.add_child(_botao)


## A aranha (controlada) ou colmeia ao alcance; a aranha que o jogador ataca vem primeiro.
func _procurar() -> Node2D:
	if pl.dead or not pl.ferramentas.has(Aranhas.LACO):
		return null
	var melhor: Node2D = null
	var menor := Aranhas.ALCANCE_LACO
	for m in get_tree().get_nodes_in_group("monsters"):
		var caida: bool = m.dead and float(m.nocaute_t) > 0.0
		if (m.dead and not caida) or not Aranhas.TIPOS.has(m.mtype) or (not caida and m._stun_t <= 0.0 and m._root_t <= 0.0):
			continue
		var d := Rules.gdist(pl.global_position, m.global_position)
		if m == pl.foe:
			d = -1.0 if d <= Aranhas.ALCANCE_LACO else d
		if d < menor:
			menor = d
			melhor = m
	if melhor != null:
		return melhor
	for c in get_tree().get_nodes_in_group("colmeias"):
		var d2 := Rules.gdist(pl.global_position, c.global_position)
		if c.cheia() and d2 < menor:
			menor = d2
			melhor = c
	return melhor


var _lista: Array = []
var _lista_t := 0.0


func _process(delta: float) -> void:
	_lista_t -= delta
	if _lista_t <= 0.0:
		_lista_t = 0.1
		_lista = _caidas()
	if not _lista.is_empty():
		queue_redraw()
	if _laco > 0.0:
		_laco -= delta
		queue_redraw()
	_conta -= delta
	if _conta <= 0.0:
		_conta = 20.0
		if not pl.fazenda.is_empty():
			Aranhas.atualizar(pl)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	alvo = _procurar()
	_botao.visible = alvo != null
	if alvo == null:
		return
	var texto := "Laçar (C)"
	if alvo.is_in_group("colmeias"):
		texto = "Laçar colmeia nível %d (C)" % alvo.faixa
	else:
		texto = "Laçar aranha: %d%% (C)" % int(round(Aranhas.chance(pl, alvo) * 100.0))
	if _botao.text != texto:
		_botao.text = texto
		_botao.reset_size()
	var vp := get_viewport().get_visible_rect().size
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 215.0)



## Aranhas derrotadas que ainda estão nocauteadas (10 s): dá para clicar nelas e capturar com o laço.
func _caidas() -> Array:
	var r := []
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead and float(m.nocaute_t) > 0.0 and Aranhas.TIPOS.has(m.mtype):
			r.append(m)
	return r


func _unhandled_input(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT or pl.dead:
		return
	var ponto: Vector2 = pl.get_global_mouse_position()
	var melhor: Node2D = null
	var menor := 56.0
	for m in _lista:
		if not is_instance_valid(m) or not m.dead or float(m.nocaute_t) <= 0.0:
			continue
		var d: float = (m.global_position + Vector2(0, -14)).distance_to(ponto)
		if d < menor:
			menor = d
			melhor = m
	if melhor == null:
		return
	get_viewport().set_input_as_handled()
	if Rules.gdist(pl.global_position, melhor.global_position) > Aranhas.ALCANCE_LACO:
		pl._msg("Chegue mais perto para laçar a aranha nocauteada", UiKit.TITULO)
		return
	alvo = melhor
	usar()

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.physical_keycode == KEY_C and alvo != null:
		usar()
		get_viewport().set_input_as_handled()


func usar() -> void:
	if alvo == null or not is_instance_valid(alvo) or pl.dead:
		return
	var onde: Vector2 = alvo.global_position
	pl.facing = Iso.dir_from_vector(onde - pl.global_position)
	var msg: String
	if alvo.is_in_group("colmeias"):
		msg = alvo.capturar(pl)
	else:
		msg = Aranhas.capturar(pl, alvo)
	if not msg.begins_with("Não"):
		pl.play_action("cast", 0.5)
		_laco = 0.6
		_ponto = onde
		queue_redraw()
	pl._msg(msg, Color(0.8, 0.95, 0.8))
	_t = 0.0


func _draw() -> void:
	# aranhas nocauteadas: anel pulsando e o tempo que resta para capturar
	for m in _lista:
		if not is_instance_valid(m) or not m.dead or float(m.nocaute_t) <= 0.0:
			continue
		var p := to_local(m.global_position) + Vector2(0, -6)
		var t: float = m.nocaute_t
		var f := t / 10.0
		var pulso := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.01)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color(1.0, 0.93, 0.5, 0.35 + 0.5 * pulso), 2.5)
		draw_arc(Vector2.ZERO, 32.0, -PI * 0.5, -PI * 0.5 + TAU * f, 28, Color(1.0, 0.7, 0.3, 0.9), 2.0)
		draw_set_transform(Vector2.ZERO)
		var aviso := "Clique para laçar: %d s" % int(ceil(t))
		var fonte := ThemeDB.fallback_font
		var onde := p + Vector2(-fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * 0.5, -34)
		draw_string_outline(fonte, onde, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
		draw_string(fonte, onde, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiKit.TEXTO)
	if _laco <= 0.0:
		return
	var fim := to_local(_ponto) + Vector2(0, -16)
	var mao := Vector2(0, -52)
	var f := clampf(1.0 - _laco / 0.6, 0.0, 1.0)
	var ponta := mao.lerp(fim, minf(1.0, f * 2.0))
	var cor := UiKit.TITULO
	draw_line(mao, ponta, Color(cor, 0.9), 2.5)
	if f > 0.5:
		var r := lerpf(34.0, 8.0, (f - 0.5) * 2.0)
		draw_set_transform(fim, 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, cor, 3.0)
		draw_set_transform(Vector2.ZERO)
