extends CanvasLayer
## Leilão de itens e materiais (tecla L ou botão "Leilão"). Os anúncios ficam no servidor do jogo
## (net/leilao_casa.gd). Aqui só se pede e se mostra. Nada muda na mochila ou no ouro antes da
## confirmação do servidor. Sem class_name.

static var inst
var player: Player
## Teste: casa local no lugar do servidor.
var casa_local = null

var _caixa: PanelContainer
var _col: VBoxContainer
var _aba := "comprar"
var _tipo := "t"  # t todos, i itens, m materiais
var _busca := ""
var _ordem := "p"  # p preço, n nome
var _rows: Array = []
var _pend := {"ouro": 0, "n": 0}
var _msg := ""
var _dif := 0
var _r := 0
var _acoes := {}
var _sel_k := ""
var _sel_x := ""
var _sel_q := 1
var _preco_txt := ""
var _ocupado := false
var _servidor_ok := true


func _enter_tree() -> void:
	inst = self
	layer = 7


func _exit_tree() -> void:
	if inst == self:
		inst = null


func aberto() -> bool:
	return _caixa != null


func toggle() -> void:
	if _caixa != null:
		_caixa.queue_free()
		_caixa = null
		NpcDialog.talking = false
		return
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", UiKit.box())
	_caixa.set_anchors_preset(Control.PRESET_CENTER)
	_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_caixa)
	UiKit.fechar_x(_caixa, toggle)
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(640, 480))
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.custom_minimum_size = Vector2(r.size.x - 28, minf(r.size.y, vp.y - 40.0))
	_caixa.add_child(rol)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(_col)
	NpcDialog.talking = true
	_msg = ""
	atualizar()
	_render()


# ------------------------------------------------------------ rede
func _dono() -> String:
	return PlayerIdentity.instalacao_id().substr(0, 16) + ":" + str(player.display_name)


func _online() -> bool:
	return casa_local != null or (NetSync.inst != null and NetSync.inst.enabled and NetSync.inst.net_ready)


func _pedir(op: String, dados: Dictionary, cb: Callable) -> void:
	if not _online():
		_msg = "O leilão precisa de conexão com o servidor do jogo."
		_render()
		return
	_r += 1
	var e := dados.duplicate()
	e["t"] = "leilao"
	e["op"] = op
	e["r"] = _r
	e["dono"] = _dono()
	e["nome"] = str(player.display_name)
	_acoes[_r] = cb
	if casa_local != null:
		receber.call_deferred(casa_local.processar(_dono(), str(player.display_name), e))
	else:
		NetSync.inst.send(e)
		var rid := _r
		get_tree().create_timer(10.0).timeout.connect(func():
			if _acoes.has(rid) and aberto():
				_msg = "O servidor não respondeu. Se algo foi comprado ou vendido, aparece quando ele responder."
				_ocupado = false
				_render())


func atualizar() -> void:
	_pedir("lista", {}, Callable())


## Resposta do servidor (chamada pela rede).
func receber(e: Dictionary) -> void:
	var rid := int(e.get("r", 0))
	var op := str(e.get("op", ""))
	_ocupado = false
	if op == "indisp":
		_servidor_ok = false
		_msg = str(e.get("msg", "Leilão indisponível."))
		_acoes.erase(rid)
		if aberto():
			_render()
		return
	_servidor_ok = true
	if not bool(e.get("ok", false)):
		_msg = str(e.get("msg", "Não deu certo."))
	if op == "lista" and bool(e.get("ok", false)):
		_rows = e.get("rows", [])
		_pend = e.get("pend", _pend)
		_dif = int(e.get("agora", 0)) - int(Time.get_unix_time_from_system())
	var cb: Callable = _acoes.get(rid, Callable())
	_acoes.erase(rid)
	if cb.is_valid():
		cb.call(e)
	elif op == "vender" and bool(e.get("ok", false)):
		# resposta atrasada de um anúncio que ninguém esperava: devolve para não duplicar
		_pedir("cancelar", {"id": int(e.get("id", -1))}, Callable())
	if aberto():
		_render()


# ------------------------------------------------------------ nomes
func _nome(k: String, x: String) -> String:
	if k == "m":
		return Loot.nome(x)
	var it := ItemDB.get_item(x)
	if it == null:
		return x
	return "%s (nv %d)" % [it.display_name, it.level_req]


func _detalhe(k: String, x: String) -> String:
	if k == "i":
		var it := ItemDB.get_item(x)
		return "" if it == null else it.detalhes
	return ""


func _restam(e: int) -> String:
	var s := e - (int(Time.get_unix_time_from_system()) + _dif)
	if s <= 0:
		return "vencendo"
	if s >= 86400:
		return "%d d %d h" % [s / 86400, (s % 86400) / 3600]
	return "%d h %d min" % [s / 3600, (s % 3600) / 60]


# ------------------------------------------------------------ ações
func comprar(row: Dictionary) -> void:
	if _ocupado:
		return
	var p := int(row.p)
	var k := str(row.k)
	var x := str(row.x)
	if player.gold < p:
		_msg = "Ouro insuficiente."
		_render()
		return
	if k == "i" and player.cheia():
		_msg = "Mochila cheia."
		_render()
		return
	if k == "m" and not player.loot.has(x) and player.cheia():
		_msg = "Mochila cheia."
		_render()
		return
	_ocupado = true
	_pedir("comprar", {"id": int(row.i)}, func(e: Dictionary):
		if not bool(e.get("ok", false)):
			atualizar()
			return
		player.gold = maxi(0, player.gold - int(e.p))
		_entregar(str(e.k), str(e.x), int(e.q))
		_msg = "Comprou %s por %d ouro." % [_nome(str(e.k), str(e.x)) + (" ×%d" % int(e.q) if str(e.k) == "m" else ""), int(e.p)]
		player.save()
		atualizar())


func _entregar(k: String, x: String, q: int) -> void:
	if k == "m":
		player.loot[x] = int(player.loot.get(x, 0)) + q
		return
	var id := x
	if player.bag.has(id):
		id = load("res://scripts/game/runas.gd").unico(id)
	# give_item recusa id repetido; acrescentar mesmo assim enchia a mochila com a mesma string
	player.give_item(id, true)


func _na_bolsa(id: String) -> bool:
	return player.bag.has(id)


func _vestido(id: String) -> bool:
	for v in player.equipment.to_ids().values():
		if str(v) == id:
			return true
	return false


func anunciar() -> void:
	if _ocupado or _sel_x == "":
		return
	var preco := int(_preco_txt.strip_edges())
	if preco < 1:
		_msg = "Ponha um preço (ouro) para o anúncio."
		_render()
		return
	var k := _sel_k
	var x := _sel_x
	var q := _sel_q if k == "m" else 1
	if k == "i" and (not _na_bolsa(x) or _vestido(x)):
		_msg = "Esse item não está solto na mochila."
		_render()
		return
	if k == "m" and int(player.loot.get(x, 0)) < q:
		_msg = "Você não tem tanto."
		_render()
		return
	_ocupado = true
	_pedir("vender", {"k": k, "x": x, "q": q, "p": preco}, func(e: Dictionary):
		if not bool(e.get("ok", false)):
			return
		var ok := false
		if k == "i":
			ok = _na_bolsa(x) and not _vestido(x)
			if ok:
				player.bag.erase(x)
		else:
			ok = int(player.loot.get(x, 0)) >= q
			if ok:
				player._tirar_loot(x, q)
		if not ok:
			# mudou durante a espera: desfaz o anúncio sem devolver nada
			_pedir("cancelar", {"id": int(e.id), "descartar": true}, Callable())
			_msg = "A mochila mudou enquanto anunciava. Nada foi vendido."
			return
		_msg = "Anunciado: %s por %d ouro." % [_nome(k, x) + (" ×%d" % q if k == "m" else ""), preco]
		_sel_x = ""
		player.save()
		atualizar())


func cancelar(id: int) -> void:
	if _ocupado:
		return
	_ocupado = true
	_pedir("cancelar", {"id": id}, func(e: Dictionary):
		if bool(e.get("ok", false)):
			_msg = "Anúncio cancelado. Pegue o item em \"Meus anúncios\" (Receber)."
		atualizar())


func receber_ganhos() -> void:
	if _ocupado:
		return
	_ocupado = true
	_pedir("receber", {}, func(e: Dictionary):
		if not bool(e.get("ok", false)):
			return
		var ouro := int(e.get("ouro", 0))
		player.gold += ouro
		var n := 0
		for id in e.get("itens", []):
			_entregar("i", str(id), 1)
			n += 1
		var mats: Dictionary = e.get("mats", {})
		for m in mats:
			_entregar("m", str(m), int(mats[m]))
			n += 1
		_msg = "Recebeu %d ouro e %d item(ns)/material(is)." % [ouro, n]
		player.save()
		atualizar())


# ------------------------------------------------------------ tela
func _render() -> void:
	if _col == null:
		return
	for f in _col.get_children():
		f.queue_free()
	_col.add_child(UiKit.title("Leilão", 22))
	_col.add_child(UiKit.label("Ouro: %d" % player.gold, 14, Color(1, 0.85, 0.35)))
	if _msg != "":
		var m := UiKit.label(_msg, 13, Color(0.7, 1, 0.75))
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_col.add_child(m)
	if not _servidor_ok or not _online():
		var av := UiKit.label("O leilão só funciona com o servidor do jogo ligado e conectado.", 14, Color(1, 0.6, 0.45))
		av.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_col.add_child(av)
		return
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 6)
	for a in [["comprar", "Comprar"], ["vender", "Vender"], ["meus", "Meus anúncios" + (" (!)" if int(_pend.get("ouro", 0)) > 0 or int(_pend.get("n", 0)) > 0 else "")]]:
		var b := UiKit.button(str(a[1]), func():
			_aba = str(a[0])
			_msg = ""
			_render(), 14, _aba == str(a[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abas.add_child(b)
	_col.add_child(abas)
	if _aba == "comprar":
		_aba_comprar()
	elif _aba == "vender":
		_aba_vender()
	else:
		_aba_meus()


func _linha(texto: String, dica: String, botoes: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := UiKit.label(texto, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if dica != "":
		var d := UiKit.label(dica, 12, UiKit.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	h.add_child(v)
	for b in botoes:
		var bt := UiKit.button(str(b[0]), b[1], 13)
		bt.custom_minimum_size = Vector2(90, 38)
		bt.disabled = _ocupado or (b.size() > 2 and not bool(b[2]))
		h.add_child(bt)
	_col.add_child(h)


func _aba_comprar() -> void:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	for t in [["t", "Tudo"], ["i", "Itens"], ["m", "Materiais"]]:
		f.add_child(UiKit.button(str(t[1]), func():
			_tipo = str(t[0])
			_render(), 13, _tipo == str(t[0])))
	f.add_child(UiKit.button("Ordem: " + ("preço" if _ordem == "p" else "nome"), func():
		_ordem = "n" if _ordem == "p" else "p"
		_render(), 13))
	f.add_child(UiKit.button("Atualizar", atualizar, 13))
	_col.add_child(f)
	var busca := LineEdit.new()
	busca.placeholder_text = "Buscar pelo nome..."
	busca.text = _busca
	busca.custom_minimum_size = Vector2(0, 38)
	busca.text_submitted.connect(func(t: String):
		_busca = t
		_render())
	busca.text_changed.connect(func(t: String): _busca = t)
	_col.add_child(busca)
	var lista: Array = []
	for r in _rows:
		if _tipo != "t" and str(r.k) != _tipo:
			continue
		if _busca != "" and not _nome(str(r.k), str(r.x)).to_lower().contains(_busca.to_lower()):
			continue
		lista.append(r)
	if _ordem == "p":
		lista.sort_custom(func(a, b): return float(a.p) / maxi(1, int(a.q)) < float(b.p) / maxi(1, int(b.q)))
	else:
		lista.sort_custom(func(a, b): return _nome(str(a.k), str(a.x)) < _nome(str(b.k), str(b.x)))
	if lista.is_empty():
		_col.add_child(UiKit.label("Nada à venda com esse filtro.", 13, UiKit.DIM))
	var n := 0
	for r in lista:
		n += 1
		if n > 60:
			_col.add_child(UiKit.label("… use a busca para ver o resto.", 12, UiKit.DIM))
			break
		var q := int(r.q)
		var nome := _nome(str(r.k), str(r.x)) + (" ×%d" % q if str(r.k) == "m" else "")
		var preco := "%d ouro" % int(r.p) + (" (%.1f cada)" % (float(r.p) / q) if q > 1 else "")
		var dica := "%s · de %s · %s" % [preco, str(r.d), _restam(int(r.e))]
		var det := _detalhe(str(r.k), str(r.x))
		if det != "":
			dica += "\n" + det
		var row: Dictionary = r
		if bool(r.m):
			_linha(nome, dica + " · seu anúncio", [])
		else:
			_linha(nome, dica, [["Comprar", func(): comprar(row), player.gold >= int(r.p)]])


func _aba_vender() -> void:
	if _sel_x != "":
		var ca := PanelContainer.new()
		ca.add_theme_stylebox_override("panel", UiKit.inner())
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		ca.add_child(v)
		v.add_child(UiKit.label("Anunciar: %s%s" % [_nome(_sel_k, _sel_x), (" ×%d" % _sel_q if _sel_k == "m" else "")], 15))
		if _sel_k == "m":
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 4)
			var tem := int(player.loot.get(_sel_x, 0))
			for d in [-100, -10, -1, 1, 10, 100]:
				h.add_child(UiKit.button("%+d" % d, func():
					_sel_q = clampi(_sel_q + d, 1, maxi(1, tem))
					_render(), 13))
			h.add_child(UiKit.button("Tudo", func():
				_sel_q = maxi(1, tem)
				_render(), 13))
			v.add_child(h)
		var le := LineEdit.new()
		le.placeholder_text = "Preço total em ouro"
		le.text = _preco_txt
		le.custom_minimum_size = Vector2(0, 40)
		le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		le.text_changed.connect(func(t: String): _preco_txt = t)
		v.add_child(le)
		v.add_child(UiKit.label("Taxa de 5%% sobre o preço, tirada de quem vende. O anúncio dura 7 dias. Máximo de %d anúncios." % 20, 12, UiKit.DIM))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		var b1 := UiKit.button("Anunciar", anunciar, 14, true)
		b1.disabled = _ocupado
		b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b1)
		var b2 := UiKit.button("Escolher outro", func():
			_sel_x = ""
			_render(), 14)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b2)
		v.add_child(hb)
		_col.add_child(ca)
		return
	_col.add_child(UiKit.label("Itens soltos na mochila (o que está vestido não aparece)", 13, UiKit.DIM))
	var algum := false
	var ids: Array = []
	for id in player.bag:
		var s := str(id)
		if not _vestido(s) and ItemDB.get_item(s) != null:
			ids.append(s)
	ids.sort_custom(func(a, b): return _nome("i", str(a)) < _nome("i", str(b)))
	var cont := 0
	for s in ids:
		algum = true
		cont += 1
		if cont > 80:
			_col.add_child(UiKit.label("… mais itens na mochila; venda alguns para ver o resto.", 12, UiKit.DIM))
			break
		var sid: String = s
		_linha(_nome("i", sid), _detalhe("i", sid), [["Vender", func(): _escolher("i", sid)]])
	if not algum:
		_col.add_child(UiKit.label("Nenhum item solto.", 13, UiKit.DIM))
	_col.add_child(UiKit.label("Materiais e saque", 13, UiKit.DIM))
	var mats: Array = []
	for k in player.loot:
		if int(player.loot[k]) > 0 and Loot.DATA.has(str(k)):
			mats.append(str(k))
	mats.sort_custom(func(a, b): return Loot.nome(str(a)) < Loot.nome(str(b)))
	if mats.is_empty():
		_col.add_child(UiKit.label("Nenhum material.", 13, UiKit.DIM))
	for mid in mats:
		var m2: String = mid
		_linha("%s ×%d" % [Loot.nome(m2), int(player.loot[m2])], "", [["Vender", func(): _escolher("m", m2)]])


func _escolher(k: String, x: String) -> void:
	_sel_k = k
	_sel_x = x
	_sel_q = 1
	_preco_txt = ""
	_msg = ""
	_render()


func _aba_meus() -> void:
	var ouro := int(_pend.get("ouro", 0))
	var n := int(_pend.get("n", 0))
	_linha("Esperando por você: %d ouro e %d item(ns)/material(is) devolvidos." % [ouro, n], "Vendas (já sem a taxa de 5%) e anúncios cancelados ou vencidos.", [["Receber", receber_ganhos, ouro > 0 or n > 0]])
	var algum := false
	for r in _rows:
		if not bool(r.m):
			continue
		algum = true
		var q := int(r.q)
		var id := int(r.i)
		_linha(_nome(str(r.k), str(r.x)) + (" ×%d" % q if str(r.k) == "m" else ""), "%d ouro · %s" % [int(r.p), _restam(int(r.e))], [["Cancelar", func(): cancelar(id)]])
	if not algum:
		_col.add_child(UiKit.label("Você não tem anúncios.", 13, UiKit.DIM))
