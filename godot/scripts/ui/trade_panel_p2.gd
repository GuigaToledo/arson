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


func _linha(texto: String, botao_txt: String, acao: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := UiKit.label(texto, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := UiKit.button(botao_txt, acao, 13)
	b.custom_minimum_size = Vector2(96, 36)
	h.add_child(b)
	_col.add_child(h)


func _nome_item(id: String) -> String:
	var it := ItemDB.get_item(id)
	if it == null:
		return id
	var s := "%s (nv %d)" % [it.display_name, it.level_req]
	return s if it.detalhes == "" else s + " — " + it.detalhes


func _listar_minha() -> void:
	if player != null:
		player.compactar_bolsa()
	var itens: Array = minha["itens"]
	var saque: Dictionary = minha["saque"]
	if itens.is_empty() and saque.is_empty() and int(minha["ouro"]) == 0:
		_col.add_child(UiKit.label("Nada na oferta.", 13, UiKit.DIM))
	for id in itens:
		var s: String = str(id)
		if _pode_editar():
			_linha(_nome_item(s), "Tirar", func(): tirar_item(s))
		else:
			_col.add_child(UiKit.label(_nome_item(s), 14))
	for k in saque:
		var sid: String = str(k)
		var q: int = int(saque[k])
		if _pode_editar():
			_linha("%s ×%d" % [Loot.nome(sid), q], "Tirar", func(): tirar_saque(sid))
		else:
			_col.add_child(UiKit.label("%s ×%d" % [Loot.nome(sid), q], 14))
	if int(minha["ouro"]) > 0:
		_col.add_child(UiKit.label("%d ouro" % int(minha["ouro"]), 14, Color(1, 0.85, 0.35)))
	if not _pode_editar():
		return
	_col.add_child(UiKit.label("Na bolsa (sem o que está vestido)", 13, UiKit.DIM))
	var algum := false
	for id in player.bag:
		var s2: String = str(id)
		if _vestido(s2) or itens.has(s2):
			continue
		if ItemDB.get_item(s2) == null:
			continue
		algum = true
		_linha(_nome_item(s2), "Oferecer", func(): oferecer_item(s2))
	if not algum:
		_col.add_child(UiKit.label("Nenhum item solto.", 13, UiKit.DIM))
	for k2 in player.loot:
		var lid: String = str(k2)
		var tem: int = int(player.loot[k2])
		var ja: int = int(saque.get(lid, 0))
		if tem <= ja:
			continue
		_linha("%s ×%d (oferta %d)" % [Loot.nome(lid), tem, ja], "+1", func(): oferecer_saque(lid, 1))
		if tem - ja >= 10:
			_linha("%s +10" % Loot.nome(lid), "+10", func(): oferecer_saque(lid, 10))
	_linha("Ouro na oferta: %d" % int(minha["ouro"]), "+10", func(): oferecer_ouro(mini(player.gold, int(minha["ouro"]) + 10)))
	_linha("Pôr mais ouro", "+100", func(): oferecer_ouro(mini(player.gold, int(minha["ouro"]) + 100)))
	_linha("Oferecer todo o ouro", "Tudo", func(): oferecer_ouro(player.gold))
	if int(minha["ouro"]) > 0:
		_linha("Tirar o ouro da oferta", "Zerar", func(): oferecer_ouro(0))


func _listar_deles() -> void:
	var itens: Array = deles["itens"]
	var saque: Dictionary = deles["saque"]
	for id in itens:
		_col.add_child(UiKit.label(_nome_item(str(id)), 14))
	for k in saque:
		var sid: String = str(k)
		_col.add_child(UiKit.label("%s ×%d" % [Loot.nome(sid), int(saque[k])], 14))
	if int(deles.get("ouro", 0)) > 0:
		_col.add_child(UiKit.label("%d ouro" % int(deles["ouro"]), 14, Color(1, 0.85, 0.35)))
	if ele_pronto:
		_col.add_child(UiKit.label("%s marcou pronto." % nome_parceiro, 13, Color(0.65, 1, 0.7)))


func _render() -> void:
	if _col == null:
		return
	for f in _col.get_children():
		f.queue_free()
	_col.add_child(UiKit.title("Troca com %s" % nome_parceiro, 22))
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
	_col.add_child(UiKit.label("Ouro com você: %d" % player.gold, 13, UiKit.DIM))
	_col.add_child(UiKit.title("Sua oferta", 16))
	_listar_minha()
	_col.add_child(UiKit.title("Oferta de %s" % nome_parceiro, 16))
	_listar_deles()
	if deles_rev <= 0:
		_col.add_child(UiKit.label("Ainda sem oferta.", 13, UiKit.DIM))
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 6)
	if fase == "":
		if eu_pronto:
			var alt := UiKit.button("Alterar", desmarcar, 14)
			alt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			botoes.add_child(alt)
		else:
			var pr := UiKit.button("Pronto", marcar_pronto, 14, true)
			pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pr.disabled = deles_rev <= 0
			botoes.add_child(pr)
		var cf := UiKit.button("Confirmar", confirmar, 14, true)
		cf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cf.disabled = not (eu_pronto and ele_pronto and not eu_confirmei)
		botoes.add_child(cf)
	var fechar := UiKit.button("Fechar", func(): _cancelar("fechou", true), 14)
	fechar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(fechar)
	_col.add_child(botoes)


func _montar_janela() -> void:
	_sumir_janela()
	NpcDialog.talking = true
	_camada = CanvasLayer.new()
	_camada.layer = 5
	add_child(_camada)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(centro)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UiKit.box())
	centro.add_child(caixa)
	UiKit.fechar_x(caixa, func(): _cancelar("fechou", true))
	var vp := get_viewport().get_visible_rect().size
	var r := UiKit.center_rect(vp, Vector2(600, 440))
	var rolagem := ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.custom_minimum_size = Vector2(r.size.x - 28, minf(r.size.y, vp.y - 40.0))
	caixa.add_child(rolagem)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 6)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_col)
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
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pedido.add_child(centro)
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", UiKit.box())
	centro.add_child(caixa)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	caixa.add_child(col)
	col.add_child(UiKit.title(texto_pedido, 20))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var ok := UiKit.button("Aceitar", aceitar, 15, true)
	ok.custom_minimum_size = Vector2(140, 44)
	var no := UiKit.button("Recusar", func(): _recusar(false), 15)
	no.custom_minimum_size = Vector2(140, 44)
	linha.add_child(ok)
	linha.add_child(no)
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
