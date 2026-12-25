extends Node2D
## Rede de Captura: a que leva aranhas controladas e colmeias para o criadouro. Joga-se a rede (rede_captura.gd) e passa-se por cima. Quando há
## um alvo perto aparece o botão (ou a tecla C). Também conta o tempo da fazenda. Filho do
## jogador. Sem class_name: quem usa faz preload.

const Aranhas := preload("res://scripts/game/aranhas.gd")
const Rede := preload("res://scripts/game/rede_captura.gd")

var pl: Node2D
var alvo: Node2D
var _botao: Button
var _t := 0.0
var _conta := 0.0
var rede: Node2D            # a rede que joguei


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
	if pl.dead or (rede != null and is_instance_valid(rede)) or not pl.ferramentas.has(Aranhas.LACO):
		return null
	var melhor: Node2D = null
	var menor := Aranhas.ALCANCE_LACO
	for m in get_tree().get_nodes_in_group("monsters"):
		var caida: bool = m.dead and float(m.nocaute_t) > 0.0
		if (m.dead and not caida) or not Aranhas.TIPOS.has(m.mtype) or m.rede_t > 0.0 or (not caida and m._stun_t <= 0.0 and m._root_t <= 0.0):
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
	if not _lista.is_empty() or rede != null:
		if not is_instance_valid(rede):
			rede = null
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
	var texto := "Jogar a rede (C)"
	if alvo.is_in_group("colmeias"):
		texto = "Rede na colmeia nível %d (C)" % alvo.faixa
	else:
		texto = "Jogar a rede: %d%% (C)" % int(round(Aranhas.chance(pl, alvo) * 100.0))
	if _botao.text != texto:
		_botao.text = texto
		_botao.reset_size()
	var vp := get_viewport().get_visible_rect().size
	_botao.position = Vector2(vp.x * 0.5 - _botao.size.x * 0.5, vp.y - 215.0)



## Aranhas derrotadas que ainda estão nocauteadas (10 s): dá para clicar nelas e capturar com a rede.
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
		pl._msg("Chegue mais perto para jogar a rede", UiKit.TITULO)
		return
	alvo = melhor
	usar()

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and Player.Teclas.canon(k) == KEY_C and alvo != null:
		usar()
		get_viewport().set_input_as_handled()


func usar() -> void:
	if alvo == null or not is_instance_valid(alvo) or pl.dead or (rede != null and is_instance_valid(rede)):
		return
	pl.facing = Iso.dir_from_vector(alvo.global_position - pl.global_position)
	_t = 0.0
	if alvo.is_in_group("colmeias"):
		var msg: String = alvo.capturar(pl)
		if not msg.begins_with("Não"):
			pl.play_action("cast", 0.5)
			rede = Rede.lancar(pl, alvo, true, true)
		pl._msg(msg, Color(0.8, 0.95, 0.8))
		return
	var m: Node2D = alvo
	var por_que := Aranhas.falta_capturar(pl, m)
	if por_que != "":
		pl._msg("Não deu: %s." % por_que, Color(1.0, 0.75, 0.5))
		return
	pl.mp -= Aranhas.mana_laco(pl)
	pl.play_action("cast", 0.5)
	var acertou := randf() < Aranhas.chance(pl, m)
	rede = Rede.lancar(pl, m, acertou, true)
	if NetSync.inst != null and NetSync.inst.enabled:
		NetSync.inst.send({"t": "rede", "i": m.idx, "h": acertou})
	if acertou:
		m.enredar()
		rede.ao_pegar = _recolher.bind(m)
		rede.ao_fugir = func():
			if is_instance_valid(m) and not m.dead:
				m.escapou()
			pl._msg("A aranha rasgou a rede e fugiu!", Color(1.0, 0.7, 0.5))
	else:
		pl._msg("A rede caiu do lado! Tente de novo.", Color(1.0, 0.75, 0.5))


func _recolher(m: Node2D) -> void:
	if not is_instance_valid(m):
		return
	if Aranhas.com_vaga(pl) < 0:
		m.escapou()
		pl._msg("O criadouro está cheio: ela foi solta.", Color(1.0, 0.75, 0.5))
		return
	var faixa: int = Aranhas.TIPOS[m.mtype]
	var macho: bool = m.macho()
	m.capturado()
	Aranhas.guardar(pl, faixa, int(macho))
	pl._msg("Capturada! %s: já está no seu criadouro." % Aranhas.nome_sexo(macho).capitalize(), Color(0.8, 0.95, 0.8))


func _escreve(p: Vector2, aviso: String, cor: Color) -> void:
	var fonte := ThemeDB.fallback_font
	var onde := p + Vector2(-fonte.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * 0.5, 0)
	draw_string_outline(fonte, onde, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK)
	draw_string(fonte, onde, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, cor)


func _draw() -> void:
	if rede != null and is_instance_valid(rede) and rede.resta() > 0.0:
		_escreve(to_local(rede.global_position) + Vector2(0, -72), "Passe por cima: %d s" % ceili(rede.resta()), Color(1.0, 0.9, 0.55))
	# aranhas nocauteadas: o tempo que resta para jogar a rede
	for m in _lista:
		if is_instance_valid(m) and m.dead and float(m.nocaute_t) > 0.0 and m.rede_t <= 0.0:
			_escreve(to_local(m.global_position) + Vector2(0, -40), "Clique para jogar a rede: %d s" % ceili(m.nocaute_t), UiKit.TEXTO)
