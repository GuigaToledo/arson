extends Node
## Troca entre dois jogadores perto (cerca de 3 tiles).
## O convite expira em 20 s. Cada um oferece itens soltos, pilhas de saque e ouro.
## "Pronto" trava a oferta; qualquer mudança sobe a revisão e desmarca os dois.
## Confirmação antiga (revisão diferente) é ignorada.
## Quem convidou coordena: com os dois confirmados na mesma revisão, manda "fechar".
## Cada lado só valida. Se couber, responde "selo". Aí o coordenador manda "aplicar"
## e os dois mudam a bolsa de uma vez. Se a validação falhar, ninguém perde nada.
## Saque recebido entra direto em player.loot (não conta missão de coleta).

const ALCANCE := 3.0
const ESPERA := 20.0
const OURO_MAX := 100000000
const QTD_MAX := 100000

static var inst = null

var player: Player
var botao: Control
var parceiro := ""
var nome_parceiro := ""
var eu_convidei := false
var aberta := false
var minha_rev := 1
var deles_rev := 0
var minha := {"itens": [], "saque": {}, "ouro": 0}
var deles := {"itens": [], "saque": {}, "ouro": 0}
var eu_pronto := false
var ele_pronto := false
var eu_confirmei := false
var ele_confirmou := false
var fase := ""
var fase_t := 0.0
var convite_de := ""
var convite_nome := ""
var convite_para := ""
var convite_t := 0.0
var texto_pedido := ""
var concluiu := false
var salvou := 0
var _saindo := false
var _sync_t := 2.0
var _papel := ""
var _gravar := false
var enviados: Array = []
var _pode_desfazer := false
var _des_bag: Array = []
var _des_loot: Dictionary = {}
var _des_ouro := 0
var _des_uid := ""
var _des_ms := 0
var _camada: CanvasLayer
var _col: VBoxContainer
var _pedido: CanvasLayer
var _falso: RemotePlayer


func _enter_tree() -> void:
	inst = self


func _exit_tree() -> void:
	if inst == self:
		inst = null
	NpcDialog.talking = false


func _process(delta: float) -> void:
	_vigiar(delta)
	_atualizar_botao()


static func testar() -> void:
	if inst:
		inst._rodar_teste()
	else:
		print("TROCA FALHOU")


static func testar_dupla(papel: String) -> void:
	if inst:
		inst._rodar_dupla(papel)


# ------------------------------------------------------------ presença
func mais_perto() -> RemotePlayer:
	if player == null or player.dead or player.caido_t > 0.0:
		return null
	var melhor: RemotePlayer = null
	var dmin := ALCANCE + 0.01
	for n in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(n):
			continue
		var rp := n as RemotePlayer
		if rp == null or rp.uid == "":
			continue
		if not _vivo(rp):
			continue
		var d: float = Rules.gdist(player.global_position, rp.global_position)
		if d <= ALCANCE and d < dmin:
			dmin = d
			melhor = rp
	return melhor


func _vivo(rp: RemotePlayer) -> bool:
	return not rp.dead and int(rp.caido) <= 0 and player != null and not player.dead and player.caido_t <= 0.0


func _remoto(uid: String) -> RemotePlayer:
	if uid == "":
		return null
	for n in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(n) and str(n.uid) == uid:
			return n as RemotePlayer
	return null


func _perto(rp: RemotePlayer) -> bool:
	if rp == null or not is_instance_valid(rp) or not _vivo(rp):
		return false
	var d: float = Rules.gdist(player.global_position, rp.global_position)
	return d <= ALCANCE


func _atualizar_botao() -> void:
	if botao == null:
		return
	var mostrar := not aberta and convite_para == "" and convite_de == "" and mais_perto() != null
	if botao.visible != mostrar:
		botao.visible = mostrar
		botao.queue_redraw()


func _vigiar(delta: float) -> void:
	if player == null:
		return
	if aberta:
		var rp := _remoto(parceiro)
		if rp == null:
			_cancelar("saiu", true)
			return
		if not _perto(rp):
			_cancelar("longe", true)
			return
		if fase == "selo":
			fase_t -= delta
			if fase_t <= 0.0:
				_cancelar("tempo", true)
			return
		_sync_t -= delta
		if fase == "" and _sync_t <= 0.0:
			_sync_t = 2.0
			_enviar_oferta()
		return
	if convite_de != "":
		convite_t -= delta
		var quem := _remoto(convite_de)
		if quem == null or not _perto(quem) or convite_t <= 0.0:
			_recusar(convite_t <= 0.0)
		return
	if convite_para != "":
		convite_t -= delta
		var alvo := _remoto(convite_para)
		var expirou := convite_t <= 0.0 and alvo != null and _perto(alvo)
		if alvo == null or not _perto(alvo) or convite_t <= 0.0:
			var uid := convite_para
			convite_para = ""
			convite_t = 0.0
			_enviar_para(uid, {"k": "cancelar"})
			_msg("O convite de troca expirou." if expirou else "A troca foi cancelada.")
			_atualizar_botao()


func pedir() -> void:
	if player == null or aberta or convite_para != "" or convite_de != "":
		return
	var rp := mais_perto()
	if rp == null:
		return
	convite_para = rp.uid
	nome_parceiro = _nome_de(rp.display_name)
	convite_t = ESPERA
	_sync_t = 2.0
	_enviar_para(rp.uid, {"k": "convite", "de": _nome_de(player.display_name)})
	_msg("Convite enviado a %s" % nome_parceiro)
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


func _recusar(expirou: bool) -> void:
	var uid := convite_de
	convite_de = ""
	convite_t = 0.0
	texto_pedido = ""
	_sumir_pedido()
	NpcDialog.talking = false
	if uid != "":
		_enviar_para(uid, {"k": "recusar"})
	if expirou:
		_msg("O convite de troca expirou.")
	_atualizar_botao()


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


func _iniciar_fechar() -> void:
	if not aberta or not eu_convidei or fase != "" or not eu_confirmei or not ele_confirmou:
		return
	var sim := _simular()
	if sim.has("erro"):
		_cancelar(str(sim["erro"]), true)
		return
	fase = "selo"
	fase_t = ESPERA
	_enviar_para(parceiro, _pacote("fechar"))
	_render()


func _cancelar(motivo: String, avisar: bool) -> void:
	if _saindo:
		return
	_saindo = true
	var uid := parceiro
	_fechar_sessao()
	if avisar and uid != "":
		_enviar_para(uid, {"k": "cancelar"})
	_msg(_texto_cancel(motivo))
	_saindo = false


func _texto_cancel(motivo: String) -> String:
	if motivo == "bolsa":
		return "A bolsa não comporta a troca. Nada foi alterado."
	if motivo == "longe":
		return "Vocês se afastaram. A troca foi cancelada."
	if motivo == "saiu":
		return "O outro jogador saiu. A troca foi cancelada."
	if motivo == "tempo":
		return "A troca demorou demais e foi cancelada."
	return "A troca foi cancelada."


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


func _fechar_sessao() -> void:
	aberta = false
	fase = ""
	parceiro = ""
	eu_convidei = false
	eu_pronto = false
	ele_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	_sumir_janela()
	_sumir_pedido()
	NpcDialog.talking = false
	_atualizar_botao()


func _sucesso_ui() -> void:
	_saindo = true
	_fechar_sessao()
	_msg("Troca concluída.")
	_saindo = false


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


func marcar_pronto() -> void:
	if not aberta or fase != "" or eu_pronto or deles_rev <= 0:
		return
	eu_pronto = true
	_enviar_oferta()
	_render()


func desmarcar() -> void:
	if not aberta or fase != "" or not eu_pronto:
		return
	eu_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	_enviar_oferta()
	_render()


func confirmar() -> void:
	if not aberta or fase != "" or not eu_pronto or not ele_pronto or eu_confirmei:
		return
	eu_confirmei = true
	_enviar_para(parceiro, {"k": "confirmar", "rev": minha_rev, "vrev": deles_rev})
	if ele_confirmou and eu_convidei:
		_iniciar_fechar()
	else:
		_render()


func _pode_editar() -> bool:
	return aberta and fase == "" and not eu_pronto


func _mudar() -> void:
	if not aberta or fase != "":
		return
	minha_rev += 1
	eu_pronto = false
	ele_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	_enviar_oferta()
	_render()


func _vestido(id: String) -> bool:
	if player == null or player.equipment == null:
		return false
	for v in player.equipment.to_ids().values():
		if str(v) == id:
			return true
	return false


func _na_bolsa(bag: Array, id: String) -> bool:
	return _indice(bag, id) >= 0


func _indice(bag: Array, id: String) -> int:
	for i in bag.size():
		var s: String = str(bag[i])
		if s == id:
			return i
	return -1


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


func _simular() -> Dictionary:
	var bag: Array = []
	for id in player.bag:
		bag.append(str(id))
	var loot: Dictionary = {}
	for k in player.loot:
		loot[str(k)] = int(player.loot[k])
	var gold: int = player.gold
	for id in minha["itens"]:
		var s: String = str(id)
		if _vestido(s):
			return {"erro": "bolsa"}
		var at := _indice(bag, s)
		if at < 0:
			return {"erro": "bolsa"}
		bag.remove_at(at)
	var saque: Dictionary = minha["saque"]
	for k in saque:
		var kk: String = str(k)
		var q: int = int(saque[k])
		if q < 0:
			return {"erro": "bolsa"}
		var tem: int = int(loot.get(kk, 0))
		if tem < q:
			return {"erro": "bolsa"}
		if tem == q:
			loot.erase(kk)
		else:
			loot[kk] = tem - q
	var dar_ouro: int = int(minha["ouro"])
	var rec_ouro: int = int(deles["ouro"])
	if dar_ouro < 0 or rec_ouro < 0 or gold < dar_ouro:
		return {"erro": "bolsa"}
	for id2 in deles["itens"]:
		var s2: String = str(id2)
		if ItemDB.get_item(s2) == null:
			return {"erro": "bolsa"}
		if _indice(bag, s2) >= 0:
			return {"erro": "bolsa"}
		bag.append(s2)
	var saque2: Dictionary = deles["saque"]
	for k2 in saque2:
		var idl: String = str(k2)
		var q2: int = int(saque2[k2])
		if q2 < 0 or not Loot.DATA.has(idl):
			return {"erro": "bolsa"}
		loot[idl] = int(loot.get(idl, 0)) + q2
	gold = gold - dar_ouro + rec_ouro
	if gold < 0 or _espaco(bag, loot) > Loot.SLOTS:
		return {"erro": "bolsa"}
	return {"bag": bag, "loot": loot, "gold": gold}


func _espaco(bag: Array, loot: Dictionary) -> int:
	var n := 0
	for id in bag:
		if not _vestido(str(id)):
			n += 1
	n += (1 if player.hp_pot > 0 else 0) + (1 if player.mp_pot > 0 else 0)
	for k in loot:
		var q: int = int(loot[k])
		if q > 0:
			n += int(ceil(float(q) / float(Loot.STACK)))
	return n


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
	player.save()
	return true


func _oferta_igual(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("ouro", 0)) != int(b.get("ouro", 0)):
		return false
	if not _lista_igual(a.get("itens", []), b.get("itens", [])):
		return false
	return _saque_igual(a.get("saque", {}), b.get("saque", {}))


func _pacote(k: String) -> Dictionary:
	return {
		"k": k,
		"rev": minha_rev,
		"vrev": deles_rev,
		"itens": _dup_lista(minha["itens"]),
		"saque": _dup_saque(minha["saque"]),
		"ouro": int(minha["ouro"]),
		"itens2": _dup_lista(deles["itens"]),
		"saque2": _dup_saque(deles["saque"]),
		"ouro2": int(deles["ouro"]),
	}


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


func _dup_lista(src) -> Array:
	var out: Array = []
	if src is Array:
		for id in src:
			out.append(str(id))
	return out


func _dup_saque(src) -> Dictionary:
	var out: Dictionary = {}
	if src is Dictionary:
		for k in src:
			out[str(k)] = int(src[k])
	return out


func _enviar_oferta() -> void:
	if parceiro == "":
		return
	_enviar_para(parceiro, {
		"k": "oferta",
		"rev": minha_rev,
		"itens": _dup_lista(minha["itens"]),
		"saque": _dup_saque(minha["saque"]),
		"ouro": int(minha["ouro"]),
		"pronto": eu_pronto,
	})


func _enviar_para(uid: String, e: Dictionary) -> void:
	if uid == "":
		return
	e["t"] = "troca"
	e["to"] = uid
	if NetSync.inst:
		NetSync.inst.send(e)
	if _gravar:
		enviados.append(e.duplicate(true))


func _num(v) -> int:
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	return -999999


func _nome_de(s: String) -> String:
	var n := s.strip_edges().substr(0, 16)
	return n if n != "" else "Alguém"


func _msg(t: String) -> void:
	if player and t != "":
		CombatText.add(player.global_position + Vector2(0, -120), t, Color(1, 0.86, 0.5))


func _tem_k(k: String) -> bool:
	for e in enviados:
		if str(e.get("k", "")) == k:
			return true
	return false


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


func _sumir_pedido() -> void:
	if _pedido:
		_pedido.queue_free()
		_pedido = null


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


func _sumir_janela() -> void:
	if _camada:
		_camada.queue_free()
		_camada = null
		_col = null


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


func _listar_minha() -> void:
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


# ------------------------------------------------------------ testes (--teste-troca)
func _rodar_teste() -> void:
	_gravar = true
	player.spells_migrated = false
	var bak := "user://troca_teste_bak.cfg"
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(bak)
	DirAccess.copy_absolute(Chars.path(), bak)
	_falso = RemotePlayer.new()
	_falso.uid = "falso"
	_falso.display_name = "Fulano"
	_falso.position = player.position
	player.get_parent().add_child(_falso)
	_falso.global_position = player.global_position
	var ok := _testes()
	_gravar = false
	_papel = ""
	if is_instance_valid(_falso):
		_falso.queue_free()
		_falso = null
	_saindo = true
	convite_de = ""
	convite_para = ""
	_fechar_sessao()
	_saindo = false
	NpcDialog.talking = false
	player.spells_migrated = false
	player._save_t = 100000.0
	if FileAccess.file_exists(bak):
		DirAccess.remove_absolute(Chars.path())
		DirAccess.copy_absolute(bak, Chars.path())
		DirAccess.remove_absolute(bak)
	print("TROCA OK" if ok else "TROCA FALHOU")
	get_tree().quit()


func _testes() -> bool:
	_atualizar_botao()
	if botao == null or not botao.visible:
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
	player.bag = player.START_BAG.duplicate()
	player.gold = 500
	player.loot = {"osso": 5, "gosma_verde": 3}
	player.task = {"kind": "coletar", "type": "rato", "item": "gosma_verde", "need": 10, "count": 1, "xp": 1, "ouro": 1, "titulo": "t"}
	var solto := _solto()
	var vestido := _vestido_um()
	if solto == "" or vestido == "":
		print("TROCA passo falhou: itens iniciais")
		return false
	var receber := "turbante_mistico"
	if player.bag.has(receber) or receber == solto:
		receber = "amuleto_mana"
	var unico := "varinha_aprendiz#1.2.3"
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
	# bolsa cheia: coordenador recusa e não tira nada
	player.loot = {"osso": 10000, "gosma_verde": 3}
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


func _rodar_dupla(papel: String) -> void:
	_papel = papel
	player.gold = 200
	player.spells_migrated = false
	var ok := false
	for _i in 70:
		await get_tree().create_timer(0.5).timeout
		if papel == "a":
			_passo_dupla(30, 20)
		else:
			_passo_dupla(20, 30)
		if concluiu:
			ok = true
			break
	await get_tree().create_timer(2.0).timeout
	var esperado := 190 if papel == "a" else 210
	ok = ok and player.gold == esperado
	print("TROCA dupla ", papel, " ouro=", player.gold, " concluida=", concluiu, " fase=", fase, " aberta=", aberta)
	print("TROCA OK" if ok else "TROCA FALHOU")
	get_tree().quit()


func _passo_dupla(meu: int, dele: int) -> void:
	if not aberta and convite_para == "" and convite_de == "":
		if _papel == "a" and mais_perto() != null:
			pedir()
		return
	if not aberta or fase != "":
		return
	if not eu_pronto:
		if int(minha["ouro"]) != meu:
			oferecer_ouro(meu)
		elif deles_rev > 0 and int(deles["ouro"]) == dele:
			marcar_pronto()
	elif ele_pronto and not eu_confirmei:
		confirmar()
