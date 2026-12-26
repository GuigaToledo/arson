extends CanvasLayer
## Leilão de itens e materiais (tecla L ou botão "Leilão"). Os anúncios ficam no servidor do jogo
## (net/leilao_casa.gd). Aqui só se pede e se mostra. Nada muda na mochila ou no ouro antes da
## confirmação do servidor. Sem class_name.

const Vitrine := preload("res://scripts/ui/vitrine.gd")
static var inst
var player: Player
## Teste: casa local no lugar do servidor.
var casa_local = null

var _caixa: PanelContainer
var _col: VBoxContainer
var _aba := "comprar"
var _memoria := {}  # o que está escolhido e buscado em cada aba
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
		_caixa.get_parent().queue_free()
		_caixa = null
		_col = null
		NpcDialog.talking = false
		return
	_col = UiKit.montar_janela(self, Vector2(900, 560), toggle)
	_caixa = _col.get_parent()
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


# ------------------------------------------------------------ o vendedor contratado (world/empregados_mundo.gd)
func bau_tem_a_receber() -> bool:
	return int(_pend.get("ouro", 0)) > 0


## Anuncia do baú de casa pelo dobro do preço de loja. O material só sai de lá depois que a casa confirma.
func vender_do_bau(x: String, q: int) -> void:
	if q < 1 or not _online():
		return
	_pedir("vender", {"k": "m", "x": x, "q": q, "p": maxi(1, 2 * q * Loot.preco(x))}, func(e: Dictionary):
		if not bool(e.get("ok", false)):
			return
		HouseStore.conferir()
		var tem := int(HouseStore.saque.get(x, 0))
		if tem < q:
			_pedir("cancelar", {"id": int(e.id), "descartar": true}, Callable())
			return
		if tem == q:
			HouseStore.saque.erase(x)
		else:
			HouseStore.saque[x] = tem - q
		HouseStore.gravar_com(player)
		load("res://scripts/game/registro.gd").add("saque", "Ulisses anunciou %d %s no leilão por %d de ouro." % [q, Loot.nome(x), maxi(1, 2 * q * Loot.preco(x))])
		atualizar())


## O ouro das vendas e o material que voltou vão para o baú; equipamento volta para a mochila, como no botão Receber.
func receber_no_bau() -> void:
	if not _online():
		return
	_pedir("receber", {}, func(e: Dictionary):
		if not bool(e.get("ok", false)):
			return
		HouseStore.conferir()
		var ouro := int(e.get("ouro", 0))
		HouseStore.ouro += ouro
		var mats: Dictionary = e.get("mats", {})
		for m in mats:
			HouseStore.saque[str(m)] = int(HouseStore.saque.get(str(m), 0)) + int(mats[m])
		for id in e.get("itens", []):
			_entregar("i", str(id), 1)
		_pend = {"ouro": 0, "n": 0}
		HouseStore.gravar_com(player)
		if ouro > 0:
			load("res://scripts/game/registro.gd").add("saque", "Ulisses guardou no baú %d de ouro das vendas do leilão." % ouro))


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
	_col.add_child(UiKit.cabeca("Leilão"))
	if not _servidor_ok or not _online():
		var av := UiKit.label("O leilão só funciona com o servidor do jogo ligado e conectado.", 15, UiKit.AVISO)
		av.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_col.add_child(av)
		return
	var espera: bool = int(_pend.get("ouro", 0)) > 0 or int(_pend.get("n", 0)) > 0
	_col.add_child(UiKit.abas([["comprar", "Comprar"], ["vender", "Vender"], ["meus", "Meus anúncios" + (" (!)" if espera else "")]], _aba, func(a: String):
		_aba = a
		_msg = ""
		_render()))
	var faixa := HBoxContainer.new()
	faixa.add_theme_constant_override("separation", 8)
	faixa.add_child(Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 24))
	faixa.add_child(UiKit.label(Vitrine.milhar(player.gold), 15, UiKit.MOEDA, true))
	var m := UiKit.label(_msg, 13, Color(0.7, 1, 0.75))
	m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faixa.add_child(m)
	_col.add_child(faixa)
	if _aba == "comprar":
		faixa.add_child(UiKit.botao("Ordem: " + ("preço" if _ordem == "p" else "nome"), func():
			_ordem = "n" if _ordem == "p" else "p"
			_render(), 13))
		faixa.add_child(UiKit.botao("Atualizar", atualizar, 13))
		_aba_comprar()
	elif _aba == "vender":
		_aba_vender()
	else:
		_aba_meus()


func _vitrine(lista: Array, vazio: String) -> void:
	if not _memoria.has(_aba):
		_memoria[_aba] = {}
	var v := Vitrine.new()
	v.vazio = vazio
	v.so_mochila = true  # o leilão usa só o ouro que está com você
	_col.add_child(v)
	v.montar(lista, player, _memoria[_aba])


## Entrada da vitrine para um item (k = "i") ou material (k = "m").
func _entrada(k: String, x: String, q: int, extra: Dictionary) -> Dictionary:
	var e := {"id": k + ":" + x, "nome": Loot.nome(x) if k == "m" else x, "grupo": "Materiais"}
	if k == "m":
		e.loot = x
		e.q = q
	else:
		var it := ItemDB.get_item(x)
		if it != null:
			e.item = it
			e.nome = it.display_name
			e.grupo = EquipSlot.slot_name(it.slot)
	e.merge(extra, true)
	return e


func _aba_comprar() -> void:
	var lista: Array = _rows.duplicate()
	if _ordem == "p":
		lista.sort_custom(func(a, b): return float(a.p) / maxi(1, int(a.q)) < float(b.p) / maxi(1, int(b.q)))
	else:
		lista.sort_custom(func(a, b): return _nome(str(a.k), str(a.x)) < _nome(str(b.k), str(b.x)))
	var out := []
	for r in lista:
		var row: Dictionary = r
		var q := int(row.q)
		var meu := bool(row.m)
		out.append(_entrada(str(row.k), str(row.x), q, {"id": str(int(row.i)), "preco": int(row.p), "feito": meu,
			"texto": "%sVendido por %s\nTermina em %s" % ["%d unidades, %.1f de ouro cada\n" % [q, float(row.p) / q] if q > 1 else "", str(row.d), _restam(int(row.e))],
			"aviso": "Este anúncio é seu." if meu else "", "acoes": [] if meu else [["Comprar", func(): comprar(row), true, not _ocupado and player.gold >= int(row.p)]]}))
	_vitrine(out, "Ninguém está vendendo nada agora.")


func _aba_vender() -> void:
	if _sel_x != "":
		_ficha_anuncio()
		return
	var out := []
	for id in player.bag:
		var s := str(id)
		if not _vestido(s) and ItemDB.get_item(s) != null:
			out.append(_entrada("i", s, 1, {"acoes": [["Anunciar", _escolher.bind("i", s), true]]}))
	for k in player.loot:
		var m := str(k)
		if int(player.loot[k]) > 0 and Loot.DATA.has(m):
			out.append(_entrada("m", m, int(player.loot[k]), {"texto": "Você tem %d." % int(player.loot[k]), "acoes": [["Anunciar", _escolher.bind("m", m), true]]}))
	out.sort_custom(func(a, b): return str(a.nome) < str(b.nome))
	_vitrine(out, "Você não tem nada solto para anunciar.")


## Quantidade e preço do que vai a leilão.
func _ficha_anuncio() -> void:
	var ca := PanelContainer.new()
	ca.add_theme_stylebox_override("panel", UiKit.quadro(22.0))
	ca.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(ca)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	ca.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	topo.add_child(Vitrine.espaco(_entrada(_sel_k, _sel_x, _sel_q, {}), 72))
	topo.add_child(UiKit.title(_nome(_sel_k, _sel_x) + (" ×%d" % _sel_q if _sel_k == "m" else ""), 18))
	v.add_child(topo)
	v.add_child(UiKit.divisor())
	if _sel_k == "m":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		h.add_child(UiKit.label("Quantidade", 14))
		var tem := int(player.loot.get(_sel_x, 0))
		for d in [-100, -10, -1, 1, 10, 100]:
			h.add_child(UiKit.botao("%+d" % d, func():
				_sel_q = clampi(_sel_q + d, 1, maxi(1, tem))
				_render(), 13))
		h.add_child(UiKit.botao("Tudo", func():
			_sel_q = maxi(1, tem)
			_render(), 13))
		v.add_child(h)
	var le := LineEdit.new()
	le.placeholder_text = "Preço total em ouro"
	le.text = _preco_txt
	le.custom_minimum_size = Vector2(260, 38)
	le.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	le.add_theme_stylebox_override("normal", UiKit.inner(Color(UiKit.POCO, 0.95), UiKit.FIO, 4, 8))
	le.text_changed.connect(func(t: String): _preco_txt = t)
	v.add_child(le)
	var tx := UiKit.label("O leilão fica com 5% do preço. O anúncio dura 7 dias e você pode ter até 20.", 13, UiKit.DIM)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tx)
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(folga)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var b1 := UiKit.botao("Anunciar", anunciar, 15, true)
	b1.disabled = _ocupado
	var b2 := UiKit.botao("Escolher outro", func():
		_sel_x = ""
		_render(), 15)
	for b: Button in [b1, b2]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	v.add_child(hb)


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
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UiKit.label("Esperando por você: %s de ouro e %d devoluções." % [Vitrine.milhar(ouro), n] if ouro > 0 or n > 0 else "Nada para receber por enquanto.", 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := UiKit.botao("Receber", receber_ganhos, 14, true)
	b.disabled = _ocupado or (ouro <= 0 and n <= 0)
	b.custom_minimum_size.x = 150
	h.add_child(b)
	_col.add_child(h)
	var out := []
	for r in _rows:
		if bool(r.m):
			var id := int(r.i)
			out.append(_entrada(str(r.k), str(r.x), int(r.q), {"id": str(id), "preco": int(r.p), "venda": true, "prefixo": "Seu preço:", "texto": "Termina em %s" % _restam(int(r.e)), "acoes": [["Cancelar anúncio", func(): cancelar(id), false, not _ocupado]]}))
	_vitrine(out, "Você não tem anúncios.")
