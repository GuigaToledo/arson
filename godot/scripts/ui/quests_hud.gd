extends VBoxContainer
## Missões embaixo do minimapa. Tocar numa delas liga uma seta no minimapa (e no mapa grande)
## apontando para o objetivo; tocar de novo desliga. O botão de cima recolhe e abre a lista (a escolha fica salva).
## Sem class_name: quem usa faz preload.

var player: Player
## "caca", "mochila" ou "" (nenhuma seguida).
var seguindo := ""
var botoes := {}
var _auto := false
var cabeca: Button
const Tut := preload("res://scripts/game/tutorial.gd")
const Exclama := preload("res://scripts/character/exclama_npc.gd")


## "!" amarelo em quem tem missão agora (a quest em sequência e a recepcionista da guilda).
func _marcar() -> void:
	var quem: String = Tut.npc_alvo(player)
	var elyra_livre: bool = player.task.is_empty() or Quests.completa(player.task, player)
	for n in get_tree().get_nodes_in_group("npcs"):
		var ex: Node = n.get_node_or_null("Exclama")
		var tem: bool = (quem != "" and str(n.display_name).begins_with(quem)) or (n.role == "elfa" and elyra_livre)
		if ex == null:
			if not tem:
				continue
			ex = Exclama.new()
			ex.name = "Exclama"
			n.add_child(ex)
		ex.visible = tem


func _init() -> void:
	add_to_group("quests_hud")
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabeca = Button.new()
	cabeca.focus_mode = Control.FOCUS_NONE
	cabeca.visible = false
	cabeca.size_flags_horizontal = Control.SIZE_SHRINK_END
	cabeca.custom_minimum_size = Vector2(0, 22)
	cabeca.add_theme_font_size_override("font_size", 10)
	cabeca.add_theme_stylebox_override("normal", UiKit.inner(Color(UiKit.NOITE2, 0.88), UiKit.FIO, 6, 5))
	cabeca.add_theme_stylebox_override("hover", UiKit.inner(Color(UiKit.REALCE, 0.95), UiKit.FIO_LUZ, 6, 5))
	cabeca.add_theme_stylebox_override("pressed", UiKit.inner(Color(UiKit.APERTO, 1.0), UiKit.FIO_LUZ, 6, 5))
	cabeca.pressed.connect(recolher)
	add_child(cabeca)


## Recolhe ou abre a lista das missões.
func recolher() -> void:
	Settings.missoes_fechadas = not Settings.missoes_fechadas
	Settings.save()
	atualizar()


## "Missões –" com a lista aberta, "Missões (2) +" recolhida; dourado quando há missão cumprida esperando.
func _cabecalho(quantas: int) -> void:
	cabeca.visible = quantas > 0
	var fechada := Settings.missoes_fechadas
	var pronta: bool = fechada and ((not player.task.is_empty() and Quests.completa(player.task, player)) or bool(player.mochila_missao.get("feito", false)))
	var t := ("Missão cumprida!  +" if pronta else "Missões (%d)  +" % quantas) if fechada else "Missões  –"
	if cabeca.text == t:
		return
	cabeca.text = t
	cabeca.size = Vector2.ZERO
	cabeca.tooltip_text = "Mostrar as missões" if fechada else "Recolher as missões"
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		cabeca.add_theme_color_override(c, UiKit.MOEDA if pronta else UiKit.TITULO)


func _botao(chave: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(206, 26)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.add_theme_font_size_override("font_size", 10)  # 20% menor que os 12 de antes
	b.icon = load("res://assets/itens/mat/hud_%s.png" % chave)
	b.add_theme_constant_override("icon_max_width", 22)
	b.add_theme_constant_override("h_separation", 6)
	b.pressed.connect(seguir.bind(chave))
	# o quanto falta, numa barra fina no pé do quadro
	var pr := ProgressBar.new()
	pr.name = "Barra"
	pr.show_percentage = false
	pr.max_value = 1.0
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.add_theme_stylebox_override("background", UiKit.inner(Color(0.03, 0.02, 0.02, 0.9), UiKit.FIO, 2, 0))
	pr.add_theme_stylebox_override("fill", UiKit.inner(UiKit.ARCANO, UiKit.FIO, 2, 0))
	pr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pr.offset_left = 9
	pr.offset_right = -9
	pr.offset_top = -10
	pr.offset_bottom = -6
	b.add_child(pr)
	add_child(b)
	botoes[chave] = b
	return b


func _vestir(b: Button, ativa: bool) -> void:
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBox = UiKit.quadro(9.0)
		sb.set("tom_fundo", Color(2.4, 2.0, 3.0, 0.96) if ativa else Color(1, 1, 1, 0.88))
		sb.set("tom", Color.WHITE if ativa or st == "hover" else Color(0.74, 0.76, 0.84))
		sb.content_margin_bottom = 12.0
		b.add_theme_stylebox_override(st, sb)
	var cor := UiKit.TEXTO if ativa else UiKit.TITULO
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, cor)
	b.set_meta("ativa", ativa)


var _ult := {}  # chave -> instante (ms) do último toque


## Um toque liga/desliga a seta; dois toques seguidos fazem o personagem andar até o objetivo.
func seguir(chave: String) -> void:
	var agora := Time.get_ticks_msec()
	if agora - int(_ult.get(chave, -100000)) < 450:
		_ult[chave] = -100000
		seguindo = chave
		atualizar()
		andar()
		return
	_ult[chave] = agora
	seguindo = "" if seguindo == chave else chave
	atualizar()


## Anda sozinho até o objetivo seguido. Devolve "" ou o motivo de não ir.
func andar() -> String:
	var a := alvo()
	if a == Vector2.INF:
		player._msg("Nada para ir agora.", UiKit.AVISO)
		return "sem destino"
	var bichos := _bichos(_tipo_seguido())
	if bichos.is_empty():
		return player.ir_para(a)
	# caçada: vai ao grupo que chega mais rápido e para perto, já com visão do monstro
	return player.ir_para(a, {"alvos": bichos, "perto": 4.0, "rever": func():
		var l := _bichos(_tipo_seguido())
		if l.is_empty() and alvo() != Vector2.INF:
			andar.call_deferred()   # completou no caminho: volta para quem deu a missão
		return l})


## O monstro da missão seguida ("" = a missão é falar com alguém, ou já foi cumprida).
func _tipo_seguido() -> String:
	if seguindo == "caca" and not player.task.is_empty() and not Quests.completa(player.task, player):
		return str(player.task.type)
	if seguindo == "mochila" and not player.mochila_missao.is_empty() and not bool(player.mochila_missao.feito):
		return str(player.Mochilas.missao(int(player.mochila_missao.ordem)).get("chefe", ""))
	return ""


## Na missão da mochila, o mesmo chefe em nível baixo (ele vive em mais de um lugar) não serve.
func _fraco(m) -> bool:
	return seguindo == "mochila" and not player.mochila_missao.is_empty() and not player.Mochilas.vale(int(player.mochila_missao.ordem), m.mtype, int(m.level))


## Onde há monstros desse tipo: os vivos; se todos caíram, onde renascem. Um por grupo (uns 6 tiles).
func _bichos(tipo: String) -> Array:
	if tipo == "":
		return []
	var vivos := {}
	var casas := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.mtype != tipo or m.reserva or _fraco(m):
			continue
		if not m.dead:
			vivos[Vector2i((Iso.to_grid(m.global_position) / 6.0).floor())] = m.global_position
		casas[Vector2i((Iso.to_grid(m.home) / 6.0).floor())] = m.home
	return vivos.values() if not vivos.is_empty() else casas.values()


## As missões abertas: chave -> texto.
func _textos() -> Dictionary:
	var out := {}
	if not player.task.is_empty():
		out["caca"] = Quests.hud(player.task, player)
	var mm: Dictionary = player.mochila_missao
	if not mm.is_empty():
		out["mochila"] = "Chefe: volte até Elyra" if bool(mm.feito) else "Chefe: derrote %s" % player.Mochilas.nome_chefe(int(mm.ordem))
	var tt: String = Tut.texto(player)
	if tt != "":
		out["tut"] = tt
	return out


func atualizar() -> void:
	if player == null:
		return
	Tut.conferir(player)
	_marcar()
	var textos := _textos()
	if not _auto and textos.has("tut"):
		_auto = true
		seguindo = "tut"
	if not textos.has(seguindo):
		seguindo = ""
	_cabecalho(textos.size())
	for chave in ["caca", "mochila", "tut"]:
		var b: Button = botoes.get(chave)
		if not textos.has(chave) or Settings.missoes_fechadas:
			if b != null:
				b.visible = false
			continue
		if b == null:
			b = _botao(chave)
		var t: String = ("» " if seguindo == chave else "") + str(textos[chave])
		if seguindo == chave:
			var al := alvo()
			if al != Vector2.INF:
				t += "\nDistância: %d passos · toque 2x para ir" % int(Iso.to_grid(player.global_position).distance_to(Iso.to_grid(al)))
		if b.text != t:
			b.text = t
			b.size = Vector2.ZERO
		b.visible = true
		(b.get_node("Barra") as ProgressBar).value = _quanto(chave)
		if not b.has_meta("ativa") or bool(b.get_meta("ativa")) != (seguindo == chave):
			_vestir(b, seguindo == chave)


## De 0 a 1: quanto da missão já foi.
func _quanto(chave: String) -> float:
	match chave:
		"caca":
			var tk: Dictionary = player.task
			var caca := 0 if str(tk.get("kind", "matar")) == "coletar" else int(tk.get("need", 1))
			var precisa := float(caca + Quests.pede(tk))
			return clampf((mini(int(tk.get("count", 0)), caca) + mini(Quests.juntou(tk, player), Quests.pede(tk))) / maxf(1.0, precisa), 0.0, 1.0)
		"mochila":
			return 1.0 if bool(player.mochila_missao.get("feito", false)) else 0.0
	if player.Vila.ativa(player):
		return float(player.Vila.n_passo(player)) / player.Vila.total(player)
	return float(Tut.passo(player)) / Tut.PASSOS


## Posição no mundo do objetivo seguido (Vector2.INF = nada a mostrar).
func alvo() -> Vector2:
	if player == null or seguindo == "":
		return Vector2.INF
	if seguindo == "tut":
		if player.Vila.ativa(player):
			return player.Vila.alvo(player, get_tree())
		if Tut.passo(player) == 0 and Tut.tem(player, "quest_casa"):
			for c in get_tree().get_nodes_in_group("casas"):
				if c.id == HouseStore.CASA_PRESENTE:
					return c.global_position
			return Vector2.INF
		var quem: String = Tut.npc_alvo(player)
		for n in get_tree().get_nodes_in_group("npcs"):
			if quem != "" and str(n.display_name).begins_with(quem):
				return n.global_position
		return Vector2.INF
	var feito := false
	var tipo := ""
	if seguindo == "caca":
		if player.task.is_empty():
			return Vector2.INF
		feito = Quests.completa(player.task, player)
		tipo = str(player.task.type)
	else:
		if player.mochila_missao.is_empty():
			return Vector2.INF
		feito = bool(player.mochila_missao.feito)
		tipo = str(player.Mochilas.missao(int(player.mochila_missao.ordem)).get("chefe", ""))
	if feito:
		for n in get_tree().get_nodes_in_group("npcs"):
			if n.role == "elfa":
				return n.global_position
		return Vector2.INF
	# o bicho vivo mais perto; se todos caíram, onde ele renasce
	var vivo := Vector2.INF
	var casa := Vector2.INF
	var d_vivo := INF
	var d_casa := INF
	var eu := player.global_position
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.mtype != tipo or m.reserva or _fraco(m):
			continue
		if not m.dead:
			var d: float = eu.distance_squared_to(m.global_position)
			if d < d_vivo:
				d_vivo = d
				vivo = m.global_position
		var dc: float = eu.distance_squared_to(m.home)
		if dc < d_casa:
			d_casa = dc
			casa = m.home
	return vivo if vivo != Vector2.INF else casa
