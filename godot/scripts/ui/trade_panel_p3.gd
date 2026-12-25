## Parte 3 de 4 de trade_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/ui/trade_panel_p2.gd"


func _ao_fechar(e: Dictionary) -> void:
	if not aberta or eu_convidei or fase != "" or not eu_confirmei or not ele_confirmou:
		return
	if _num(e.get("rev", -1)) != deles_rev or _num(e.get("vrev", -1)) != minha_rev:
		return
	if not _pacote_bate(e):
		return
	var sim := _simular()
	if sim.has("erro"):
		_cancelar(str(sim["erro"]), true)
		return
	fase = "selo"
	fase_t = ESPERA
	_enviar_para(parceiro, {"k": "selo", "ok": true, "rev": minha_rev, "vrev": deles_rev})
	_render()


func _sucesso_ui() -> void:
	_saindo = true
	_fechar_sessao()
	_msg("Troca concluída.")
	_saindo = false


func _mutar() -> bool:
	var sim := _simular()
	if sim.has("erro"):
		return false
	_des_bag = player.bag.duplicate()
	_des_loot = player.loot.duplicate(true)
	_des_ouro = player.gold
	player.bag = sim["bag"]
	player.loot = sim["loot"]
	player.gold = int(sim["gold"])
	for id in deles["itens"]:
		ItemDB.get_item(str(id))
	_pode_desfazer = true
	concluiu = true
	salvou += 1
	player.renovar_itens()      # peça antiga vinda de quem ainda não atualizou
	player.save()
	return true


func _ao_selo(e: Dictionary) -> void:
	if not aberta or not eu_convidei or fase != "selo":
		return
	if _num(e.get("rev", -1)) != deles_rev or _num(e.get("vrev", -1)) != minha_rev:
		return
	if not bool(e.get("ok", false)):
		_cancelar("bolsa", true)
		return
	if not _mutar():
		_cancelar("bolsa", true)
		return
	# se o outro lado não conseguir aplicar, ele pede para desfazer
	_des_uid = parceiro
	_des_ms = Time.get_ticks_msec()
	_enviar_para(parceiro, _pacote("aplicar"))
	_sucesso_ui()


func _ao_aplicar(e: Dictionary) -> void:
	if not aberta or eu_convidei or fase != "selo":
		return
	if _num(e.get("rev", -1)) != deles_rev or _num(e.get("vrev", -1)) != minha_rev:
		return
	if not _pacote_bate(e):
		return
	if not _mutar():
		_enviar_para(parceiro, {"k": "reverter"})
		_saindo = true
		_fechar_sessao()
		_msg("A troca foi cancelada. Nada foi alterado.")
		_saindo = false
		return
	_sucesso_ui()


func _ao_reverter() -> void:
	if not _pode_desfazer:
		_ao_cancelar()
		return
	player.bag = _des_bag.duplicate()
	player.loot = _des_loot.duplicate(true)
	player.gold = _des_ouro
	_pode_desfazer = false
	concluiu = false
	salvou += 1
	player.save()
	_saindo = true
	_fechar_sessao()
	_msg("A troca foi cancelada. Nada foi alterado.")
	_saindo = false


# ------------------------------------------------------------ rede
func receber(e: Dictionary) -> void:
	if player == null or str(e.get("t", "")) != "troca":
		return
	var de_uid := str(e.get("from", ""))
	if de_uid == "":
		return
	if NetSync.inst and NetSync.inst.uid != "" and de_uid == NetSync.inst.uid:
		return
	var para := str(e.get("to", ""))
	if para != "" and NetSync.inst and NetSync.inst.uid != "" and para != NetSync.inst.uid:
		return
	var k := str(e.get("k", ""))
	if k == "reverter" and _pode_desfazer and de_uid == _des_uid and Time.get_ticks_msec() - _des_ms < 8000:
		_ao_reverter()
		return
	if aberta:
		if de_uid != parceiro:
			return
	elif convite_para != "":
		if de_uid != convite_para:
			return
	elif convite_de != "":
		if de_uid != convite_de and k != "cancelar":
			return
	elif k != "convite":
		return
	match k:
		"convite":
			_ao_convite(de_uid, e)
		"aceitar":
			_ao_aceitar(de_uid, e)
		"recusar":
			if convite_para != "" and de_uid == convite_para:
				convite_para = ""
				_msg("%s recusou a troca." % nome_parceiro)
				_atualizar_botao()
		"cancelar":
			_ao_cancelar()
		"oferta":
			_ao_oferta(e)
		"confirmar":
			_ao_confirmar(e)
		"fechar":
			_ao_fechar(e)
		"selo":
			_ao_selo(e)
		"aplicar":
			_ao_aplicar(e)
		"reverter":
			_ao_reverter()


func _tem_k(k: String) -> bool:
	for e in enviados:
		if str(e.get("k", "")) == k:
			return true
	return false


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		if aberta:
			_cancelar("fechou", true)
			get_viewport().set_input_as_handled()
		elif convite_de != "":
			_recusar(false)
			get_viewport().set_input_as_handled()
		elif convite_para != "":
			var uid := convite_para
			convite_para = ""
			_enviar_para(uid, {"k": "cancelar"})
			_atualizar_botao()
			get_viewport().set_input_as_handled()


func _pacote_deles() -> Dictionary:
	return {
		"k": "fechar",
		"rev": deles_rev,
		"vrev": minha_rev,
		"itens": _dup_lista(deles["itens"]),
		"saque": _dup_saque(deles["saque"]),
		"ouro": int(deles["ouro"]),
		"itens2": _dup_lista(minha["itens"]),
		"saque2": _dup_saque(minha["saque"]),
		"ouro2": int(minha["ouro"]),
	}


func _solto() -> String:
	for id in player.bag:
		var s: String = str(id)
		if not _vestido(s) and ItemDB.get_item(s) != null:
			return s
	return ""


func _vestido_um() -> String:
	if player.equipment == null:
		return ""
	for v in player.equipment.to_ids().values():
		return str(v)
	return ""


func _foto() -> Dictionary:
	return {
		"bag": player.bag.duplicate(),
		"loot": player.loot.duplicate(true),
		"gold": player.gold,
		"task": player.task.duplicate(true),
		"vest": player.equipment.to_ids().duplicate(true),
	}


func _foto_igual(a: Dictionary, b: Dictionary) -> bool:
	return str(a["bag"]) == str(b["bag"]) and str(a["loot"]) == str(b["loot"]) and int(a["gold"]) == int(b["gold"]) and str(a["task"]) == str(b["task"]) and str(a["vest"]) == str(b["vest"])


func _inj(d: Dictionary, de := "falso") -> void:
	d["t"] = "troca"
	d["from"] = de
	if not d.has("to"):
		d["to"] = "local"
	var volta = JSON.parse_string(JSON.stringify(d))
	if volta is Dictionary:
		receber(volta)


func _testes() -> bool:
	# no computador o botão fica escondido (a troca é pela tecla G); no celular aparece
	botao_na_tela = false
	_atualizar_botao()
	if botao == null or botao.visible:
		print("TROCA passo falhou: botao no computador")
		return false
	botao_na_tela = true
	_atualizar_botao()
	if not botao.visible:
		print("TROCA passo falhou: botao")
		return false
	_inj({"k": "convite", "de": "Fulano"})
	if texto_pedido != "Fulano quer trocar" or _pedido == null:
		print("TROCA passo falhou: convite")
		return false
	enviados.clear()
	_vigiar(21.0)
	if convite_de != "" or not _tem_k("recusar"):
		print("TROCA passo falhou: expirou")
		return false
	_falso.global_position = player.global_position
	_atualizar_botao()
	enviados.clear()
	pedir()
	if convite_para != "falso" or not _tem_k("convite") or botao.visible:
		print("TROCA passo falhou: pedir")
		return false
	_falso.global_position = player.global_position + Vector2(900, 700)
	enviados.clear()
	_vigiar(0.1)
	if convite_para != "" or aberta or not _tem_k("cancelar"):
		print("TROCA passo falhou: distancia")
		return false
	_falso.global_position = player.global_position
	player.bag = ItemDB.Classe.kit(1, "arcanista")
	player.equipment.equip(ItemDB.get_item("classe.1.arcanista.peito"))
	player.gold = 500
	player.loot = {"osso": 5, "gosma_verde": 3}
	player.task = {"kind": "coletar", "type": "rato", "item": "gosma_verde", "need": 10, "count": 1, "xp": 1, "ouro": 1, "titulo": "t"}
	var solto := _solto()
	var vestido := _vestido_um()
	if solto == "" or vestido == "":
		print("TROCA passo falhou: itens iniciais")
		return false
	var receber := "anel.3"
	if player.bag.has(receber) or receber == solto:
		receber = "amu.3"
	var unico := "classe.10.arcanista.arma#1.2.3"
	if ItemDB.get_item(unico) == null or player.bag.has(unico):
		print("TROCA passo falhou: unico")
		return false
	enviados.clear()
	pedir()
	_inj({"k": "aceitar", "de": "Fulano"})
	if not aberta or not eu_convidei:
		print("TROCA passo falhou: abrir")
		return false
	var foto := _foto()
	if oferecer_ouro(8000) or oferecer_ouro(-5) or int(minha["ouro"]) != 0:
		print("TROCA passo falhou: ouro invalido")
		return false
	if oferecer_saque("osso", 9) or oferecer_saque("nao_existe", 1) or not (minha["saque"] as Dictionary).is_empty():
		print("TROCA passo falhou: saque invalido")
		return false
	if oferecer_item(vestido) or oferecer_item("item_fantasma") or not (minha["itens"] as Array).is_empty():
		print("TROCA passo falhou: item vestido")
		return false
	_inj({"k": "oferta", "rev": 1, "ouro": 7, "itens": [receber], "saque": {"osso": 2}, "pronto": false})
	if deles_rev != 1 or int(deles["ouro"]) != 7:
		print("TROCA passo falhou: oferta deles")
		return false
	_inj({"k": "oferta", "rev": 2, "ouro": -3, "itens": [], "saque": {}, "pronto": false})
	if deles_rev != 1 or int(deles["ouro"]) != 7:
		print("TROCA passo falhou: ouro negativo")
		return false
	_inj({"k": "oferta", "rev": 2, "ouro": 7, "itens": [], "saque": {"osso": -1}, "pronto": false})
	if int((deles["saque"] as Dictionary).get("osso", 0)) != 2:
		print("TROCA passo falhou: qtd negativa")
		return false
	_inj({"k": "oferta", "rev": 2, "ouro": 7, "itens": ["zzz_nope", receber], "saque": {"osso": 2, "nope": 4}, "pronto": false})
	var ditens: Array = deles["itens"]
	var dsaque: Dictionary = deles["saque"]
	if ditens.has("zzz_nope") or not ditens.has(receber) or dsaque.has("nope"):
		print("TROCA passo falhou: desconhecido")
		return false
	_inj({"k": "oferta", "rev": 3, "ouro": 999, "itens": [], "saque": {}, "pronto": false}, "intruso")
	if int(deles["ouro"]) == 999:
		print("TROCA passo falhou: intruso")
		return false
	if not _foto_igual(foto, _foto()):
		print("TROCA passo falhou: oferta mexeu na bolsa")
		return false
	# revisão antiga não confirma
	if not oferecer_ouro(10):
		print("TROCA passo falhou: oferecer 10")
		return false
	_inj({"k": "oferta", "rev": deles_rev, "ouro": int(deles["ouro"]), "itens": _dup_lista(deles["itens"]), "saque": _dup_saque(deles["saque"]), "pronto": true})
	marcar_pronto()
	if not eu_pronto or not ele_pronto:
		print("TROCA passo falhou: prontos")
		return false
	var rev_velha := minha_rev
	confirmar()
	if not eu_confirmei:
		print("TROCA passo falhou: confirmei")
		return false
	desmarcar()
	if not oferecer_ouro(12) or eu_confirmei or eu_pronto or minha_rev == rev_velha:
		print("TROCA passo falhou: mudanca desmarcou")
		return false
	_inj({"k": "oferta", "rev": deles_rev, "ouro": int(deles["ouro"]), "itens": _dup_lista(deles["itens"]), "saque": _dup_saque(deles["saque"]), "pronto": true})
	marcar_pronto()
	if not eu_pronto or not ele_pronto:
		print("TROCA passo falhou: prontos de novo")
		return false
	enviados.clear()
	_inj({"k": "confirmar", "rev": deles_rev, "vrev": rev_velha})
	if ele_confirmou or fase != "" or concluiu or _tem_k("fechar") or player.gold != 500:
		print("TROCA passo falhou: revisao antiga")
		return false
	_cancelar("teste", false)
	# mochila cheia: coordenador recusa e não tira nada
	player.loot = {"osso": 100000, "gosma_verde": 3}
	var cheia := _foto()
	enviados.clear()
	pedir()
	_inj({"k": "aceitar", "de": "Fulano"})
	if not oferecer_ouro(10):
		print("TROCA passo falhou: ouro cheia")
		return false
	_inj({"k": "oferta", "rev": 1, "ouro": 0, "itens": [receber], "saque": {}, "pronto": false})
	_inj({"k": "oferta", "rev": 1, "ouro": 0, "itens": [receber], "saque": {}, "pronto": true})
	marcar_pronto()
	confirmar()
	_inj({"k": "confirmar", "rev": deles_rev, "vrev": minha_rev})
	if fase != "" or concluiu or player.gold != 500 or not _foto_igual(cheia, _foto()) or not _tem_k("cancelar"):
		print("TROCA passo falhou: bolsa cheia")
		return false
	player.loot = {"osso": 5, "gosma_verde": 3}
	# troca concluída (coordenador): nada sai antes do selo da mesma revisão
	var antes := _foto()
	pedir()
	_inj({"k": "aceitar", "de": "Fulano"})
	if not oferecer_item(solto) or not oferecer_saque("osso", 2) or not oferecer_ouro(40):
		print("TROCA passo falhou: montar oferta")
		return false
	_inj({"k": "oferta", "rev": 1, "ouro": 15, "itens": [receber, unico], "saque": {"gosma_verde": 4}, "pronto": false})
	_inj({"k": "oferta", "rev": 1, "ouro": 15, "itens": [receber, unico], "saque": {"gosma_verde": 4}, "pronto": true})
	marcar_pronto()
	confirmar()
	enviados.clear()
	_inj({"k": "confirmar", "rev": deles_rev, "vrev": minha_rev})
	if fase != "selo" or not _tem_k("fechar") or concluiu or not _foto_igual(antes, _foto()):
		print("TROCA passo falhou: saiu antes do selo fase=", fase, " prontos=", eu_pronto, "/", ele_pronto, " conf=", eu_confirmei, "/", ele_confirmou, " rev=", minha_rev, "/", deles_rev, " sim=", _simular(), " enviados=", enviados, " bag=", player.bag, " loot=", player.loot, " gold=", player.gold, " minha=", minha, " deles=", deles, " foto=", _foto_igual(antes, _foto()))
		return false
	_inj({"k": "selo", "ok": true, "rev": deles_rev, "vrev": minha_rev - 1})
	if concluiu or not _foto_igual(antes, _foto()):
		print("TROCA passo falhou: selo velho")
		return false
	_inj({"k": "selo", "ok": true, "rev": deles_rev, "vrev": minha_rev})
	if not concluiu or salvou != 1 or not _tem_k("aplicar"):
		print("TROCA passo falhou: aplicar")
		return false
	if player.gold != 475 or int(player.loot.get("osso", 0)) != 3 or int(player.loot.get("gosma_verde", 0)) != 7:
		print("TROCA passo falhou: valores ", player.gold, " ", player.loot)
		return false
	if _na_bolsa(player.bag, solto) or not _na_bolsa(player.bag, receber) or not _na_bolsa(player.bag, unico):
		print("TROCA passo falhou: itens finais")
		return false
	if int(player.task.get("count", -1)) != 1:
		print("TROCA passo falhou: missao")
		return false
	if ItemDB.get_item(unico) == null:
		print("TROCA passo falhou: registro unico")
		return false
	var vest_depois := player.equipment.to_ids()
	if str(vest_depois) != str(antes["vest"]):
		print("TROCA passo falhou: vestido")
		return false
	var depois := _foto()
	_inj({"k": "aplicar", "rev": 1, "vrev": 1, "ouro": 999, "ouro2": 0, "itens": [], "itens2": [], "saque": {}, "saque2": {}})
	if not _foto_igual(depois, _foto()):
		print("TROCA passo falhou: aplicar tardio")
		return false
	# convidado: quantidade maior que a oferta é ignorada; aplicar fecha a troca
	var ouro_meio: int = player.gold
	_inj({"k": "convite", "de": "Fulano"})
	aceitar()
	if eu_convidei or not aberta:
		print("TROCA passo falhou: convidado")
		return false
	if not oferecer_ouro(5):
		print("TROCA passo falhou: ouro convidado")
		return false
	_inj({"k": "oferta", "rev": 1, "ouro": 7, "itens": [], "saque": {}, "pronto": false})
	_inj({"k": "oferta", "rev": 1, "ouro": 7, "itens": [], "saque": {}, "pronto": true})
	marcar_pronto()
	confirmar()
	_inj({"k": "confirmar", "rev": 1, "vrev": minha_rev})
	var maior := _pacote("fechar")
	maior["ouro"] = 999
	_inj(maior)
	if fase != "" or player.gold != ouro_meio:
		print("TROCA passo falhou: quantidade maior")
		return false
	_inj(_pacote_deles())
	if fase != "selo" or player.gold != ouro_meio or not _tem_k("selo"):
		print("TROCA passo falhou: fechar sem tirar")
		return false
	var aplicar := _pacote_deles()
	aplicar["k"] = "aplicar"
	var saves := salvou
	_inj(aplicar)
	if not concluiu or player.gold != ouro_meio - 5 + 7 or salvou != saves + 1:
		print("TROCA passo falhou: aplicar convidado ", player.gold)
		return false
	if int(player.task.get("count", -1)) != 1:
		print("TROCA passo falhou: missao 2")
		return false
	pedir()
	_inj({"k": "aceitar", "de": "Fulano"})
	player.dead = true
	enviados.clear()
	_vigiar(0.1)
	player.dead = false
	if aberta or convite_para != "" or not _tem_k("cancelar"):
		print("TROCA passo falhou: morte")
		return false
	return true
