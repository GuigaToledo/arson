extends CanvasLayer
## Painel da cidade: mural (encomendas do dia, reputação e obra coletiva), feira, correio, guilda e arena.
## Abre pelos moradores certos (npc_dialog.gd) ou pelo menu. As regras estão em game/cidade_viva.gd; o que é de todos, no servidor (net/comuna.gd).
## Sem class_name.

const Cv := preload("res://scripts/game/cidade_viva.gd")
const Comuna := preload("res://scripts/net/comuna.gd")
const Posses := preload("res://scripts/game/posses.gd")
const Vitrine := preload("res://scripts/ui/vitrine.gd")
const ABAS := [["mural", "Mural"], ["obra", "Obra da cidade"], ["feira", "Feira"], ["correio", "Correio"], ["amigos", "Amigos VIP"], ["guilda", "Guilda"], ["arena", "Arena"]]
static var inst
var player: Player
var servico_local = null           # testes: a comuna no lugar do servidor
var _col: VBoxContainer
var _caixa: Control
var _corpo: VBoxContainer
var _aba := "mural"
var _so: Array = []                # as abas de quem abriu (vazio = todas, pelo menu do jogo)
var _msg := ""
var _r := 0
var _acoes := {}
var _cartas: Array = []
var _marcas: Array = []
var _escrita := {"para": "", "txt": "", "ouro": "", "x": "", "k": "", "q": 1}
var _campos := {}
var _t := 3.0
var _vip_t := 6.0
var _vip := {}                    # nome em minúsculas -> [nome, está no jogo?, nível, visto quando]
var _vip_lido := false
var bau := false                  # aberto pelo baú da casa: a mercadoria também pode ir direto para ele
var arena_onda := -1               # -1 = fora da arena
var _de_onde := Vector2.INF
var _sair: Button


func _enter_tree() -> void:
	inst = self
	layer = 7


func _exit_tree() -> void:
	if inst == self:
		inst = null


func aberto() -> bool:
	return _caixa != null


func abrir(aba := "mural", so := [], do_bau := false) -> void:
	_aba = aba
	_so = so
	bau = do_bau
	_msg = ""
	if _caixa == null:
		_col = UiKit.montar_janela(self, Vector2(860, 580), fechar)
		_caixa = _col.get_parent()
		NpcDialog.talking = true
	_ao_trocar()


func fechar() -> void:
	if _caixa != null:
		_caixa.get_parent().queue_free()
		_caixa = null
		_col = null
		NpcDialog.talking = false


func _ao_trocar() -> void:
	_render()
	match _aba:
		"correio": _pedir("caixa", {}, func(e): _cartas = e.get("cartas", []))
		"arena": _pedir("arena", {}, func(e): _marcas = e.get("marcas", []))
		"amigos": _ver_amigos()
		"mural", "feira": pass
		_: _pedir("ver", {})


# ------------------------------------------------------------ rede
func online() -> bool:
	return servico_local != null or (NetSync.inst != null and NetSync.inst.enabled and NetSync.inst.net_ready)


func _pedir(op: String, dados := {}, cb := Callable()) -> void:
	if not online():
		_msg = "Isso precisa do servidor do jogo ligado."
		_render()
		return
	_r += 1
	var e: Dictionary = dados.duplicate()
	e.merge({"t": "comuna", "op": op, "r": _r}, true)
	_acoes[_r] = cb
	if servico_local != null:
		receber.call_deferred(servico_local.processar(str(Chars.nome), e))
	else:
		NetSync.inst.send(e)


func receber(e: Dictionary) -> void:
	match str(e.get("op", "")):
		"invasao":
			_avisa(Cv.premio_invasao(player, clampi(int(e.get("ondas", 0)), 0, 10), clampi(int(e.get("nivel", 1)), 1, 2000)))
			return
		"arena_vai":
			_ir_para_arena(Vector2(float(e.get("x", 0)), float(e.get("y", 0))))
			return
		"arena_onda":
			arena_onda = int(e.get("onda", 1))
			CombatText.add(player.global_position + Vector2(0, -150), "Onda %d" % arena_onda, Color(1, 0.8, 0.4), true)
			return
		"arena_fim":
			_voltar_da_arena(int(e.get("ondas", 0)))
			return
	if e.get("geral") is Dictionary:
		Cv.receber(e.geral)
	var rid := int(e.get("r", 0))
	var cb: Callable = _acoes.get(rid, Callable())
	_acoes.erase(rid)
	if not bool(e.get("ok", false)):
		_msg = str(e.get("msg", "Não deu certo."))
	elif cb.is_valid():
		cb.call(e)
	if aberto():
		_render()


func _avisa(t: String) -> void:
	_msg = t
	CombatText.add(player.global_position + Vector2(0, -140), t, Color(1, 0.88, 0.55), true)
	load("res://scripts/game/registro.gd").add("aviso", t)


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:           # obra pronta, guilda e cartas novas chegam sozinhas
		_t = 90.0
		if player != null and online() and not NetSync.servidor():
			var antes := int(Cv.geral.get("cartas", 0))
			_pedir("ver", {}, func(_e):
				if int(Cv.geral.get("cartas", 0)) > antes:
					_avisa("Chegou carta para você. Pegue no correio ou no baú da sua casa."))
	_vip_t -= delta
	if _vip_t <= 0.0:       # um amigo entrou no jogo: avisa
		_vip_t = 15.0
		if player != null and not amigos(player).is_empty() and online() and not NetSync.servidor():
			_ver_amigos()
	if arena_onda >= 0 and _sair == null:
		_sair = UiKit.botao("Sair da arena", func(): _pedir("arena_sai"), 14, true)
		_sair.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_sair.offset_top = 92.0
		add_child(_sair)
	elif arena_onda < 0 and _sair != null:
		_sair.queue_free()
		_sair = null


# ------------------------------------------------------------ arena
func _ir_para_arena(g: Vector2) -> void:
	if arena_onda < 0:
		_de_onde = player.global_position
	fechar()
	arena_onda = 0
	player.target = null
	player.foe = null
	player.global_position = Iso.to_screen(g)
	CombatText.add(player.global_position + Vector2(0, -150), "Prepare-se!", Color(1, 0.8, 0.4), true)


func _voltar_da_arena(ondas: int) -> void:
	arena_onda = -1
	if player.dead:
		await get_tree().create_timer(1.0).timeout
	if _de_onde != Vector2.INF and not player.dead:
		player.global_position = _de_onde
		player.foe = null
	_avisa(Cv.premio_arena(player, clampi(ondas, 0, 500)))


# ------------------------------------------------------------ tela
func _render() -> void:
	if _col == null:
		return
	for n in ["para", "txt", "ouro", "g1", "g2", "vip"]:
		if _campos.has(n) and is_instance_valid(_campos[n]):
			_escrita[n] = _campos[n].text
	_campos = {}
	for f in _col.get_children():
		f.queue_free()
	var abas := ABAS.filter(func(a): return _so.is_empty() or _so.has(a[0]))
	_col.add_child(UiKit.cabeca("A cidade" if abas.size() > 1 else str(abas[0][1])))
	if abas.size() > 1:
		_col.add_child(UiKit.abas(abas.map(func(a): return [a[0], a[1] + (" (%d)" % int(Cv.geral.cartas) if a[0] == "correio" and int(Cv.geral.get("cartas", 0)) > 0 else "")]), _aba, func(a: String):
			_aba = a
			_msg = ""
			_ao_trocar()))
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", 8)
	faixa.add_child(Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 24))
	faixa.add_child(UiKit.label(Vitrine.milhar(Posses.ouro(player)), 15, UiKit.MOEDA, true))
	var m := UiKit.label(_msg, 13, Color(0.7, 1, 0.75))
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faixa.add_child(m)
	_col.add_child(faixa)
	var rolo := ScrollContainer.new()
	rolo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_corpo = VBoxContainer.new()
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 8)
	rolo.add_child(_corpo)
	_col.add_child(rolo)
	call("_aba_" + _aba)


func _linha(t: String, tam := 14, cor := UiKit.TEXTO, onde: Control = null) -> Label:
	var l := UiKit.label(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(onde if onde != null else _corpo).add_child(l)
	return l


## Um cartão com desenho à esquerda, textos no meio e botões à direita.
func _cartao(arte: Dictionary, titulo: String, texto: String, botoes: Array) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.cartao(false, 10.0))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	if not arte.is_empty():
		h.add_child(Vitrine.espaco(arte, 48))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_linha(titulo, 15, UiKit.TITULO, v)
	if texto != "":
		_linha(texto, 13, UiKit.TEXTO, v)
	for b in botoes:
		var bt := UiKit.botao(b[0], b[1], 13)
		bt.disabled = b.size() > 2 and bool(b[2])
		bt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bt)
	_corpo.add_child(p)


func _mat(id: String) -> Dictionary:
	return {"loot": id}


func _aba_mural() -> void:
	var r := Cv.rank(player)
	var prox := "A maior honra da cidade."
	if r + 1 < Cv.RANKS.size():
		prox = "Faltam %d pontos para %s." % [int(Cv.RANKS[r + 1][0]) - Cv.rep(player), Cv.RANKS[r + 1][1]]
	_linha("Reputação: %s (%d pontos). Desconto nas lojas: %d%%. %s" % [Cv.RANKS[r][1], Cv.rep(player), int(round(Cv.desconto(player) * 100.0)), prox], 14, UiKit.TITULO)
	var ini := float(Cv.RANKS[r][0])
	var fim := float(Cv.RANKS[mini(r + 1, Cv.RANKS.size() - 1)][0])
	_corpo.add_child(UiKit.barra(clampf((Cv.rep(player) - ini) / maxf(1.0, fim - ini), 0.0, 1.0), 1.0, UiKit.MOEDA, 8.0))
	_linha("Encomendas de hoje (mudam à meia-noite). Vale o que está na mochila e no baú.", 13, UiKit.DIM)
	var l := Cv.encomendas(player)
	for i in l.size():
		var e: Dictionary = l[i]
		var tem := Posses.quantos(player, e.id)
		var paga := "%s de ouro, %s e +%d de reputação" % [Vitrine.milhar(int(e.ouro)), "%s XP de %s" % [Vitrine.milhar(int(e.xp)), str(e.nome_prof).to_lower()] if e.prof != "" else "experiência", int(e.rep)]
		_cartao(_mat(e.id), "%s pede %d × %s" % [e.quem, e.q, Loot.nome(e.id)], "Entregue. Obrigado!" if e.feita else "Você tem %d. Paga %s." % [tem, paga],
			[["Entregue" if e.feita else "Entregar", func():
				_msg = Cv.entregar(player, i)
				_render(), e.feita or tem < int(e.q)]])


func _aba_obra() -> void:
	if Cv.geral.is_empty():
		_linha("As obras da cidade são de todos e ficam no servidor do jogo. Conecte para ver.", 14, UiKit.AVISO)
		return
	for id in Cv.geral.get("ativa", {}):
		for o in Comuna.OBRAS:
			if o.id == id and Cv.obra_ativa(id):
				_linha("Obra pronta, %s: %s por mais %d h." % [o.nome, str(o.efeito).to_lower(), ceili((int(Cv.geral.ativa[id]) - Cv.agora()) / 3600.0)], 14, Color(0.7, 1, 0.75))
	var ob: Dictionary = Cv.geral.get("obra", {})
	var o: Dictionary = Comuna.OBRAS[int(ob.get("i", 0)) % Comuna.OBRAS.size()]
	_linha(o.nome, 18, UiKit.TITULO)
	_linha("Quando ficar pronta: %s para todos, por 3 dias. Material melhor vale mais pontos. Cada 5 pontos seus dão 1 de reputação." % str(o.efeito), 13, UiKit.DIM)
	var nomes := {"madeira": "Madeira", "minerio": "Minério", "fibra": "Papiro, teia, tecido e couro", "ouro": "Ouro"}
	for f in o.pede:
		var tem := int((ob.get("tem", {}) as Dictionary).get(f, 0))
		_linha("%s: %s de %s" % [nomes[f], Vitrine.milhar(tem), Vitrine.milhar(int(o.pede[f]))], 14)
		_corpo.add_child(UiKit.barra(clampf(tem / float(o.pede[f]), 0.0, 1.0), 1.0, UiKit.MOEDA, 8.0))
		if tem >= int(o.pede[f]):
			continue
		var g := HFlowContainer.new()
		if f == "ouro":
			for q in [500, 5000, 50000]:
				var b := UiKit.botao("Doar %s" % Vitrine.milhar(q), _doar.bind("ouro", q), 13)
				b.disabled = Posses.ouro(player) < q
				g.add_child(b)
		else:
			for id in Posses.materiais(player):
				var p := Comuna.pontos(str(id))
				if not p.is_empty() and p[0] == f and Posses.quantos(player, str(id)) > 0:
					var n := mini(Posses.quantos(player, str(id)), 50)
					g.add_child(UiKit.botao("%d × %s (%d pts)" % [n, Loot.nome(str(id)), n * int(p[1])], _doar.bind(str(id), n), 13))
			if g.get_child_count() == 0:
				g.add_child(UiKit.label("Você não tem nada disso agora.", 13, UiKit.DIM))
		_corpo.add_child(g)
	var quem: Array = ob.get("quem", [])
	if not quem.is_empty():
		_linha("Quem mais ajudou: " + ", ".join(quem.map(func(x): return "%s (%d)" % [x[0], int(x[1])])), 13, UiKit.DIM)


func _doar(x: String, q: int) -> void:
	_pedir("doar", {"x": x, "q": q}, func(e: Dictionary):
		var n := int(e.get("q", 0))
		if Posses.trocar(player, n if x == "ouro" else 0, {} if x == "ouro" else {x: n}):
			Cv.ganhar_rep(player, maxi(1, int(int(e.get("pontos", 0)) / 5.0)))
			_msg = "A cidade agradece!" + (" A obra ficou pronta!" if e.has("pronta") else ""))


func _aba_feira() -> void:
	_linha("A feira da praça muda todo dia. Hoje a Lívia e o Matias trouxeram:", 13, UiKit.DIM)
	var l := Cv.feira(player)
	for i in l.size():
		var resta := int(l[i].q) - int((player.cidade.feira as Dictionary).get(l[i].id, 0))
		var preco := Cv.com_desconto(player, int(l[i].preco))
		var b := []
		for n: int in ([1, 5, resta] if resta > 5 else [1, resta]):
			if n > 0 and n <= resta and not b.any(func(z): return z[3] == n):
				b.append(["%d por %s" % [n, Vitrine.milhar(preco * n)], func():
					_msg = Cv.comprar_na_feira(player, i, n)
					_render(), Posses.ouro(player) < preco * n, n])
		_cartao(_mat(l[i].id), Loot.nome(l[i].id), "%s cada. %s" % [Vitrine.milhar(preco), "Restam %d hoje." % resta if resta > 0 else "Acabou por hoje."], b)


func _campo(nome: String, dica: String, largura: float, maximo: int) -> LineEdit:
	var c := UiKit.campo(dica, 14, maximo)
	c.text = str(_escrita.get(nome, ""))
	c.custom_minimum_size.x = largura
	_campos[nome] = c
	return c


func _aba_correio() -> void:
	_linha("Escrever", 16, UiKit.TITULO)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_campo("para", "Nome de quem recebe", 210, 24))
	h.add_child(_campo("ouro", "Ouro (opcional)", 130, 10))
	var anexo := OptionButton.new()
	anexo.custom_minimum_size.x = 250
	anexo.add_item("Sem mercadoria")
	anexo.set_item_metadata(0, ["", "", 0])
	for id in player.loot:
		var q := int(player.loot[id])
		if q > 0:
			anexo.add_item("%s × %d" % [Loot.nome(str(id)), q])
			anexo.set_item_metadata(anexo.item_count - 1, ["m", str(id), q])
	var vestidos: Array = player.equipment.to_ids().values()
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		if it != null and not vestidos.has(id):
			anexo.add_item("%s (nv %d)" % [it.display_name, it.level_req])
			anexo.set_item_metadata(anexo.item_count - 1, ["i", str(id), 1])
	for i in anexo.item_count:
		if anexo.get_item_metadata(i)[1] == _escrita.x:
			anexo.select(i)
	anexo.item_selected.connect(func(i: int):
		var d: Array = anexo.get_item_metadata(i)
		_escrita.k = d[0]
		_escrita.x = d[1]
		_escrita.q = d[2])
	h.add_child(anexo)
	_corpo.add_child(h)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 8)
	var c := _campo("txt", "Mensagem", 480, Comuna.TEXTO_MAX)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h2.add_child(c)
	h2.add_child(UiKit.botao("Enviar (10 de ouro)", _enviar, 14, true))
	_corpo.add_child(h2)
	_linha("Suas cartas", 16, UiKit.TITULO)
	if _cartas.is_empty():
		_linha("Nenhuma carta. O que chegar fica guardado por 30 dias.", 13, UiKit.DIM)
	for a in _cartas:
		var leva := []
		if int(a.ouro) > 0:
			leva.append("%s de ouro" % Vitrine.milhar(int(a.ouro)))
		if str(a.k) == "m":
			leva.append("%d × %s" % [int(a.q), Loot.nome(str(a.x))])
		elif str(a.k) == "i" and ItemDB.get_item(str(a.x)) != null:
			leva.append(ItemDB.get_item(str(a.x)).display_name)
		var bts := [["Pegar" if not leva.is_empty() else "Guardar", _pegar.bind(int(a.id))]]
		if bau and str(a.k) != "":
			bts.append(["Pôr no baú", _pegar.bind(int(a.id), true)])
		_cartao({"arte": load("res://assets/itens/mat/moeda_f.png")} if int(a.ouro) > 0 and str(a.k) == "" else (_mat(str(a.x)) if str(a.k) == "m" else {}),
			"De %s" % str(a.de), str(a.txt) + ("\nTraz: %s." % ", ".join(leva) if not leva.is_empty() else ""), bts)


func _enviar() -> void:
	for n in ["para", "txt", "ouro"]:
		_escrita[n] = _campos[n].text
	var ouro := maxi(0, int(str(_escrita.ouro)))
	var k := str(_escrita.k)
	var x := str(_escrita.x)
	var q := int(_escrita.q)
	if player.gold < ouro + 10:
		_msg = "Você precisa de %d de ouro na mochila." % (ouro + 10)
		_render()
		return
	_pedir("enviar", {"para": _escrita.para, "txt": _escrita.txt, "ouro": ouro, "k": k, "x": x, "q": q}, func(e: Dictionary):
		var tem := player.gold >= ouro + 10 and (k == "" or (k == "m" and int(player.loot.get(x, 0)) >= q) or (k == "i" and player.bag.has(x) and not player.equipment.to_ids().values().has(x)))
		if not tem:
			_pedir("desfazer", {"id": int(e.id)})
			_msg = "A mochila mudou enquanto a carta saía. Ela não foi enviada."
			return
		player.gold -= ouro + 10
		if k == "m":
			player._tirar_loot(x, q)
		elif k == "i":
			player.bag.erase(x)
		player.save()
		_msg = "Carta enviada para %s." % str(_escrita.para)
		for n in _campos:
			if is_instance_valid(_campos[n]):
				_campos[n].text = ""
		_escrita = {"para": "", "txt": "", "ouro": "", "x": "", "k": "", "q": 1})


func _pegar(id: int, no_bau := false) -> void:
	var c: Array = _cartas.filter(func(a): return int(a.id) == id)
	if c.is_empty():
		return
	if no_bau and not HouseStore.ilimitado() and HouseStore.usados() >= HouseStore.capacidade():
		_msg = "O baú está cheio."
		_render()
		return
	if not no_bau and str(c[0].k) != "" and player.cheia() and not player.loot.has(str(c[0].x)):
		_msg = "Mochila cheia: abra um espaço antes de pegar."
		_render()
		return
	_pedir("pegar", {"id": id}, func(e: Dictionary):
		var a: Dictionary = e.carta
		player.gold += maxi(0, int(a.ouro))
		if no_bau and str(a.k) == "m":
			HouseStore.saque[str(a.x)] = int(HouseStore.saque.get(str(a.x), 0)) + int(a.q)
		elif no_bau and str(a.k) == "i":
			HouseStore.itens.append(load("res://scripts/game/runas.gd").unico(str(a.x)) if HouseStore.itens.has(str(a.x)) or player.bag.has(str(a.x)) else str(a.x))
		elif str(a.k) == "m":
			player.loot[str(a.x)] = int(player.loot.get(str(a.x), 0)) + int(a.q)
		elif str(a.k) == "i":
			player.give_item(load("res://scripts/game/runas.gd").unico(str(a.x)) if player.bag.has(str(a.x)) else str(a.x), true)
		player.save()
		_cartas = _cartas.filter(func(z): return int(z.id) != id)
		if no_bau:
			HouseStore.salvar()
		_msg = "Pronto, está no baú." if no_bau else "Pronto, está com você.")


# ------------------------------------------------------------ amigos VIP
## A lista é do personagem (salva com ele): só os nomes. Quem está no jogo quem diz é o servidor.
static func amigos(pl) -> Array:
	if not pl.cidade.get("vip") is Array:
		return []
	return pl.cidade.vip


func e_amigo(nome: String) -> bool:
	return amigos(player).any(func(n): return Comuna._chave(n) == Comuna._chave(nome))


func por_amigo(nome: String) -> String:
	nome = Comuna._limpo(nome, 24)
	if nome.length() < 2:
		return "Escreva o nome do personagem."
	if Comuna._chave(nome) == Comuna._chave(str(player.display_name).get_slice(" · ", 0)):
		return "Esse é você."
	if e_amigo(nome):
		return "%s já está na lista." % nome
	if amigos(player).size() >= Comuna.AMIGOS_MAX:
		return "A lista está cheia (%d amigos)." % Comuna.AMIGOS_MAX
	player.cidade["vip"] = amigos(player) + [nome]
	player.save()
	_vip_t = 0.5
	return "%s entrou na sua lista VIP." % nome


func tirar_amigo(nome: String) -> void:
	player.cidade["vip"] = amigos(player).filter(func(n): return Comuna._chave(n) != Comuna._chave(nome))
	_vip.erase(Comuna._chave(nome))
	player.save()


func _ver_amigos() -> void:
	_vip_t = 15.0
	_pedir("vip", {"nomes": amigos(player)}, func(e: Dictionary):
		var novo: Dictionary = e.get("vip", {})
		var entrou := novo.keys().filter(func(k): return bool(novo[k][1]) and not (_vip.has(k) and bool(_vip[k][1])))
		if not entrou.is_empty():
			var nomes := ", ".join(entrou.map(func(k): return str(novo[k][0])))
			load("res://scripts/game/registro.gd").add("aviso", ("Amigos no jogo: %s." if not _vip_lido else ("Entrou no jogo: %s." if entrou.size() == 1 else "Entraram no jogo: %s.")) % nomes)
			if _vip_lido:
				CombatText.add(player.global_position + Vector2(0, -140), "%s entrou no jogo" % nomes, Color(0.65, 1.0, 0.7), true)
		_vip = novo
		_vip_lido = true)


static func _ha_quanto(s: int) -> String:
	if s < 3600:
		return "há %d min" % maxi(1, int(s / 60.0))
	return "há %d h" % int(s / 3600.0) if s < 86400 else "há %d dia%s" % [int(s / 86400.0), "" if s < 172800 else "s"]


func _aba_amigos() -> void:
	_linha("Veja quando um amigo entra no jogo e mande carta, ouro e mercadoria mesmo com ele fora. O que mandarem para você chega no correio e no baú da sua casa.", 13, UiKit.DIM)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var c := _campo("vip", "Nome do personagem", 260, 24)
	h.add_child(c)
	var por := func():
		_msg = por_amigo(c.text)
		if e_amigo(c.text):
			c.text = ""
			_escrita.erase("vip")
		_ver_amigos()
		_render()
	c.text_submitted.connect(func(_x): por.call())
	h.add_child(UiKit.botao("Adicionar", por, 14, true))
	_corpo.add_child(h)
	var l := amigos(player).duplicate()
	var on := func(n) -> bool: return bool((_vip.get(Comuna._chave(n), ["", false]) as Array)[1])
	l.sort_custom(func(a, b): return str(a).naturalnocasecmp_to(str(b)) < 0 if on.call(a) == on.call(b) else on.call(a))
	_linha("Seus amigos: %d no jogo, %d na lista" % [l.filter(on).size(), l.size()], 16, UiKit.TITULO)
	if l.is_empty():
		_linha("Ninguém ainda. Escreva um nome acima ou use o botão VIP na janela do Grupo.", 13, UiKit.DIM)
	var agora := int(Cv.geral.get("agora", Time.get_unix_time_from_system()))
	for n in l:
		var d: Array = _vip.get(Comuna._chave(n), [])
		var nome := str(d[0]) if not d.is_empty() else str(n)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.cartao(on.call(n), 10.0))
		var f := HBoxContainer.new()
		f.add_theme_constant_override("separation", 10)
		p.add_child(f)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_child(v)
		_linha(nome + ("  ·  nível %d" % int(d[2]) if not d.is_empty() else ""), 15, UiKit.TITULO if on.call(n) else UiKit.DIM, v)
		_linha("No jogo agora" if on.call(n) else ("Fora do jogo, visto %s" % _ha_quanto(agora - int(d[3])) if not d.is_empty() else "Ainda não foi visto no servidor"), 13, Color(0.55, 1.0, 0.6) if on.call(n) else UiKit.DIM, v)
		var bts := [["Mandar carta ou item", func():
			_escrita["para"] = nome
			_campos = {}
			_aba = "correio"
			if not _so.is_empty() and not _so.has("correio"):
				_so = _so + ["correio"]
			_msg = ""
			_ao_trocar()]]
		var perto := get_tree().get_nodes_in_group("remote_players").filter(func(rp): return is_instance_valid(rp) and Comuna._chave(str(rp.display_name).get_slice(" · ", 0)) == Comuna._chave(nome))
		if not perto.is_empty() and load("res://scripts/ui/grupo_panel.gd").inst != null:
			bts.append(["Chamar para o grupo", func():
				load("res://scripts/ui/grupo_panel.gd").inst._convidar(perto[0])
				_msg = "Convite enviado para %s." % nome
				_render()])
		bts.append(["Tirar", func():
			tirar_amigo(nome)
			_msg = "%s saiu da lista." % nome
			_render()])
		for b in bts:
			var bt := UiKit.botao(b[0], b[1], 13)
			bt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			f.add_child(bt)
		_corpo.add_child(p)


func _aba_guilda() -> void:
	if Cv.geral.is_empty():
		_linha("As guildas ficam no servidor do jogo. Conecte para ver.", 14, UiKit.AVISO)
		return
	var g: Dictionary = Cv.geral.get("guilda", {})
	if g.is_empty():
		for c in Cv.geral.get("chamam", []):
			_cartao({}, "Convite da guilda %s" % str(c[1]), "", [["Aceitar", func(): _pedir("g_aceitar", {"id": str(c[0])})], ["Recusar", func(): _pedir("g_recusar", {"id": str(c[0])})]])
		_linha("Fundar uma guilda", 16, UiKit.TITULO)
		_linha("Custa %s de ouro. Até %d pessoas. O ouro do cofre sobe o nível dela, e cada nível dá 1%% a mais de experiência a todos os membros." % [Vitrine.milhar(Comuna.PRECO_GUILDA), Comuna.GUILDA_MAX], 13, UiKit.DIM)
		var h := HBoxContainer.new()
		h.add_child(_campo("g1", "Nome da guilda", 260, 24))
		h.add_child(_campo("g2", "Sigla", 80, 4))
		h.add_child(UiKit.botao("Fundar", func():
			if Posses.ouro(player) < Comuna.PRECO_GUILDA:
				_msg = "Faltam %s de ouro." % Vitrine.milhar(Comuna.PRECO_GUILDA - Posses.ouro(player))
				_render()
				return
			_pedir("g_criar", {"nome": _campos.g1.text, "sigla": _campos.g2.text}, func(e):
				Posses.pagar(player, int(e.get("custo", 0)))
				player.save()
				_msg = "Guilda fundada!"), 14, true))
		_corpo.add_child(h)
		return
	var lider := str(g.dono).to_lower() == str(Chars.nome).to_lower()
	_linha("%s [%s]" % [g.nome, g.sigla], 20, UiKit.TITULO)
	var nv := int(g.nivel)
	_linha("Nível %d: +%d%% de experiência para os membros. Cofre: %s de ouro%s." % [nv, nv, Vitrine.milhar(int(g.cofre)), " (próximo nível com %s)" % Vitrine.milhar(int(Comuna.NIVEIS_GUILDA[nv])) if nv < Comuna.NIVEIS_GUILDA.size() else ""], 14)
	var d := HFlowContainer.new()
	for q in [1000, 10000, 100000]:
		var b := UiKit.botao("Doar %s ao cofre" % Vitrine.milhar(q), func():
			_pedir("g_ouro", {"q": q}, func(e):
				Posses.pagar(player, int(e.q))
				player.save()), 13)
		b.disabled = Posses.ouro(player) < q
		d.add_child(b)
	_corpo.add_child(d)
	if lider:
		var h := HBoxContainer.new()
		h.add_child(_campo("g1", "Nome de quem convidar", 260, 24))
		h.add_child(UiKit.botao("Convidar", func(): _pedir("g_convidar", {"para": _campos.g1.text}, func(_e): _msg = "Convite enviado."), 14, true))
		_corpo.add_child(h)
	for n in g.membros:
		_cartao({}, str(n) + (" · líder" if str(n).to_lower() == str(g.dono).to_lower() else ""), "", [["Tirar", func(): _pedir("g_tirar", {"para": str(n)})]] if lider and str(n).to_lower() != str(g.dono).to_lower() else [])
	if not (g.convites as Array).is_empty():
		_linha("Convidados: " + ", ".join(g.convites), 13, UiKit.DIM)
	_corpo.add_child(UiKit.botao("Sair da guilda", func(): _pedir("g_sair"), 13))


func _aba_arena() -> void:
	_linha("Ondas da arena", 18, UiKit.TITULO)
	_linha("Você luta sozinho contra ondas de monstros do seu nível, cada vez mais fortes. A cada 5 ondas vem um chefe. Cair, sair do campo ou demorar mais de 3 minutos numa onda termina a luta. O prêmio é ouro, experiência e um pouco de reputação por onda.", 13, UiKit.DIM)
	_linha("Sua melhor marca: %d onda(s)." % int(player.cidade.get("arena", 0)), 14)
	_corpo.add_child(UiKit.botao("Entrar na arena", func(): _pedir("arena_vem"), 16, true))
	_linha("Melhores da semana", 16, UiKit.TITULO)
	if _marcas.is_empty():
		_linha("Ninguém lutou ainda esta semana.", 13, UiKit.DIM)
	for i in _marcas.size():
		_linha("%dº  %s (nível %d): %d onda(s)" % [i + 1, str(_marcas[i][0]), int(_marcas[i][2]), int(_marcas[i][1])], 14)
