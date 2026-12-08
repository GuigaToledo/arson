## Parte 1 de 4 de trade_panel.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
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
## O botão "Trocar" só aparece no celular; no navegador e no computador a troca é pela tecla G.
var botao_na_tela := true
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


func _vivo(rp: RemotePlayer) -> bool:
	return not rp.dead and int(rp.caido) <= 0 and player != null and not player.dead and player.caido_t <= 0.0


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


func _atualizar_botao() -> void:
	if botao == null:
		return
	var mostrar := botao_na_tela and not aberta and convite_para == "" and convite_de == "" and mais_perto() != null
	if botao.visible != mostrar:
		botao.visible = mostrar
		botao.queue_redraw()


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


func _enviar_para(uid: String, e: Dictionary) -> void:
	if uid == "":
		return
	e["t"] = "troca"
	e["to"] = uid
	if NetSync.inst:
		NetSync.inst.send(e)
	if _gravar:
		enviados.append(e.duplicate(true))


func _msg(t: String) -> void:
	if player and t != "":
		CombatText.add(player.global_position + Vector2(0, -120), t, Color(1, 0.86, 0.5))


func _sumir_pedido() -> void:
	if _pedido:
		_pedido.queue_free()
		_pedido = null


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


func _sumir_janela() -> void:
	if _camada:
		_camada.queue_free()
		_camada = null
		_col = null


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


func _nome_de(s: String) -> String:
	var n := s.strip_edges().substr(0, 16)
	return n if n != "" else "Alguém"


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


func marcar_pronto() -> void:
	if not aberta or fase != "" or eu_pronto or deles_rev <= 0:
		return
	eu_pronto = true
	_enviar_oferta()
	call("_render")


func desmarcar() -> void:
	if not aberta or fase != "" or not eu_pronto:
		return
	eu_pronto = false
	eu_confirmei = false
	ele_confirmou = false
	_enviar_oferta()
	call("_render")


func _vestido(id: String) -> bool:
	if player == null or player.equipment == null:
		return false
	for v in player.equipment.to_ids().values():
		if str(v) == id:
			return true
	return false


func _indice(bag: Array, id: String) -> int:
	for i in bag.size():
		var s: String = str(bag[i])
		if s == id:
			return i
	return -1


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
	# quem já está acima do limite pode trocar, desde que não ocupe ainda mais
	if gold < 0 or player.usados_de(bag, loot) > maxi(player.espacos(), player.usados()):
		return {"erro": "bolsa"}
	return {"bag": bag, "loot": loot, "gold": gold}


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
	call("_render")


func confirmar() -> void:
	if not aberta or fase != "" or not eu_pronto or not ele_pronto or eu_confirmei:
		return
	eu_confirmei = true
	_enviar_para(parceiro, {"k": "confirmar", "rev": minha_rev, "vrev": deles_rev})
	if ele_confirmou and eu_convidei:
		_iniciar_fechar()
	else:
		call("_render")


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
	call("_render")


func _na_bolsa(bag: Array, id: String) -> bool:
	return _indice(bag, id) >= 0
