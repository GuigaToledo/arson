extends HBoxContainer
## Aba Mapa do menu: o mapa do que já foi explorado e, ao lado, os lugares para onde o personagem vai sozinho.
## Sem class_name: quem usa faz preload.

const Mapa := preload("res://scripts/ui/minimap.gd")

var hud: Hud
var player: Player
## Chamado quando o personagem começou a andar (o menu fecha para a pessoa ver).
var foi: Callable
var _mapa: Control
var _lista: VBoxContainer
var _aviso: Label


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", UiKit.quadro(10.0))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(q)
	_mapa = Mapa.new()
	_mapa.inteiro = true
	_mapa.na_aba = true
	_mapa.set_meta("foco_pula", true)
	q.add_child(_mapa)
	if hud != null and hud.minimap != null:
		_mapa.neblina = hud.minimap.neblina
		_mapa.setup(hud.minimap.map, player)
	_mapa.mouse_filter = Control.MOUSE_FILTER_STOP
	_mapa.gui_input.connect(_clique)
	var lado := VBoxContainer.new()
	lado.custom_minimum_size = Vector2(286, 0)
	lado.add_theme_constant_override("separation", 6)
	add_child(lado)
	lado.add_child(UiKit.title("Ir até", 18))
	_aviso = UiKit.label("Escolha um lugar ou clique no mapa. O personagem vai andando. Portal vazado ainda não foi ativado.", 13, UiKit.DIM)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lado.add_child(_aviso)
	lado.add_child(UiKit.fio())
	var rolo := ScrollContainer.new()
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lado.add_child(rolo)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	rolo.add_child(_lista)


func _clique(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m == null or not m.pressed or m.button_index != MOUSE_BUTTON_LEFT:
		return
	var alvo: Vector2 = _mapa.local_para_mundo(m.position)
	if alvo != Vector2.INF:
		_ir(alvo, "o ponto marcado", false)


func _ir(alvo: Vector2, nome: String, fechar := true) -> void:
	var erro := player.ir_para(alvo)
	if erro != "":
		_aviso.text = erro
		_aviso.add_theme_color_override("font_color", UiKit.AVISO)
		return
	_aviso.text = "Indo até %s." % nome
	_aviso.add_theme_color_override("font_color", UiKit.BOM)
	if fechar and foi.is_valid():
		foi.call()


## [nome, posição no mundo, cor, grupo] do que a pessoa já conhece, do mais perto para o mais longe em cada grupo.
func destinos() -> Array:
	var l: Array = []
	if hud != null and hud.quests != null:
		var a: Vector2 = hud.quests.alvo()
		if a != Vector2.INF:
			l.append(["Missão seguida", a, UiKit.MOEDA, "Missão"])
	var visto := func(p: Vector2) -> bool: return _mapa.neblina == null or _mapa.neblina.visto(Iso.to_grid(p))
	var usados := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		var s: String = Mapa.servico(n)
		if s != "" and not usados.has(s) and visto.call(n.global_position):
			usados[s] = true
			var nome: String = str(Mapa.SERVICOS[s][2])
			l.append([nome, n.global_position, Mapa.SERVICOS[s][1], "Lojas e serviços"])
	for n in get_tree().get_nodes_in_group("portais"):
		if n is Node2D and (not n.has_meta("area") or player.pontos.has(str(n.get_meta("area")))):
			var nome: String = str(n.get_meta("area")) if n.has_meta("area") else str(n.get("titulo"))
			if nome != "" and nome != "Voltar à cidade" and not usados.has("p" + nome):
				usados["p" + nome] = true
				l.append([nome, n.global_position, Color(0.75, 0.5, 1.0) if not n.has_meta("area") else Color(0.3, 0.9, 0.7), "Portais"])
	for n in get_tree().get_nodes_in_group("oficinas"):
		var t := str(n.get("tipo"))
		if n is Node2D and Mapa.ESTACOES.has(t) and not bool(n.get("em_casa")) and not usados.has("o" + t) and visto.call(n.global_position):
			usados["o" + t] = true
			l.append([str(Mapa.ESTACOES[t]), n.global_position, Color(0.95, 0.72, 0.25), "Produção"])
	return l


func atualizar() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	var eu := Iso.to_grid(player.global_position)
	var grupo := ""
	for d in destinos():
		if str(d[3]) != grupo:
			grupo = str(d[3])
			_lista.add_child(UiKit.label(grupo, 13, UiKit.DIM))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 30)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiKit.vestir_botao(b, 14, false, false, 8)
		b.text = str(d[0])
		b.clip_text = true
		b.add_theme_color_override("font_color", (d[2] as Color).lerp(UiKit.TEXTO, 0.45))
		var alvo: Vector2 = d[1]
		var nome := str(d[0])
		b.pressed.connect(func(): _ir(alvo, nome))
		var passos := UiKit.label("%d passos" % int(eu.distance_to(Iso.to_grid(alvo))), 12, UiKit.DIM)
		passos.set_anchors_preset(Control.PRESET_FULL_RECT)
		passos.offset_right = -10
		passos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		passos.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		passos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(passos)
		_lista.add_child(b)
	_mapa.queue_redraw()
