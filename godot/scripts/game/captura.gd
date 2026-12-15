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
	_botao = UiKit.button("", usar, 15, true)
	_botao.custom_minimum_size = Vector2(300, 44)
	_botao.visible = false
	camada.add_child(_botao)


## A aranha (controlada) ou colmeia ao alcance; a aranha que o jogador ataca vem primeiro.
func _procurar() -> Node2D:
	if pl.dead or not pl.ferramentas.has(Aranhas.LACO):
		return null
	var melhor: Node2D = null
	var menor := Aranhas.ALCANCE_LACO
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead or not Aranhas.TIPOS.has(m.mtype) or (m._stun_t <= 0.0 and m._root_t <= 0.0):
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


func _process(delta: float) -> void:
	if _laco > 0.0:
		_laco -= delta
		queue_redraw()
	_conta -= delta
	if _conta <= 0.0:
		_conta = 20.0
		if not pl.fazenda.get("aranhas", []).is_empty():
			Aranhas.atualizar(pl)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	alvo = _procurar()
	_botao.visible = alvo != null
	if alvo == null:
		return
	var texto := "Laço de Captura (C)"
	if alvo.is_in_group("colmeias"):
		texto = "Laço na colmeia nível %d (C)" % alvo.faixa
	else:
		texto = "Laço de Captura %d%% (C)" % int(round(Aranhas.chance(pl, alvo) * 100.0))
	if _botao.text != texto:
		_botao.text = texto
	var vp := get_viewport().get_visible_rect().size
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 215.0)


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
	if _laco <= 0.0:
		return
	var fim := to_local(_ponto) + Vector2(0, -16)
	var mao := Vector2(0, -52)
	var f := clampf(1.0 - _laco / 0.6, 0.0, 1.0)
	var ponta := mao.lerp(fim, minf(1.0, f * 2.0))
	var cor := Color(1.0, 0.93, 0.6)
	draw_line(mao, ponta, Color(cor, 0.9), 2.5)
	if f > 0.5:
		var r := lerpf(34.0, 8.0, (f - 0.5) * 2.0)
		draw_set_transform(fim, 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, cor, 3.0)
		draw_set_transform(Vector2.ZERO)
