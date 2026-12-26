class_name HouseChest
extends Node2D
## Baú de uma casa à venda: compra a casa, guarda e tira coisas e escolhe onde acordar.
## A janela segue o mesmo estilo das conversas e dos menus.

const Vitrine := preload("res://scripts/ui/vitrine.gd")
var _memoria := {}
var id := ""
var predio: Building
## Ponto onde o personagem acorda quando mora aqui (posição no mundo).
var acordar := Vector2.ZERO
var player: Player
var _camada: CanvasLayer
var _col: VBoxContainer
var _aba := "itens"
var _aviso := ""
var _placa: Node2D
var _t := 0.0


func _ready() -> void:
	add_to_group("casas")
	HouseStore.carregar()
	# placa na porta, para a casa ser encontrada da rua
	_placa = Node2D.new()
	_placa.z_index = 20
	_placa.material = DayNight.aceso()  # legível à noite
	_placa.top_level = true
	_placa.global_position = Iso.to_screen(predio.porta(0.1))
	_placa.draw.connect(_desenhar_placa)
	add_child(_placa)


func jogador_dentro() -> bool:
	if player == null:
		return false
	return Rect2(predio.og, predio.rect.size).grow(-0.1).has_point(Iso.to_grid(player.global_position))


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.3
		queue_redraw()
		_placa.queue_redraw()
	if _camada != null and (player == null or player.dead or Rules.gdist(global_position, player.global_position) > 4.5):
		fechar()


func _texto(onde: CanvasItem, y: float, txt: String, cor: Color, tam := 13) -> void:
	var f := ThemeDB.fallback_font
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	onde.draw_string_outline(f, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color.BLACK)
	onde.draw_string(f, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	if not jogador_dentro():
		return
	_texto(self, -62.0, "Baú de casa" if HouseStore.tem(id) else "Casa à venda · toque no baú", UiKit.TITULO)


func _desenhar_placa() -> void:
	if player == null or jogador_dentro() or Rules.gdist(_placa.global_position, player.global_position) > 9.0:
		return
	var c: Array = HouseStore.dados(id)
	if HouseStore.tem(id):
		_texto(_placa, -118.0, "Sua casa · %s" % c[0], Color(0.65, 1.0, 0.65))
	else:
		_texto(_placa, -118.0, "%s · À venda por %d ouro" % [c[0], int(c[1])], UiKit.MOEDA)


# ------------------------------------------------------------ janela
func abrir(p: Player) -> void:
	player = p
	_aviso = ""
	if _camada != null:
		_render()
		return
	NpcDialog.talking = true
	_camada = CanvasLayer.new()
	_camada.layer = 5
	add_child(_camada)
	var minha: bool = HouseStore.tem(id)
	_col = UiKit.montar_janela(_camada, Vector2(900, 560) if minha else Vector2(560, 380), fechar)
	_render()


func fechar() -> void:
	if _camada == null:
		return
	NpcDialog.talking = false
	_camada.queue_free()
	_camada = null
	_col = null


func _unhandled_input(ev: InputEvent) -> void:
	if _camada != null and ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func _fazer(msg: String) -> void:
	_aviso = msg
	_render()


func _render() -> void:
	if _col == null:
		return
	for f in _col.get_children():
		f.queue_free()
	var c: Array = HouseStore.dados(id)
	_col.add_child(UiKit.cabeca(str(c[0])))
	if not HouseStore.tem(id):
		_a_venda(c)
		return
	(_col.get_parent() as Control).custom_minimum_size = Vector2(900, 560).min(get_viewport().get_visible_rect().size - Vector2(24, 24))
	_col.add_child(UiKit.abas([["itens", "Equipamentos"], ["saque", "Materiais"], ["ouro", "Ouro"], ["correio", "Correio" + (" (%d)" % _cartas() if _cartas() > 0 else "")]], _aba, func(a: String):
		if a == "correio":
			_correio()
			return
		_aba = a
		_aviso = ""
		_render()))
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", 8)
	var l := UiKit.label(_aviso if _aviso != "" else ("Baú sem limite · %d itens e %d pilhas guardados" % [HouseStore.itens.size(), HouseStore._pilhas(HouseStore.saque)] if HouseStore.ilimitado() else "Baú: %d de %d espaços" % [HouseStore.usados(), HouseStore.capacidade()]), 13, UiKit.EMBER if _aviso != "" else UiKit.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faixa.add_child(l)
	if player.casa == id:
		faixa.add_child(UiKit.label("Você acorda aqui", 13, Color(0.65, 1.0, 0.65)))
	else:
		faixa.add_child(UiKit.botao("Acordar nesta casa", func():
			player.casa = id
			player.save()
			_fazer("Pronto: você passa a acordar aqui."), 13))
	if _aba == "itens" or _aba == "saque":
		var q: int = HouseStore.quantos_guarda(player, _aba == "itens")
		var bt := UiKit.botao("Guardar tudo (%d)" % q if q > 0 else "Guardar tudo", func(): _fazer(HouseStore.guardar_tudo(player, _aba == "itens")), 14, true)
		bt.disabled = q == 0
		bt.tooltip_text = "Leva para o baú tudo o que está na mochila e não está vestido." if _aba == "itens" else "Leva para o baú todos os materiais. Comida, água e poções ficam com você."
		faixa.add_child(bt)
	_col.add_child(faixa)
	match _aba:
		"itens": _vitrine(_itens(), "Nada guardado e nada solto na mochila.")
		"saque": _vitrine(_materiais(), "Nenhum material guardado nem na mochila.")
		"ouro": _ouro()


## Cartas à espera, segundo a última resposta do servidor.
func _cartas() -> int:
	return int(load("res://scripts/game/cidade_viva.gd").geral.get("cartas", 0))


## O correio também chega no baú de casa: a mesma janela da agência, com a opção de pôr direto no baú.
func _correio() -> void:
	var p = load("res://scripts/ui/cidade_painel.gd").inst
	if p != null:
		fechar()
		p.abrir("correio", ["correio", "amigos"], true)


func _a_venda(c: Array) -> void:
	var folha := PanelContainer.new()
	folha.add_theme_stylebox_override("panel", UiKit.pergaminho())
	folha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(folha)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	folha.add_child(v)
	var presente: bool = id == HouseStore.CASA_PRESENTE and HouseStore.quest_casa_aceita(player)
	var textos := ["Baú com %d espaços, dividido entre todos os seus personagens neste aparelho. Você também pode acordar aqui." % int(c[2]),
		"Presente do templo: Lira pediu que esta casa fosse sua, sem custo." if presente else "Preço: %s de ouro. Você tem %s." % [Vitrine.milhar(int(c[1])), player.Posses.texto_ouro(player)]]
	if _aviso != "":
		textos.append(_aviso)
	for tx: String in textos:
		var l := UiKit.label(tx, 15, UiKit.PAPEL if tx != _aviso else UiKit.RUIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	if presente:
		_col.add_child(UiKit.botao("Receber a casa (grátis)", func(): _fazer(HouseStore.receber_presente(player, id)), 15, true))
	else:
		_col.add_child(UiKit.botao("Comprar por %s de ouro" % Vitrine.milhar(int(c[1])), func(): _fazer(HouseStore.comprar(player, id)), 15, true))


func _vitrine(lista: Array, vazio: String) -> void:
	if not _memoria.has(_aba):
		_memoria[_aba] = {}
	var v := Vitrine.new()
	v.vazio = vazio
	v.em_secoes = true
	_col.add_child(v)
	v.montar(lista, player, _memoria[_aba])


func _itens() -> Array:
	var out := []
	for iid in HouseStore.itens:
		var s := str(iid)
		var it := ItemDB.get_item(s)
		if it != null:
			out.append({"id": "b:" + s, "nome": it.display_name, "item": it, "grupo": "No baú", "rotulo": "no baú", "acoes": [["Pegar", func(): _fazer(HouseStore.pegar_item(player, s)), true]]})
	var vestidos: Array = player.equipment.to_ids().values()
	for iid in player.bag:
		var s := str(iid)
		var it := ItemDB.get_item(s)
		if it != null and not vestidos.has(s):
			out.append({"id": "m:" + s, "nome": it.display_name, "item": it, "grupo": "Na mochila", "rotulo": "comigo", "acoes": [["Guardar", func(): _fazer(HouseStore.guardar_item(player, s)), true]]})
	return out


## Com o vendedor contratado, cada material do baú pode ir para o leilão.
func _venda(s: String) -> Array:
	var Emp = load("res://scripts/game/empregados.gd")
	if not Emp.contratado(player, "vendedor"):
		return []
	return [["Não vender" if Emp.a_venda(player).has(s) else "Vender no leilão", func():
		Emp.marcar_venda(player, s)
		_fazer(""), false]]


func _materiais() -> Array:
	var out := []
	for k in HouseStore.saque:
		var s := str(k)
		out.append({"id": "b:" + s, "nome": Loot.nome(s), "loot": s, "q": int(HouseStore.saque[k]), "grupo": "No baú", "rotulo": "no baú", "texto": "%d no baú, %d com você." % [int(HouseStore.saque[k]), int(player.loot.get(s, 0))], "acoes": [["Pegar", func(): _fazer(HouseStore.pegar_saque(player, s)), true]] + _venda(s)})
	for k in player.loot:
		var s := str(k)
		out.append({"id": "m:" + s, "nome": Loot.nome(s), "loot": s, "q": int(player.loot[k]), "grupo": "Na mochila", "rotulo": "comigo", "texto": "%d com você, %d no baú." % [int(player.loot[k]), int(HouseStore.saque.get(s, 0))], "acoes": [["Guardar", func(): _fazer(HouseStore.guardar_saque(player, s)), true]]})
	return out


func _ouro() -> void:
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 12)
	lados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(lados)
	for lado in [["Com você", player.gold, "Guardar", 1], ["No baú", HouseStore.ouro, "Tirar", -1]]:
		var q := PanelContainer.new()
		q.add_theme_stylebox_override("panel", UiKit.quadro(20.0))
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lados.add_child(q)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		q.add_child(v)
		v.add_child(UiKit.cabeca(str(lado[0]), 17))
		var moeda := Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 84)
		v.add_child(moeda)
		var l := UiKit.label(Vitrine.milhar(int(lado[1])), 24, UiKit.MOEDA, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var folga := Control.new()
		folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(folga)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		for n in [100, 1000, 10000, int(lado[1])]:
			var quanto: int = n
			var sinal: int = lado[3]
			var b := UiKit.botao("%s tudo" % lado[2] if h.get_child_count() == 3 else Vitrine.milhar(quanto), func():
				HouseStore.mover_ouro(player, quanto * sinal)
				_fazer(""), 13, h.get_child_count() == 3)
			b.disabled = int(lado[1]) <= 0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(b)
		v.add_child(h)
