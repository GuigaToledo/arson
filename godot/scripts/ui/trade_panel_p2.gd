## Parte 2 de 4 de trade_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/ui/trade_panel_p1.gd"


# ------------------------------------------------------------ ofertas
func oferecer_item(id: String) -> bool:
	if not _pode_editar() or ItemDB.get_item(id) == null:
		return false
	if not _na_bolsa(player.bag, id) or _vestido(id):
		return false
	var lista: Array = minha["itens"]
	if lista.has(id):
		return false
	if lista.size() >= 40:
		return false
	lista.append(id)
	_mudar()
	return true


func tirar_item(id: String) -> void:
	if not _pode_editar():
		return
	var lista: Array = minha["itens"]
	if not lista.has(id):
		return
	lista.erase(id)
	_mudar()


func oferecer_saque(id: String, q: int) -> bool:
	if not _pode_editar() or q <= 0 or q > QTD_MAX or not Loot.DATA.has(id):
		return false
	var tem: int = int(player.loot.get(id, 0))
	var saque: Dictionary = minha["saque"]
	var ja: int = int(saque.get(id, 0))
	if ja + q > tem:
		return false
	saque[id] = ja + q
	_mudar()
	return true


func tirar_saque(id: String) -> void:
	if not _pode_editar():
		return
	var saque: Dictionary = minha["saque"]
	if not saque.has(id):
		return
	saque.erase(id)
	_mudar()


func oferecer_ouro(n: int) -> bool:
	if not _pode_editar() or n < 0 or n > player.gold or n > OURO_MAX:
		return false
	if n == int(minha["ouro"]):
		return false
	minha["ouro"] = n
	_mudar()
	return true


const Vitrine := preload("res://scripts/ui/vitrine.gd")
var _memoria := {}


## O lado de cada um: quadro com o que está na mesa. Tocar no que é seu tira da oferta.
func _mesa(titulo: String, oferta: Dictionary, meu: bool) -> Control:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", UiKit.quadro(14.0))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.custom_minimum_size.y = 150
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	q.add_child(v)
	var pronto: bool = eu_pronto if meu else ele_pronto
	var l := UiKit.title(titulo + ("  ·  pronto" if pronto else ""), 15)
	if pronto:
		l.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	v.add_child(l)
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(rol)
	var g := HFlowContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 6)
	rol.add_child(g)
	for id in oferta["itens"]:
		var s := str(id)
		var it := ItemDB.get_item(s)
		if it != null:
			_na_mesa(g, {"item": it, "nome": _nome_item(s)}, tirar_item.bind(s) if meu else Callable())
	for k in oferta["saque"]:
		var sid := str(k)
		_na_mesa(g, {"loot": sid, "q": int(oferta["saque"][k]), "nome": "%s ×%d" % [Loot.nome(sid), int(oferta["saque"][k])]}, tirar_saque.bind(sid) if meu else Callable())
	if g.get_child_count() == 0 and int(oferta.get("ouro", 0)) == 0:
		g.add_child(UiKit.label("Nada na mesa ainda.", 13, UiKit.DIM))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.add_child(Vitrine.espaco({"arte": load("res://assets/itens/mat/moeda_f.png")}, 24))
	var o := UiKit.label(Vitrine.milhar(int(oferta.get("ouro", 0))), 15, UiKit.MOEDA, true)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(o)
	if meu and _pode_editar():
		var tenho := int(oferta["ouro"])
		for par in [["+100", 100], ["+1.000", 1000], ["Tudo", player.gold]]:
			var mais: int = par[1]
			h.add_child(UiKit.botao(str(par[0]), func(): oferecer_ouro(mini(player.gold, tenho + mais)), 12))
		if tenho > 0:
			h.add_child(UiKit.botao("Zerar", func(): oferecer_ouro(0), 12))
	v.add_child(h)
	return q


func _na_mesa(g: Control, e: Dictionary, tirar: Callable) -> void:
	var s := Vitrine.espaco(e, 48)
	s.tooltip_text = str(e.nome) + ("\nToque para tirar" if tirar.is_valid() and _pode_editar() else "")
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	if tirar.is_valid() and _pode_editar():
		s.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				tirar.call())
		s.set_meta("foco_clique", true)
	g.add_child(s)


func _nome_item(id: String) -> String:
	var it := ItemDB.get_item(id)
	if it == null:
		return id
	var s := "%s (nv %d)" % [it.display_name, it.level_req]
	return s if it.detalhes == "" else s + "\n" + it.detalhes


## O que ainda dá para oferecer da mochila.
func _da_mochila() -> Array:
	player.compactar_bolsa()
	var out := []
	for id in player.bag:
		var s := str(id)
		var it := ItemDB.get_item(s)
		if it != null and not _vestido(s) and not minha["itens"].has(s):
			out.append({"id": s, "nome": it.display_name, "item": it, "grupo": "Equipamentos", "acoes": [["Oferecer", func(): oferecer_item(s), true]]})
	for k in player.loot:
		var lid := str(k)
		var livre: int = int(player.loot[k]) - int(minha["saque"].get(lid, 0))
		if livre > 0:
			out.append({"id": "m:" + lid, "nome": Loot.nome(lid), "loot": lid, "q": livre, "grupo": "Materiais", "texto": "%d ainda com você." % livre,
				"acoes": [["Oferecer 1", func(): oferecer_saque(lid, 1), true], ["10", func(): oferecer_saque(lid, 10), false, livre >= 10], ["Tudo", func(): oferecer_saque(lid, livre)]]})
	return out


func _render() -> void:
	if _col == null:
		return
	for f in _col.get_children():
		f.queue_free()
	_col.add_child(UiKit.cabeca("Troca com %s" % nome_parceiro))
	var st := "Montem as ofertas e apertem Pronto. Depois, Confirmar."
	if fase == "selo":
		st = "Ofertas travadas. Concluindo a troca…"
	elif eu_confirmei:
		st = "Você confirmou. Esperando %s." % nome_parceiro
	elif eu_pronto and ele_pronto:
		st = "Os dois prontos. Aperte Confirmar."
	elif eu_pronto:
		st = "Você está pronto. Esperando %s." % nome_parceiro
	elif ele_pronto:
		st = "%s está pronto." % nome_parceiro
	var aviso := UiKit.label(st, 14, UiKit.DIM)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_col.add_child(aviso)
	var mesa := HBoxContainer.new()
	mesa.add_theme_constant_override("separation", 10)
	mesa.add_child(_mesa("Você oferece", minha, true))
	mesa.add_child(_mesa("%s oferece" % nome_parceiro, deles, false))
	_col.add_child(mesa)
	if _pode_editar():
		var vi := Vitrine.new()
		vi.vazio = "Nada solto na mochila para oferecer."
		_col.add_child(vi)
		vi.montar(_da_mochila(), player, _memoria)
	else:
		for lado: Control in mesa.get_children():
			lado.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mesa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 6)
	if fase == "":
		if eu_pronto:
			var alt := UiKit.botao("Alterar", desmarcar, 14)
			alt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botoes.add_child(alt)
		else:
			var pr := UiKit.botao("Pronto", marcar_pronto, 14, true)
			pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pr.disabled = deles_rev <= 0
			botoes.add_child(pr)
		var cf := UiKit.botao("Confirmar", confirmar, 14, true)
		cf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cf.disabled = not (eu_pronto and ele_pronto and not eu_confirmei)
		botoes.add_child(cf)
	var fechar := UiKit.botao("Fechar", func(): _cancelar("fechou", true), 14)
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(fechar)
	_col.add_child(botoes)


func _montar_janela() -> void:
	_sumir_janela()
	NpcDialog.talking = true
	_camada = CanvasLayer.new()
	_camada.layer = 5
	add_child(_camada)
	_col = UiKit.montar_janela(_camada, Vector2(900, 590), func(): _cancelar("fechou", true))
	_render()


func _abrir(uid: String, nome: String, convidei: bool) -> void:
	parceiro = uid
	nome_parceiro = _nome_de(nome)
	eu_convidei = convidei
	aberta = true
	minha_rev = 1
	deles_rev = 0
	minha = {"itens": [], "saque": {}, "ouro": 0}
	deles = {"itens": [], "saque": {}, "ouro": 0}
	eu_pronto = false
	ele_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	fase = ""
	fase_t = 0.0
	_sync_t = 2.0
	concluiu = false
	_pode_desfazer = false
	_montar_janela()
	_enviar_oferta()
	_atualizar_botao()


func aceitar() -> void:
	if convite_de == "" or aberta:
		return
	var rp := _remoto(convite_de)
	if rp == null or not _perto(rp):
		_recusar(false)
		return
	var uid := convite_de
	var nome := convite_nome
	convite_de = ""
	texto_pedido = ""
	_sumir_pedido()
	_enviar_para(uid, {"k": "aceitar", "de": _nome_de(player.display_name)})
	_abrir(uid, nome, false)


# ------------------------------------------------------------ janela
func _mostrar_pedido() -> void:
	_sumir_pedido()
	NpcDialog.talking = true
	_pedido = CanvasLayer.new()
	_pedido.layer = 6
	add_child(_pedido)
	var col := UiKit.montar_janela(_pedido, Vector2(460, 190), func(): _recusar(false))
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(UiKit.cabeca(texto_pedido, 18))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	for b: Button in [UiKit.botao("Aceitar", aceitar, 15, true), UiKit.botao("Recusar", func(): _recusar(false), 15)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_child(b)
	col.add_child(linha)
	_atualizar_botao()


func _ao_convite(de_uid: String, e: Dictionary) -> void:
	if aberta or convite_de != "" or convite_para != "":
		return
	var rp := _remoto(de_uid)
	if rp == null or not _perto(rp):
		return
	convite_de = de_uid
	convite_nome = _nome_de(str(e.get("de", rp.display_name)))
	convite_t = ESPERA
	texto_pedido = "%s quer trocar" % convite_nome
	_mostrar_pedido()
	if _papel == "b":
		aceitar()


func _ao_aceitar(de_uid: String, e: Dictionary) -> void:
	if aberta or convite_para == "" or de_uid != convite_para:
		return
	var uid := convite_para
	var nome := _nome_de(str(e.get("de", nome_parceiro)))
	convite_para = ""
	_abrir(uid, nome, true)


func _ao_cancelar() -> void:
	if _saindo:
		return
	if not aberta and convite_de == "" and convite_para == "":
		return
	_saindo = true
	convite_de = ""
	convite_para = ""
	texto_pedido = ""
	_sumir_pedido()
	_fechar_sessao()
	_msg("A troca foi cancelada.")
	_saindo = false


func _num(v) -> int:
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	return -999999


# ------------------------------------------------------------ validar e aplicar
func _limpar(e: Dictionary) -> Dictionary:
	var ouro := _num(e.get("ouro", 0))
	if ouro < 0 or ouro > OURO_MAX:
		return {"erro": true}
	var bruto = e.get("itens", [])
	if not bruto is Array:
		return {"erro": true}
	var itens: Array = []
	for it in bruto:
		var s: String = str(it).substr(0, 80)
		if s == "" or ItemDB.get_item(s) == null:
			continue
		if itens.has(s) or itens.size() >= 40:
			continue
		itens.append(s)
	var br = e.get("saque", {})
	if not br is Dictionary:
		return {"erro": true}
	var saque: Dictionary = {}
	for k in br:
		var kk: String = str(k).substr(0, 40)
		var q := _num(br[k])
		if q < 0:
			return {"erro": true}
		if q == 0 or q > QTD_MAX or not Loot.DATA.has(kk):
			continue
		saque[kk] = q
	return {"itens": itens, "saque": saque, "ouro": ouro}


func _lista_igual(a, b) -> bool:
	if not a is Array or not b is Array or a.size() != b.size():
		return false
	for i in a.size():
		var sa: String = str(a[i])
		var sb: String = str(b[i])
		if sa != sb:
			return false
	return true


func _saque_igual(a, b) -> bool:
	if not a is Dictionary or not b is Dictionary or a.size() != b.size():
		return false
	for k in a:
		if _num(a[k]) != _num(b.get(k, -1)):
			return false
	return true


func _oferta_igual(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("ouro", 0)) != int(b.get("ouro", 0)):
		return false
	if not _lista_igual(a.get("itens", []), b.get("itens", [])):
		return false
	return _saque_igual(a.get("saque", {}), b.get("saque", {}))


func _ao_oferta(e: Dictionary) -> void:
	if not aberta:
		return
	var rev := _num(e.get("rev", -1))
	if rev <= 0 or rev < deles_rev:
		return
	var limpa := _limpar(e)
	if limpa.has("erro"):
		return
	if rev == deles_rev:
		if not _oferta_igual(limpa, deles):
			return
		ele_pronto = bool(e.get("pronto", false))
		if not ele_pronto:
			ele_confirmou = false
			eu_confirmei = false
		_render()
		return
	deles = limpa
	deles_rev = rev
	eu_pronto = false
	ele_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	if fase == "selo":
		_cancelar("a oferta mudou", true)
		return
	_enviar_oferta()
	_render()


func _ao_confirmar(e: Dictionary) -> void:
	if not aberta or fase != "":
		return
	if _num(e.get("rev", -1)) != deles_rev or _num(e.get("vrev", -1)) != minha_rev:
		return
	if not eu_pronto or not ele_pronto:
		return
	ele_confirmou = true
	if eu_confirmei and eu_convidei:
		_iniciar_fechar()
	else:
		_render()


func _pacote_bate(e: Dictionary) -> bool:
	if _num(e.get("ouro", -1)) != int(deles["ouro"]) or _num(e.get("ouro2", -1)) != int(minha["ouro"]):
		return false
	if not _lista_igual(e.get("itens", []), deles["itens"]):
		return false
	if not _lista_igual(e.get("itens2", []), minha["itens"]):
		return false
	if not _saque_igual(e.get("saque", {}), deles["saque"]):
		return false
	return _saque_igual(e.get("saque2", {}), minha["saque"])
