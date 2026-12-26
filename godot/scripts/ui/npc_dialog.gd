## Parte 3 de 3 de npc_dialog.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name NpcDialog
extends "res://scripts/ui/npc_dialog_p2.gd"


func _sell_all() -> void:
	var g := 0
	if _loja() == "mercador":
		# a comida fica na mochila: só a padaria compra
		for k in player.loot.keys():
			if Comida.eh(str(k)) or Loot.eh_confeccao(str(k)):
				continue  # confecção só se vende bloco a bloco, à mão
			g += int(player.loot[k]) * Loot.preco(str(k))
			player.loot.erase(k)
	var quantos := 0
	if _confirmando:
		for id in _equips_do_lote():
			g += player.preco_de_venda(ItemDB.get_item(id))
			player.bag.erase(id)
			quantos += 1
	_confirmando = false
	player.gold += g
	player.save()
	_render("Levo tudo%s! Aqui estão %d de ouro." % ["" if quantos == 0 else " e mais %d equipamentos" % quantos, g])


func _buy(kind: String, q: int) -> void:
	var cost := q * preco_pocao()
	if not _pagar("Isso", cost, func():
		if kind == "hp":
			player.hp_pot += q
		else:
			player.mp_pot += q
		return true):
		return
	_render("Aqui estão %d poção(ões) de %s. Boa caçada!" % [q, "vida" if kind == "hp" else "mana"])


func _quest_casa() -> void:
	HouseStore.carregar()
	if not HouseStore.donas.is_empty():
		# quem já tem casa pula o passo da casa e segue para a próxima etapa
		for f in ["quest_casa", "quest_casa_ok"]:
			if not player.ferramentas.has(f):
				player.ferramentas.append(f)
		player.save()
		_render("Você já tem uma casa. Que ela te abrigue bem. Agora procure Borin, o Ferreiro: ele tem as ferramentas dos ofícios para você.")
		return
	if not player.ferramentas.has("quest_casa"):
		player.ferramentas.append("quest_casa")
		player.save()
	_render("O templo cuida de quem chega. Vá até a Casa do Beco, nas moradas, perto do portão oeste: o baú na porta é seu. Toque nele e a casa será sua, sem custo. A missão aparece no canto da tela.")


func _cure() -> void:
	player.hp = player.max_hp
	player.mp = player.max_mp
	SpellFx.heal(player.get_parent(), player.global_position)
	_render("Suas feridas se fecham e sua mente clareia.")


## Missão de Chefe: separada das de caça, uma por vez, na ordem.
func _missao_mochila() -> void:
	var Mo = player.Mochilas
	if player.entregar_mochila():
		_render("Merecida! %s: agora você carrega %d espaços." % [Mo.nome(player.mochila, player.vocacao), player.espacos()])
		return
	if player.mochila_missao.is_empty():
		var motivo: String = player.aceitar_mochila()
		if motivo != "":
			_render(motivo)
			return
	var o: int = player.mochila_missao.ordem
	var m: Dictionary = Mo.missao(o)
	_render("Para ganhar a %s (%d espaços), derrote %s em %s e volte aqui." % [Mo.nome(o, player.vocacao), Mo.espacos(o), Mo.nome_chefe(o), str(m.onde)])


## Experiência e ouro que a tarefa paga hoje.
func _ganho(tk: Dictionary) -> Array:
	var xp: int
	var g: int
	if tk.has("xp"):
		xp = int(tk.xp)
		g = int(tk.ouro)
	else:  # tarefa antiga, de antes das missões da guilda
		var mt: Dictionary = Monster.TYPES[tk.type]
		xp = int(round(float(mt.xp) * int(tk.need) * 1.5))
		g = int(tk.need) * int(mt.gold[1])
	# missões de monstros que no continente aparecem em níveis altos acompanham quem entrega
	var ref := mini(player.level, int(Monster.TYPES.get(str(tk.type), {}).get("nivel", 1)) * 3)
	return [maxi(xp, int(Rules.mon_xp(ref) * int(tk.need) * 0.6)), maxi(g, ref * int(tk.need))]


## A missão oferecida fica a mesma enquanto não for aceita (as repetíveis são sorteadas).
func _proxima() -> Dictionary:
	if _oferta.is_empty():
		_oferta = Quests.proxima(player.quests_done, player.quests_ilhas, player.level)
	return _oferta


func _task() -> void:
	var tk: Dictionary = player.task
	if tk.is_empty() and not player.premios.is_empty():
		_render("Antes de um novo pedido, escolha a sua recompensa.")
		return
	if tk.is_empty():
		var q := _proxima()
		if q.is_empty():
			_render("Não tenho missões por enquanto.")
			return
		if player.level < int(q.min):
			_render("Ainda não tenho nada seguro para você. Volte com nível %d (você está no %d)." % [int(q.min), player.level])
			return
		player.task = Quests.tarefa_de(q)
		_oferta = {}
		player.save()
		_render("%s\n%s" % [str(q.titulo), Quests.briefing(player.task)])
	elif Quests.completa(tk, player):
		var ganho := _ganho(tk)
		var xp: int = ganho[0]
		var g: int = ganho[1]
		# entrega o que a missão pede: primeiro da mochila, o resto do baú
		var leva := {}
		if Quests.pede(tk) > 0:
			leva[str(tk.item)] = mini(Quests.pede(tk), Posses.quantos(player, str(tk.item)))
		if not Posses.trocar(player, 0, leva, func():
			player.task = {}
			player.quests_done += 2 if Quests.mista(tk) else 1
			if bool(tk.get("fila_ilhas", false)):
				player.quests_ilhas += 1
			player.gain_xp(xp, g, "Elyra")
			if player.quests_done % ItemRewards.A_CADA == 0:
				player.premios = ItemRewards.ofertas(player)
			return true):
			return
		var premio := player.quests_done % ItemRewards.A_CADA == 0
		_render("Muito bem! Tome %d de experiência e %d de ouro.%s" % [xp, g, " E escolha uma recompensa especial." if premio else ""])
	else:
		_render("Progresso: %s\n%s" % [Quests.hud(tk, player), Quests.briefing(tk)])


# ------------------------------------------------------------ tela
const PAPEIS := {"oficios": "Casa dos Ofícios", "peixaria": "Peixaria do porto", "mercador": "Mercador", "botica": "Botica", "joalheiro": "Joalheria", "ferreiro": "Mestre da forja", "tecelagem": "Tecelagem", "padaria": "Padaria", "biblioteca": "Biblioteca", "papelaria": "Papel e livros", "lenhador": "Serraria", "druida": "Varinhas e encantos"}


func _abas() -> Array:
	match _loja():
		"mercador": return [["pocoes", "Poções"], ["itens", "Relíquias de chefes"], ["vender", "Vender"]]
		"botica": return [["pocoes", "Poções"]]
		"oficios": return [["gente", "Contratar"]]
		"joalheiro": return [["itens", "Comprar"], ["oficio", "Ferramentas"], ["vender", "Vender"]]
		"padaria", "lenhador", "tecelagem", "peixaria": return [["itens", "Comprar"], ["vender", "Vender"]]
		"ferreiro": return [["itens", "Comprar"], ["oficio", "Ferramentas"], ["vender", "Vender"]]
		"papelaria": return [["itens", "Comprar"], ["oficio", "Aula"], ["vender", "Vender"]]
		"biblioteca", "druida": return [["itens", "Comprar"], ["oficio", "Aulas"], ["vender", "Vender"]]
	if npc.guarda:
		return [["onde", "Onde fica"]]
	if npc.role == "elfa":
		var a := [["missao", "Caçada"]]
		if player.mochila < player.Mochilas.QUANTAS:
			a.append(["chefe", "Missão de chefe"])
		a.append(["premios", "Recompensas%s" % (" (!)" if not player.premios.is_empty() else "")])
		return a
	return []


func _subtitulo() -> String:
	if _loja() != "":
		return str(PAPEIS.get(_loja(), ""))
	if npc.guarda:
		return "Guarda da cidade"
	return str({"elfa": "Guilda dos Aventureiros", "rei": "Regente", "sacerdotisa": "Templo da luz"}.get(npc.role, "Morador"))


const VILA_FALAS := {
	"Gonçalo": "Então é você, %s! A forja é sua: o que sair dela, você veste. Toma as ferramentas de todos os ofícios.",
	"Isaura": "Olá, %s. O tear, a mesa de corte e o curtume estão livres. Capricha nas costuras!",
	"Zeca": "Fala, %s! Traga as toras que a serra faz o resto. Compro madeira também.",
	"Dora": "Bem-vindo à escola, %s. Aqui se junta a varinha e se faz papel e livro.",
	"Nilo": "Peixe fresco, %s! O forno está quente: traga o seu e a gente assa.",
	"Âmbar": "Olá, %s! Anel, amuleto e foco se fazem nesta bancada. Só falta a gema.",
}


func _saudacao(nm: String) -> String:
	match str(npc.get_meta("vila", "")):
		"chefe":
			if player.Vila.eh(player, "fim"):
				return "Você salvou a vila, %s! Leve isto, com a nossa gratidão. O Raul já preparou o barco: na cidade vão precisar de alguém assim." % nm
			if player.Vila.eh(player, "tome"):
				return "Seja bem-vindo ao Cais Velho, %s! Aqui todo mundo pesca, planta e forja. Eu ensino você a se virar antes de ir para a cidade." % nm
			return "O quadro no alto da tela diz o que fazer agora, %s. A seta dourada mostra o caminho." % nm
		"barco":
			return "Quando quiser ir para a cidade é só falar, %s. A maré está boa." % nm
	if _loja() != "":
		if VILA_FALAS.has(npc.display_name.get_slice(",", 0)):
			return str(VILA_FALAS[npc.display_name.get_slice(",", 0)]) % nm
		return str(Lojas.SAUDACAO[_loja()]) % nm
	match npc.role:
		"elfa": return "Bem-vindo à Guilda dos Aventureiros, %s! Eu sou a Elyra, cuido do balcão." % nm
		"rei": return "Aproxime-se, %s." % nm
		"morador": return ("Precisa de informação, %s? Diga o que procura e eu mostro o caminho." if npc.guarda else "Olá, %s.") % nm
	return "Que a luz te guarde, %s. As missões de caça ficam com a Elyra, na Guilda." % nm


func _render(say: String) -> void:
	if _col == null or npc == null:
		return
	for c in _col.get_children() + _lado.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var nm := player.display_name if player.display_name != "" else Chars.nome
	var abas := _abas()
	if not abas.is_empty() and not abas.any(func(a): return a[0] == _tab):
		_tab = str(abas[0][0])
	_coluna_do_npc()
	_fala(say if say != "" else _saudacao(nm), say != "")
	if abas.size() > 1:
		var bts := []
		for a in abas:
			var chave: String = a[0]
			bts.append(UiKit.aba_botao(str(a[1]), func():
				_confirmando = false
				_confirmar_item = ""
				_tab = chave
				_render(""), _tab == chave))
		var fila := _linha(bts)
		fila.set_meta("foco_abas", true)
		_col.add_child(fila)
	if _loja() != "":
		_pagina_da_loja()
	elif npc.role == "elfa":
		match _tab:
			"missao": _ficha_cacada()
			"chefe": _ficha_chefe()
			"premios": _pagina_premios()
	elif npc.guarda:
		_pagina_onde()
	elif npc.role == "rei":
		_ficha_rei(nm)
	elif npc.role != "morador":
		_ficha_templo()


## Moradores que abrem uma parte do painel da cidade: [aba, texto do botão].
const SERVICOS := {"Anselmo": ["correio", "Correio"], "Lívia": ["feira", "Ver a feira"], "Matias": ["feira", "Ver a feira"],
	"Tarek": ["mural", "Encomendas do dia"], "Lorde Aldric": ["obra", "Obra da cidade"], "Caetano": ["arena", "Arena"]}
## O que o guarda sabe ensinar: quem cuida de cada coisa, na cidade e na vila do treinamento.
const ONDE := [["Elyra", "Guilda", "Caçadas, missões de chefe, recompensas e guildas de jogadores."], ["Lorde Aldric", "Castelo", "O título de Primordial e a obra da cidade."],
	["Lira", "Templo", "Cura de graça e a sua primeira casa."], ["Brann", "Mercado", "Compra de tudo; vende poções e relíquias de chefes."], ["Borin", "Ferraria", "Armas, armaduras de metal e a forja."],
	["Joana", "Tecelagem", "Roupas, capas e tecidos."], ["Rubi", "Joalheria", "Anéis, amuletos, gemas e a bancada de joias."], ["Selene", "Botica", "Poções de vida e de mana."],
	["Aveline", "Druida", "Varinhas: juntar com a pedra e encantar."], ["Corvin", "Biblioteca", "Livros de magia, grimórios e tomos."], ["Zaira", "Papelaria", "Papel, livros e a plantação de papiro."],
	["Tobias", "Serraria", "Madeira, machados e o corpo da varinha."], ["Dona Berta", "Padaria", "Pão, torta e ensopado."], ["Iara", "Peixaria", "Vara, peixe e o forno."], ["Anselmo", "Correio", "Cartas, ouro e itens para outros jogadores."],
	["Lívia", "Feira", "Venda as suas coisas numa barraca."], ["Tarek", "Encomendas", "Os pedidos do dia, que rendem reputação."], ["Caetano", "Arena", "Ondas de monstros e o placar dos melhores."],
	["Otília", "Casa dos Ofícios", "Contrate quem cuide da plantação, das aranhas, da mina, da cozinha, da pesca e da casa."],
	["Breno", "Estábulo", "Cavalos e montarias."], ["Marlon", "Porto", "O barco para a Vila do Cais Velho."],
	["Mestre Tomé", "Chefe da vila", "Ensina quem está começando."], ["Gonçalo", "Forja da vila", "Armas e ferramentas."], ["Isaura", "Costura da vila", "Roupas e couro."], ["Zeca", "Serraria da vila", "Madeira."],
	["Dora", "Escola da vila", "Varinha, papel e livro."], ["Nilo", "Peixaria da vila", "Peixe e forno."], ["Âmbar", "Joias da vila", "Anel, amuleto e foco."], ["Raul", "Barco", "A viagem até a cidade."]]


func _da_cidade(aba: String) -> void:
	close()
	var p = load("res://scripts/ui/cidade_painel.gd").inst
	if p != null:
		p.abrir(aba, [aba])


## Guarda: a lista de quem cuida de quê, deste lado do mar, com o caminho até lá.
func _pagina_onde() -> void:
	var rolo := ScrollContainer.new()
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_col.add_child(rolo)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	rolo.add_child(v)
	var na_vila: bool = player.Vila.na_ilha(Iso.to_grid(npc.global_position))
	var gente := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		if player.Vila.na_ilha(Iso.to_grid(n.global_position)) == na_vila:
			gente[str(n.display_name).get_slice(",", 0)] = n
	for o: Array in ONDE:
		var n: Node2D = gente.get(o[0])
		if n == null:
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.cartao(false, 9.0))
		v.add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		var t := VBoxContainer.new()
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_constant_override("separation", 0)
		h.add_child(t)
		t.add_child(UiKit.title("%s · %s" % [o[1], o[0]], 15))
		t.add_child(_texto(str(o[2]), 12, DIM))
		var b := UiKit.botao("Levar-me até lá", func():
			var alvo: Vector2 = n.global_position if is_instance_valid(n) else Vector2.INF
			close()
			if alvo != Vector2.INF:
				player.ir_para(alvo), 13, true)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)


func _coluna_do_npc() -> void:
	var r: Control = Retrato.new().preparar(npc.body_path)
	r.custom_minimum_size = Vector2(168, 210)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lado.add_child(r)
	var n := UiKit.title(npc.display_name, 18)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 176
	_lado.add_child(n)
	var s := UiKit.label(_subtitulo(), 13, DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lado.add_child(s)
	if npc.role != "elfa" and _loja() != "" and player.CidadeViva.desconto(player) > 0.0:
		var dl := UiKit.label("%s · %d%% de desconto" % [player.CidadeViva.RANKS[player.CidadeViva.rank(player)][1], int(round(player.CidadeViva.desconto(player) * 100.0))], 12, UiKit.MOEDA)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lado.add_child(dl)
	_lado.add_child(UiKit.divisor())
	var bolsa := HBoxContainer.new()
	bolsa.alignment = BoxContainer.ALIGNMENT_CENTER
	bolsa.add_theme_constant_override("separation", 6)
	bolsa.add_child(Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 28))
	bolsa.add_child(UiKit.label(Vitrine.milhar(_ouro()), 17, UiKit.MOEDA, true))
	_lado.add_child(bolsa)
	if Posses.ouro_bau() > 0:
		var no_bau := UiKit.label("%s no baú" % Vitrine.milhar(Posses.ouro_bau()), 12, DIM)
		no_bau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lado.add_child(no_bau)
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lado.add_child(folga)
	if str(npc.get_meta("vila", "")) == "barco":
		_lado.add_child(UiKit.botao("Ir para a cidade", _barco.bind(true), 14, true))
	elif npc.display_name.begins_with("Marlon"):
		_lado.add_child(UiKit.botao("Ir à Vila do Cais Velho", _barco.bind(false), 14, true))
	if npc.role == "elfa":
		_lado.add_child(UiKit.botao("Conversar", _conversar_elfa, 14))
		_lado.add_child(UiKit.botao("Guilda de jogadores", _da_cidade.bind("guilda"), 14, true))
		_lado.add_child(UiKit.botao("Sobre a guilda", func(): _render(SOBRE_GUILDA), 14))
	elif not npc.falas.is_empty() or npc.role == "morador":
		_lado.add_child(UiKit.botao("Conversar", _conversar_morador, 14))
		var sv: Array = SERVICOS.get(npc.display_name.get_slice(",", 0), ["mural", "Mural da cidade"] if npc.guarda and not player.Vila.na_ilha(Iso.to_grid(npc.global_position)) else [])
		if not sv.is_empty():
			_lado.add_child(UiKit.botao(sv[1], _da_cidade.bind(sv[0]), 14, true))
	_lado.add_child(UiKit.botao("Até logo", close, 14))


## O que a pessoa diz, num pergaminho; a fala nova aparece letra por letra.
func _fala(t: String, nova: bool) -> void:
	var sozinha: bool = _abas().is_empty() and npc.role == "morador"
	var v := _folha(sozinha)
	var l := _texto(t, 19 if sozinha else 15, TINTA)
	if sozinha:
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		(v.get_parent() as Control).custom_minimum_size.y = 74
		v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(l)
	var Tut = load("res://scripts/game/tutorial.gd")
	var quem: String = Tut.npc_alvo(player)
	if quem != "" and Tut.ativa(player) and str(npc.display_name).begins_with(quem):
		v.add_child(_texto("Sua missão: %s" % str(Tut.texto(player)).replace("\n", " · "), 12, UiKit.AVISO))
	if nova:
		l.visible_characters = 0
		create_tween().tween_property(l, "visible_characters", t.length(), clampf(t.length() / 90.0, 0.15, 1.6))


func _pagina_da_loja() -> void:
	match _tab:
		"pocoes": _vitrine(_pocoes())
		"itens":
			match _loja():
				"padaria": _vitrine(_padaria())
				"lenhador": _vitrine(_lenhador())
				"peixaria": _vitrine(_peixaria())
				"papelaria": _vitrine(_papelaria(), "Cultive papiro para eu ter o que vender a você.")
				_: _vitrine(_a_venda_equip(), "Não há equipamentos à venda.")
		"oficio": _oficio()
		"gente": load("res://scripts/ui/gente_pagina.gd").montar(self)
		"vender":
			_venda_em_lote()
			if not _confirmando:
				_vitrine(_a_vender(), "Você não tem nada que eu compre." if _loja() != "mercador" else "Nada para vender. Cace criaturas: elas deixam peles, ossos, gosmas e mais.")


func _cabecalho_missao(tipo: String, titulo: String, texto: String) -> VBoxContainer:
	var f := _folha()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f.add_child(h)
	h.add_child(_bicho(tipo, Vector2(170, 190)))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)
	v.add_child(_texto(titulo, 21, UiKit.AVISO))
	v.add_child(_texto(texto, 14, TINTA2))
	return v


func _botao_final(v: Control, rotulo: String, cb: Callable, livre := true) -> void:
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(folga)
	var b := UiKit.botao(rotulo, cb, 16, true)
	b.custom_minimum_size = Vector2(230, 44)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.disabled = not livre
	v.add_child(b)


func _ficha_cacada() -> void:
	var tk: Dictionary = player.task
	if tk.is_empty() and not player.premios.is_empty():
		_servico("coroa", "Escolha a sua recompensa", "Antes de um novo pedido, fique com um dos prêmios guardados para você.", "Ver prêmios", func():
			_tab = "premios"
			_render(""))
		return
	var nova := tk.is_empty()
	var minimo := 0
	if nova:
		var q := _proxima()
		if q.is_empty():
			_folha().add_child(_texto("Não tenho missões por enquanto.", 16, TINTA))
			return
		minimo = int(q.min)
		tk = Quests.tarefa_de(q)
	var titulo := str(tk.get("titulo", "Caçada")).get_slice(": ", 1)
	var v := _cabecalho_missao(str(tk.type), titulo, Quests.briefing(tk))
	var coletar := str(tk.get("kind", "matar")) == "coletar"
	if not coletar:
		_objetivo(v, null, "Eliminar %s" % Quests.nome_monstro(str(tk.type)), int(tk.count), int(tk.need))
	if coletar or Quests.mista(tk):
		var precisa := int(tk.need) if coletar else int(tk.need_item)
		_objetivo(v, Vitrine.espaco({"loot": str(tk.item)}, 38), "Trazer %s%s" % [Loot.nome(str(tk.item)), Posses.marca(str(tk.item))], Quests.juntou(tk, player), precisa)
	var ganho := _ganho(tk)
	_paga(v, ganho[0], ganho[1])
	var falta := ItemRewards.A_CADA - player.quests_done % ItemRewards.A_CADA
	v.add_child(_texto("Falta%s %d entrega%s para um prêmio à sua escolha." % ["m" if falta > 1 else "", falta, "s" if falta > 1 else ""], 12, TINTA2))
	if nova:
		_botao_final(v, "Aceitar a caçada" if player.level >= minimo else "Volte no nível %d" % minimo, _task, player.level >= minimo)
	elif Quests.completa(tk, player):
		_botao_final(v, "Receber a recompensa", _task)
	else:
		_botao_final(v, "Levar-me até lá", _ir_para.bind("caca"))


func _ficha_chefe() -> void:
	var Mo = player.Mochilas
	var mm: Dictionary = player.mochila_missao
	var o: int = int(mm.ordem) if not mm.is_empty() else player.mochila + 1
	var m: Dictionary = Mo.missao(o)
	if m.is_empty():
		_folha().add_child(_texto("Você já venceu todos os chefes da lista.", 16, TINTA))
		return
	var v := _cabecalho_missao(str(m.chefe), Mo.nome_chefe(o), "Derrote %s em %s e volte aqui. Cada chefe vencido dá uma mochila maior." % [Mo.nome_chefe(o), str(m.onde)])
	_objetivo(v, null, "Derrotar %s" % Mo.nome_chefe(o), 1 if not mm.is_empty() and bool(mm.feito) else 0, 1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(Vitrine.espaco({"item": player.Mochilas.item(o, player.vocacao)} if player.Mochilas.item(o, player.vocacao) != null else {"mochila": o}, 56))
	h.add_child(_texto("%s\n%d espaços (você tem %d)" % [Mo.nome(o, player.vocacao), Mo.espacos(o), player.espacos()], 14, TINTA))
	v.add_child(h)
	if mm.is_empty():
		var nv := int(m.nivel)
		_botao_final(v, "Aceitar o desafio" if player.level >= nv else "Volte no nível %d" % nv, _missao_mochila, player.level >= nv)
	elif bool(mm.feito):
		_botao_final(v, "Receber a mochila", _missao_mochila)
	else:
		_botao_final(v, "Levar-me até lá", _ir_para.bind("mochila"))


## Fecha a conversa e anda até o objetivo, seguindo a seta do minimapa.
func _ir_para(chave: String) -> void:
	close()
	var qh = get_tree().get_first_node_in_group("quests_hud")
	if qh != null:
		qh.seguindo = chave
		qh.atualizar()
		qh.andar()


func _pagina_premios() -> void:
	if player.premios.is_empty():
		var falta := ItemRewards.A_CADA - player.quests_done % ItemRewards.A_CADA
		var f := _folha()
		f.alignment = BoxContainer.ALIGNMENT_CENTER
		f.add_child(_texto("A cada %d caçadas entregues você escolhe uma arma ou um livro do seu nível, com chance de vir raro ou épico." % ItemRewards.A_CADA, 16, TINTA))
		_objetivo(f, null, "Caçadas entregues", ItemRewards.A_CADA - falta, ItemRewards.A_CADA)
		return
	_vitrine(_premios())


## O regente: promoção a Primordial (nível 250), que dobra a regeneração, abre as magias primordiais e as ilhas.
func _ficha_rei(nm: String) -> void:
	var titulo := player.titulo_primordial()
	var f := _folha()
	f.add_child(_texto("Título de %s" % titulo, 22, UiKit.AVISO))
	if player.mago_real:
		f.add_child(_texto("%s %s, as magias primordiais respondem a você. Use-as com sabedoria." % [titulo, nm], 16, TINTA))
		return
	f.add_child(_texto("A regeneração de vida e de mana dobra, as magias primordiais despertam e o portal da cidade passa a levar às Ilhas do Fim.", 15, TINTA2))
	_objetivo(f, null, "Alcançar o nível", player.level, Pilares.NIVEL_REI)
	_botao_final(f, "Aceitar o título" if player.level >= Pilares.NIVEL_REI else "Volte no nível %d" % Pilares.NIVEL_REI, func():
		player.mago_real = true
		player.novas_na_barra(true)
		player.save()
		SpellFx.level_up(player.get_parent(), player.global_position, Color(0.8, 0.6, 1.0))
		Registro.add("aviso", "Você é agora %s: regeneração em dobro, magias primordiais e passagem para as Ilhas do Fim." % titulo)
		_render("Levante-se, %s. A regeneração de vida e de mana dobra, a primeira magia primordial desperta e o portal da cidade passa a levar você às Ilhas do Fim." % titulo), player.level >= Pilares.NIVEL_REI)


func _ficha_templo() -> void:
	var cheio: bool = player.hp >= player.max_hp and player.mp >= player.max_mp
	_servico("pocao_hp", "Bênção da cura", "Fecha as feridas e devolve toda a vida e a mana, sem custo.", "Você está bem" if cheio else "Curar", _cure, cheio)
	if npc.role == "sacerdotisa" and not player.ferramentas.has("quest_casa_ok"):
		if HouseStore.quest_casa_aceita(player):
			_servico("saco", "A Casa do Beco", "O baú da porta tem as chaves. Toque nele para receber a casa.", "", Callable())
		else:
			_servico("saco", "Um lugar para morar", "O templo cuida de quem chega: sua primeira casa não custa nada.", "Aceitar", _quest_casa)


## O barco entre a Vila do Cais Velho e o porto da cidade.
func _barco(cidade: bool) -> void:
	var guia = get_tree().get_first_node_in_group("vila_guia")
	if cidade and player.Vila.ativa(player):
		if not player.Vila.eh(player, "barco"):
			_render("Ainda não, %s! Termine o treinamento primeiro. Se já sabe jogar, o quadro no alto da tela tem o botão de pular." % player.display_name)
			return
		close()
		if guia != null:
			guia.embarcar()
		return
	close()
	player.Vila.viajar(player, player.get_parent().get_parent(), player.Vila.ponto("porto_cidade" if cidade else "barco"))


func _conversar_morador() -> void:
	if npc.falas.is_empty():
		_render("Bom dia.")
		return
	var i: int = (int(_fala_morador.get(npc.display_name, -1)) + 1) % npc.falas.size()
	_fala_morador[npc.display_name] = i
	_render(str(npc.falas[i]))


func open(n: Npc, p: Player) -> void:
	_esquecer_venda()
	talking = true
	npc = n
	player = p
	if _box:
		_box.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", UiKit.janela())
	center.add_child(_box)
	UiKit.fechar_x(_box, close)
	_box.tree_exited.connect(center.queue_free)
	var vp := get_viewport().get_visible_rect().size
	var curta: bool = _abas().is_empty()  # quem só conversa ganha uma janela menor
	_box.custom_minimum_size = Vector2(minf(720.0 if curta else 960.0, vp.x - 24.0), minf(430.0 if curta else 560.0, vp.y - 24.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_box.add_child(h)
	_lado = VBoxContainer.new()
	_lado.add_theme_constant_override("separation", 5)
	_lado.custom_minimum_size.x = 180
	h.add_child(_lado)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_col)
	_memoria = {}
	_oferta = {}
	_tab = "missao" if n.role == "elfa" else ("pocoes" if _loja() == "mercador" else "itens")
	var Tut = load("res://scripts/game/tutorial.gd")
	if Tut.ativa(player) and str(n.display_name).begins_with(str(Tut.npc_alvo(player)) + ",") and _abas().any(func(a): return a[0] == "oficio"):
		_tab = "oficio"
	if n.role == "elfa" and not player.premios.is_empty() and player.task.is_empty():
		_tab = "premios"
	_confirmar_item = ""
	# surge crescendo de leve
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, "modulate:a", 1.0, 0.12)
	_render("")
	player.Vila.conversou(player, str(n.display_name))


func _esquecer_venda() -> void:
	_confirmando = false


func is_open() -> bool:
	return _box != null


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if is_open() and k and k.pressed and k.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
