extends CanvasLayer
## Grupo (party): convidar quem está perto, aceitar convites e sair. Tecla J ou botão "Grupo".
## O grupo divide experiência e saque dos monstros que morrem perto (game/grupo.gd). Sem class_name.

static var inst
var player: Player
var _caixa: PanelContainer
var _col: VBoxContainer
var _convite := {}
var _na_aba := false


func _enter_tree() -> void:
	inst = self
	layer = 7


func _exit_tree() -> void:
	if inst == self:
		inst = null


func aberto() -> bool:
	return _caixa != null


## Dentro da aba Grupo do menu: a mesma janela, sem fechar nem título.
func embutir(onde: Control) -> void:
	if _caixa != null:
		_caixa.queue_free()
	_na_aba = true
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", UiKit.cartao(false, 18.0))
	_caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caixa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onde.add_child(_caixa)
	onde.move_child(_caixa, 0)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_caixa.add_child(_col)
	_montar()


func soltar() -> void:
	if _na_aba:
		_na_aba = false
		_caixa.queue_free()
		_caixa = null


func toggle() -> void:
	if _na_aba:
		return
	if _caixa != null:
		_caixa.queue_free()
		_caixa = null
		return
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", UiKit.box())
	_caixa.set_anchors_preset(Control.PRESET_CENTER)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_caixa)
	UiKit.fechar_x(_caixa, toggle)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_col.custom_minimum_size = Vector2(380, 0)
	_caixa.add_child(_col)
	_montar()


## Outros jogadores no mapa, do mais perto para o mais longe.
func _outros() -> Array:
	var l := get_tree().get_nodes_in_group("remote_players").filter(func(p): return is_instance_valid(p) and p.uid != "" and not p.invis)
	l.sort_custom(func(a, b): return Rules.gdist(player.global_position, a.global_position) < Rules.gdist(player.global_position, b.global_position))
	return l


func _eu() -> String:
	return NetSync.inst.uid if NetSync.inst else ""


func _mandar(uid: String, k: String, grupo: String) -> void:
	if NetSync.inst:
		NetSync.inst.send({"t": "pinv", "to": uid, "k": k, "nome": player.display_name, "grupo": grupo})


func _sair() -> void:
	player.grupo = ""
	Registro.add("aviso", "Você saiu do grupo.")
	_montar()


func _montar() -> void:
	if _caixa == null:
		return
	for c in _col.get_children():
		c.queue_free()
	_col.add_child(UiKit.title("Grupo", 20))
	var meu: String = player.grupo
	var outros := _outros()
	var membros := outros.filter(func(p): return meu != "" and str(p.grupo) == meu)
	if meu == "":
		_col.add_child(UiKit.label("Sozinho você fica com tudo o que mata. Em grupo, quem está perto divide a experiência e o ouro por igual, e os itens vão um para cada, em rodízio.", 13, UiKit.DIM))
	else:
		var lider: String = Grupo.lider(meu, [_eu()] + membros.map(func(p): return p.uid))
		_col.add_child(_linha(player.display_name + " (você)", player.level, lider == _eu(), []))
		for p in membros:
			var bs := [["Parar" if player.seguindo == p else "Seguir", _seguir.bind(p)]]
			if lider == _eu():
				bs.append(["Expulsar", func():
					_mandar(p.uid, "x", meu)
					Registro.add("aviso", "%s foi tirado do grupo." % _nome(p))])
			_col.add_child(_linha(_nome(p), p.level, lider == p.uid, bs + _vip_de(p)))
		if membros.is_empty():
			_col.add_child(UiKit.label("Esperando alguém aceitar o convite.", 13, UiKit.DIM))
		_col.add_child(UiKit.button("Sair do grupo", _sair, 14))
	if not _convite.is_empty():
		_col.add_child(UiKit.sep())
		_col.add_child(UiKit.label("%s convidou você para o grupo." % _nome_do(_convite), 14, UiKit.TITULO))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(UiKit.button("Aceitar", responder.bind(true), 14))
		h.add_child(UiKit.button("Recusar", responder.bind(false), 14))
		_col.add_child(h)
	_col.add_child(UiKit.sep())
	var fora := outros.filter(func(p): return not membros.has(p))
	if fora.is_empty():
		_col.add_child(UiKit.label("Nenhum outro jogador neste mapa.", 13, UiKit.DIM))
	else:
		_col.add_child(UiKit.label("Jogadores no mapa:", 14, UiKit.GOLD))
		for p in fora.slice(0, 8):
			_col.add_child(_linha(_nome(p), p.level, false, [["Convidar", _convidar.bind(p)], ["Parar" if player.seguindo == p else "Seguir", _seguir.bind(p)]] + _vip_de(p)))
	_col.add_child(UiKit.button("Lista VIP de amigos", _abrir_vip, 14))
	_col.add_child(UiKit.sep())
	_col.add_child(UiKit.label("PvP: %s" % ("ligado" if player.pvp else "desligado"), 14, Color(1, 0.45, 0.35) if player.pvp else UiKit.GOLD))
	_col.add_child(UiKit.label("Só luta quem ligou dos dois lados, fora da cidade e do próprio grupo. O dano entre jogadores é bem menor, e quem cai não perde nada.", 13, UiKit.DIM))
	_col.add_child(UiKit.button("Desligar o PvP" if player.pvp else "Ligar o PvP", func():
		player.alternar_pvp()
		_montar(), 14))
	if not _na_aba:
		_col.add_child(UiKit.sep())
		_col.add_child(UiKit.button("Fechar", toggle, 14, true))
	for c in _col.get_children():
		if c is Label:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_visto = _resumo()


## Botão que põe na lista VIP quem ainda não está nela.
func _vip_de(p) -> Array:
	var c = load("res://scripts/ui/cidade_painel.gd").inst
	if c == null or c.e_amigo(_nome(p)):
		return []
	return [["+ VIP", func():
		if is_instance_valid(p):
			Registro.add("aviso", c.por_amigo(_nome(p)))
		_montar()]]


func _abrir_vip() -> void:
	var c = load("res://scripts/ui/cidade_painel.gd").inst
	if c == null:
		return
	if _na_aba:      # dentro do menu do jogo: fecha o menu
		var m: Node = _caixa.get_parent()
		while m != null and not m.has_method("toggle"):
			m = m.get_parent()
		if m != null:
			m.call("toggle")
	elif not _na_aba and _caixa != null:
		toggle()
	c.abrir("amigos", ["amigos", "correio"])


func _nome(p) -> String:
	return str(p.display_name).get_slice(" · ", 0)


func _nome_do(e: Dictionary) -> String:
	return str(e.get("nome", "?")).get_slice(" · ", 0)


func _linha(nome: String, nivel: int, lider: bool, botoes: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UiKit.label("%s  ·  nível %d%s" % [nome, nivel, "  ·  líder" if lider else ""], 14, UiKit.TITULO if lider else UiKit.TEXTO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	for b: Array in botoes:
		var bt := UiKit.button(b[0], b[1], 13)
		bt.custom_minimum_size = Vector2(88, 30)
		h.add_child(bt)
	return h


func _seguir(p: Node2D) -> void:
	if is_instance_valid(p):
		player.seguir(p)
	_montar()


func _convidar(p: Node) -> void:
	if not is_instance_valid(p):
		return
	if player.grupo == "":
		player.grupo = _eu() if _eu() != "" else "eu"
	_mandar(p.uid, "c", player.grupo)
	Registro.add("aviso", "Convite de grupo enviado para %s." % _nome(p))
	_montar()


## Resposta ao convite, pela janela ou pelo aviso.
func responder(aceita: bool) -> void:
	if _convite.is_empty():
		return
	var e := _convite
	_convite = {}
	_tirar_aviso()
	_mandar(str(e.get("from", "")), "a" if aceita else "r", str(e.get("grupo", "")))
	if aceita:
		player.grupo = str(e.get("grupo", ""))
		Registro.add("aviso", "Você entrou no grupo de %s." % _nome_do(e))
	_montar()


## Chegou pela rede: convite (c), resposta (a, r) ou expulsão (x).
func receber(e: Dictionary) -> void:
	var nome := _nome_do(e)
	match str(e.get("k", "c")):
		"a":
			Registro.add("aviso", "%s entrou no grupo." % nome)
		"r":
			Registro.add("aviso", "%s recusou o convite." % nome)
		"x":
			if str(e.get("grupo", "")) == player.grupo:
				player.grupo = ""
				Registro.add("aviso", "Você foi tirado do grupo.")
		_:
			if str(e.get("grupo", "")) == player.grupo:
				return
			_convite = e
			Registro.add("aviso", "%s convidou você para um grupo." % nome)
			_avisar(nome)
	_montar()


# ------------------------------------------------------------ aviso do convite
var _aviso: PanelContainer
var _aviso_t := 0.0
var _visto := ""
var _t := 0.0


## Quadro pequeno no alto da tela, sem abrir a janela no meio de uma luta. Some sozinho em 30 segundos.
func _avisar(nome: String) -> void:
	_tirar_aviso()
	_aviso = PanelContainer.new()
	_aviso.add_theme_stylebox_override("panel", UiKit.box())
	_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.offset_top = 96
	add_child(_aviso)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_aviso.add_child(v)
	v.add_child(UiKit.label("%s convidou você para o grupo" % nome, 15, UiKit.TITULO, true))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	for b: Array in [["Aceitar", true], ["Recusar", false]]:
		var bt := UiKit.button(b[0], responder.bind(b[1]), 14, b[1])
		bt.focus_mode = Control.FOCUS_NONE
		bt.custom_minimum_size = Vector2(110, 32)
		h.add_child(bt)
	v.add_child(h)
	_aviso_t = 30.0


func _tirar_aviso() -> void:
	if _aviso != null and is_instance_valid(_aviso):
		_aviso.queue_free()
	_aviso = null


func _resumo() -> String:
	return str([player.grupo, player.pvp, player.seguindo != null, _convite.size(), _outros().map(func(p): return [p.uid, p.grupo, p.level])])


func _process(delta: float) -> void:
	if _aviso != null:
		_aviso_t -= delta
		if _aviso_t <= 0.0:
			_convite = {}
			_tirar_aviso()
			_montar()
	# a janela aberta acompanha quem entra, sai e aceita
	_t -= delta
	if _caixa != null and _t <= 0.0:
		_t = 0.5
		if _resumo() != _visto:
			_montar()


const Registro := preload("res://scripts/game/registro.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
