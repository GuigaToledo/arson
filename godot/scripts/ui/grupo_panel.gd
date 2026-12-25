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


## Lista de jogadores perto de mim.
func _vizinhos() -> Array:
	return get_tree().get_nodes_in_group("remote_players").filter(func(p): return is_instance_valid(p) and Rules.gdist(player.global_position, p.global_position) <= 40.0)


func _montar() -> void:
	if _caixa == null:
		return
	for c in _col.get_children():
		c.queue_free()
	_col.add_child(UiKit.title("Grupo", 20))
	var meu: String = player.grupo
	if meu == "":
		_col.add_child(UiKit.label("Você não está em um grupo. Quem joga sozinho fica com tudo o que mata; no grupo, a experiência é dividida entre os membros que estão perto.", 13, UiKit.GOLD))
	else:
		_col.add_child(UiKit.label("Seu grupo:", 14, UiKit.GOLD))
		_col.add_child(UiKit.label("• " + player.display_name + " (você)", 14, Color(0.85, 1, 0.85)))
		for p in get_tree().get_nodes_in_group("remote_players"):
			if is_instance_valid(p) and str(p.grupo) == meu:
				_col.add_child(UiKit.label("• " + str(p.display_name), 14, Color(0.85, 1, 0.85)))
		if meu == Grupo.TODOS:
			_col.add_child(UiKit.label("Por enquanto todos os jogadores do servidor ficam no mesmo grupo. A experiência e o ouro são divididos por igual e as quedas são sorteadas entre todos, em qualquer distância do mapa.", 12, UiKit.DIM))
		else:
			_col.add_child(UiKit.button("Sair do grupo", func():
				player.grupo = ""
				_montar(), 14))
	if not _convite.is_empty():
		_col.add_child(UiKit.sep())
		_col.add_child(UiKit.label("%s convidou você para o grupo." % str(_convite.get("nome", "?")), 14, UiKit.TITULO))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		h.add_child(UiKit.button("Aceitar", func():
			player.grupo = str(_convite.get("grupo", ""))
			_convite = {}
			_montar(), 14))
		h.add_child(UiKit.button("Recusar", func():
			_convite = {}
			_montar(), 14))
		_col.add_child(h)
	_col.add_child(UiKit.sep())
	var perto := _vizinhos()
	if perto.is_empty():
		_col.add_child(UiKit.label("Nenhum jogador por perto para convidar.", 13, UiKit.DIM))
	else:
		_col.add_child(UiKit.label("Jogadores perto:", 14, UiKit.GOLD))
		for p in perto:
			var h2 := HBoxContainer.new()
			h2.add_theme_constant_override("separation", 8)
			var l := UiKit.label(str(p.display_name), 14)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h2.add_child(l)
			var igual: bool = meu != "" and str(p.grupo) == meu
			var b := UiKit.button("No grupo" if igual else "Convidar", func(): _convidar(p), 13)
			b.disabled = igual
			b.custom_minimum_size = Vector2(96, 32)
			h2.add_child(b)
			_col.add_child(h2)
	if not _na_aba:
		_col.add_child(UiKit.sep())
		_col.add_child(UiKit.button("Fechar", toggle, 14, true))
	for c in _col.get_children():
		if c is Label:
			(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _convidar(p: Node) -> void:
	if player.grupo == "":
		player.grupo = NetSync.inst.uid if NetSync.inst and NetSync.inst.uid != "" else "eu"
	if NetSync.inst:
		NetSync.inst.send({"t": "pinv", "to": p.uid, "nome": player.display_name, "grupo": player.grupo})
	Registro.add("aviso", "Convite de grupo enviado para %s." % str(p.display_name))
	_montar()


## Convite recebido pela rede.
func receber(e: Dictionary) -> void:
	_convite = e
	Registro.add("aviso", "%s convidou você para um grupo (tecla J)." % str(e.get("nome", "?")))
	if _caixa == null:
		toggle()
	else:
		_montar()


const Registro := preload("res://scripts/game/registro.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
