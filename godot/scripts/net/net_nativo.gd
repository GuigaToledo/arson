## Parte 2 de 2 de net_nativo.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/net/net_nativo_p1.gd"


func _on_server(m) -> void:
	if not m is Dictionary:
		return
	var tipo := str(m.get("type", ""))
	match tipo:
		"OPEN":
			_ws_open = true
			if _my_id == _host_id():
				# servidor só reabrindo a porta de entrada: quem já joga continua
				if not (servidor and _is_host and _ready):
					_players = {}
				_is_host = true
				_ready = true
				oficial = false
				_falhas = 0
				_diag("Online — mundo reserva, você hospeda." if _reserva else "Online — você está hospedando o mundo.")
			else:
				_ws_open = true
				_connect_to_host()
		"ID-TAKEN":
			_ws_open = true
			var pt = m.get("payload")
			oficial = pt is Dictionary and bool(pt.get("oficial", false))
			if servidor:      # o servidor nunca entra como convidado: espera o lugar dele
				_retry("O lugar do servidor está ocupado.", 5.0)
			else:
				_join()  # alguém já hospeda: entro no mundo dele
		"BANNED":
			_barrar("ban", str(m.get("payload", {}).get("motivo", "")) if m.get("payload") is Dictionary else "", 60.0)
		"ERROR", "INVALID-KEY":
			_retry("Falha no servidor de salas.")
		"EXPIRE":
			# mensagem para alguém que não está mais lá (com o servidor oficial, quem já está jogando não depende mais da sala)
			if not _is_host and not (oficial and _ready):
				if oficial:
					_retry("O servidor está reiniciando.", 4.0, false)
				else:
					_retry("O anfitrião saiu; assumindo o mundo…", 1.2)
		"LEAVE":
			var src := str(m.get("src", ""))
			for cid in _conns.keys():
				# no servidor, quem perdeu só a ligação com a sala continua jogando
				if str(_conns[cid].peer) == src and not (servidor and _conns[cid].open and Time.get_ticks_msec() - int(_conns[cid].get("rx", 0)) < 3000):
					_drop(cid)
			if not _is_host and src == _host_id() and not (oficial and _ready):
				_retry("O anfitrião saiu.", 1.2)
		"OFFER":
			_on_offer(str(m.get("src", "")), m.get("payload", {}), m.de if m.get("de") is Dictionary else {})
		"ANSWER":
			if not m.get("payload") is Dictionary or not m.payload.get("sdp") is Dictionary:
				return
			var p: Dictionary = m.payload
			var cid := str(p.get("connectionId", ""))
			if _conns.has(cid) and str(_conns[cid].peer) == str(m.get("src", "")):
				var sdp: Dictionary = p.sdp
				var pc_r: WebRTCPeerConnection = _conns[cid].pc
				var er: int = pc_r.set_remote_description("answer", str(sdp.get("sdp", "")))
				_diag("Entrando… resposta do anfitrião (erro %d)" % er)
		"CANDIDATE":
			if not m.get("payload") is Dictionary or not m.payload.get("candidate") is Dictionary:
				return
			var p2: Dictionary = m.payload
			var cid2 := str(p2.get("connectionId", ""))
			if _conns.has(cid2) and str(_conns[cid2].peer) == str(m.get("src", "")) and int(_conns[cid2].get("cand", 0)) < 60:
				_conns[cid2]["cand"] = int(_conns[cid2].get("cand", 0)) + 1
				var c: Dictionary = p2.candidate
				var meio := str(c.get("sdpMid", "0"))
				if meio == "" or meio == "<null>":
					meio = "0"
				var linha := str(c.get("candidate", ""))
				var er_ice: int = _conns[cid2].pc.add_ice_candidate(meio, int(c.get("sdpMLineIndex", 0)), linha)
				if er_ice != OK:
					_log("%s candidato remoto recusado (erro %d) %s" % [cid2, er_ice, linha.substr(0, 80)])


# ------------------------------------------------------------ WebRTC
## Texto curto da etapa, o que a tela do celular mostra (o print antigo não aparecia lá).
func _fase_txt() -> String:
	if _host_conn == "" or not _conns.has(_host_conn):
		var nome := "sem sala"
		if _ws:
			var wst: int = _ws.get_ready_state()
			var nomes := PackedStringArray(["ligando na sala", "sala aberta", "fechando a sala", "sala fechada"])
			if wst >= 0 and wst < nomes.size():
				nome = nomes[wst]
		return "Entrando… " + nome
	var c: Dictionary = _conns[_host_conn]
	var pc: WebRTCPeerConnection = c.pc
	var st: int = pc.get_connection_state()
	var gs: int = pc.get_gathering_state()
	var est := PackedStringArray(["novo", "conectando", "conectado", "caiu", "falhou", "fechado"])
	var gel := PackedStringArray(["gelo novo", "gelo coletando", "gelo pronto"])
	var sn := est[st] if st >= 0 and st < est.size() else str(st)
	var gn := gel[gs] if gs >= 0 and gs < gel.size() else str(gs)
	return "Entrando… %s, %s, cand %d (host %d, pública %d)" % [sn, gn, int(c.get("nc", 0)), int(c.get("nh", 0)), int(c.get("ns", 0))]


## estado: 0 novo, 1 conectando, 2 conectado, 3 caiu, 4 falhou, 5 fechado.
func _falha_rota(st: int, c: Dictionary) -> String:
	var nh := int(c.get("nh", 0))
	var ns := int(c.get("ns", 0))
	if nh == 0 and ns == 0:
		return "Sem candidatos de rede (estado %d)." % st
	return "Rota não abriu (estado %d, host %d, pública %d)." % [st, nh, ns]


func _on_data(cid: String, d: Dictionary) -> void:
	if _is_host:
		_do_convidado(cid, d)
	else:
		_do_anfitriao(d)


## Anfitrião: mensagem de um jogador. Nada é aceito como veio (net_guarda.gd).
func _do_convidado(cid: String, d: Dictionary) -> void:
	var c: Dictionary = _conns[cid]
	var g = c.guarda
	c["rx"] = Time.get_ticks_msec()
	if c.has("saindo"):
		return
	match Guarda.codigo(d.get("t", ""), 8):
		"oi":
			c["v"] = Guarda.texto(d.get("v", ""), 40)
			if str(c.de.get("fora", "")) != "":
				expulsar(cid, str(c.de.fora), "ban")
				return
			_send_conn(cid, {"t": "oi", "v": minha_versao, "m": meu_mapa, "p": PROTOCOLO, "of": 1 if servidor else 0})
			# versão diferente só atrapalha se o mapa (os monstros têm número) ou as mensagens mudaram
			var outra: bool = str(c.v) != minha_versao and Guarda.codigo(d.get("m", ""), 40) != meu_mapa
			if servidor and (outra or int(Guarda.num(d.get("p"))) != PROTOCOLO):
				expulsar(cid, "O jogo foi atualizado. Ele vai baixar a versão nova e abrir de novo sozinho.", "versao")
		"st":
			if d.get("s") is Dictionary and _uid_certo(cid, c, d.get("uid", "")):
				var s = _clean(d.s)
				if s == null:
					g.infracao("estado inválido")
					return
				s["n"] = _nome_unico(c, str(s.n))
				if str(c.get("papel", "")) != "":
					s["gm"] = 1
				s["seen"] = Time.get_ticks_msec()
				_players[c.uid] = s
				_repassar(c.uid, s, cid)
		"say":
			if c.uid == "":
				return
			if not g.pode_falar():
				g.infracao("falando demais", 0.5)
			elif not calado.is_valid() or not bool(calado.call(c.uid)):
				_relay_say(c.uid, str(d.get("text", "")))
		"ev":
			_guardar_evento(c, d.get("e"))
		"evs":
			if d.get("l") is Array:
				for e in (d.l as Array).slice(0, 80):
					_guardar_evento(c, e)
		"al":
			if c.uid != "" and c.has("g"):
				var l: Dictionary = Aliados.limpar(d, c.g)
				_juntar_aliados(c.uid, l)
				var vai := l.duplicate()
				vai["u"] = c.uid
				espalhar(vai, c.g, c.uid)
		"ping":
			_send_conn(cid, {"t": "pong", "a": Guarda.num(d.get("a"))})


const Aliados := preload("res://scripts/net/aliados_rede.gd")
## O servidor dedicado diz quem está silenciado no chat.
var calado := Callable()


func _guardar_evento(c: Dictionary, bruto) -> void:
	if c.uid == "" or _inbox.size() >= 3000:
		return
	var e: Dictionary = Guarda.evento(bruto)
	if e.is_empty():
		c.guarda.infracao("evento inválido")
		return
	_inbox.append({"from": c.uid, "e": e})


## As fichas (quem é cada invocação) vêm só de vez em quando: a mensagem seguinte não pode apagá-las.
func _juntar_aliados(u: String, l: Dictionary) -> void:
	var antes: Dictionary = _aliados_in.get(u, {})
	if antes.has("f") and not l.has("f"):
		l["f"] = antes.f
	_aliados_in[u] = l


## A identificação é da ligação: vale a primeira, ninguém troca nem usa a de outro jogador.
func _uid_certo(cid: String, c: Dictionary, bruto) -> bool:
	var u := Guarda.codigo(bruto, 16)
	if c.uid != "":
		if u == c.uid:
			return true
		c.guarda.infracao("trocou de identificação", 20.0)
		return false
	if u.length() < 6 or u == uid:
		c.guarda.infracao("identificação inválida", 10.0)
		return false
	var outra := _de_quem(u)
	if outra != "":
		# o mesmo jogador voltando depois de uma queda: a ligação velha sai
		var o: Dictionary = _conns[outra]
		var mesma: bool = str(c.de.get("inst", "")) != "" and str(c.de.inst) == str(o.get("de", {}).get("inst", ""))
		if not mesma and Time.get_ticks_msec() - int(o.get("rx", 0)) < 3000:
			c.guarda.infracao("identificação de outro jogador", 20.0)
			return false
		_drop(outra)
	c.uid = u
	c["desde"] = Time.get_ticks_msec()
	return true


## Dois jogadores com o mesmo nome: o segundo ganha um número (ninguém se passa por outro).
func _nome_unico(c: Dictionary, quer: String) -> String:
	if str(c.get("quer", "")) == quer:
		return str(c.nome)
	var usados := {}
	for o in _conns.values():
		if o != c and str(o.get("nome", "")) != "":
			usados[str(o.nome).to_lower()] = true
	var n := quer
	var i := 2
	while usados.has(n.to_lower()):
		n = "%s %d" % [quer.substr(0, 13), i]
		i += 1
	c["quer"] = quer
	c["nome"] = n
	return n


## Convidado: mensagem de quem hospeda.
func _do_anfitriao(d: Dictionary) -> void:
	_last_rx = Time.get_ticks_msec()
	match str(d.get("t", "")):
		"w":
			if d.get("p") is Dictionary:
				var novos := {}
				for k in (d.p as Dictionary):
					if novos.size() >= 64:
						break
					var s0 = _estado_de_outro(d.p[k])
					if s0 != null:
						novos[Guarda.codigo(str(k), 16)] = s0
				_players = novos
			if d.get("m") is Array:
				if _world_in is Array:
					_world_in.append_array(d.m)      # dois envios no mesmo quadro: nenhum se perde
				else:
					_world_in = d.m
		"p1":
			if str(d.get("u", "")) != uid:
				var s1 = _estado_de_outro(d.get("s"))
				if s1 != null:
					_players[Guarda.codigo(str(d.get("u", "")), 16)] = s1
		"q":
			var l = d.get("l")
			var quem := Guarda.codigo(l[0], 16) if l is Array and l.size() >= 10 else ""
			if quem != "" and quem != uid and _players.has(quem):
				var s2: Dictionary = (_players[quem] as Dictionary).duplicate()
				s2.x = Guarda.num(l[1], -LIMITE_POS, LIMITE_POS)
				s2.y = Guarda.num(l[2], -LIMITE_POS, LIMITE_POS)
				s2.vx = Guarda.num(l[3], -600, 600)
				s2.vy = Guarda.num(l[4], -600, 600)
				s2.f = Guarda.codigo(l[5], 2)
				s2.a = Guarda.codigo(l[6], 12)
				s2.hp = int(Guarda.num(l[7], 0, 100, 100))
				s2.mp = int(Guarda.num(l[8], 0, 100, 100))
				s2.shf = Guarda.num(l[9], 0, 1)
				_players[quem] = s2
		"j":
			if d.get("l") is Array:
				for x in d.l:
					if x is Dictionary and str(x.get("t", "")) != "j":
						_do_anfitriao(x)
		"al":
			var u := Guarda.codigo(d.get("u", ""), 16)
			if u != "" and u != uid:
				_juntar_aliados(u, Aliados.limpar(d, Vector2.INF))
		"say":
			_push_chat(str(d.get("n", "?")), str(d.get("text", "")), str(d.get("k", "")) if confiavel() else "")
		"ev2":
			if d.get("e") is Dictionary and _events.size() < 600:
				_events.append(d.e)
		"oi":
			dono_do_mundo = {"v": Guarda.texto(d.get("v", ""), 40), "m": Guarda.codigo(d.get("m", ""), 40), "of": int(Guarda.num(d.get("of")))}
		"pong":
			ping = maxi(0, Time.get_ticks_msec() - int(Guarda.num(d.get("a"))))
		"fora":
			var tipo := Guarda.codigo(d.get("k", ""), 12)
			_barrar(tipo, Guarda.texto(d.get("m", ""), 200), {"reinicio": 12.0, "versao": 45.0, "cheio": 20.0}.get(tipo, 125.0))
		"srv":
			_passagem_ate = Time.get_ticks_msec() + 8000


func _estado_de_outro(bruto):
	var s = _clean(bruto)
	if s != null and confiavel() and bruto.get("gm"):
		s["gm"] = 1
	return s


## Posso acreditar em ordens de administração vindas de quem hospeda? Só do servidor oficial (ou numa sala de testes).
func confiavel() -> bool:
	return oficial or sala != ""


signal fui_barrado(tipo: String, motivo: String, segundos: float)


## Saí por ordem de quem hospeda: espera antes de tentar de novo.
func _barrar(tipo: String, motivo: String, segundos: float) -> void:
	if sonda:
		_running = false
		sumiu.emit(false)
		return
	_kill()
	barrado = tipo
	_diag(motivo if motivo != "" else "Você saiu do servidor.")
	_retry_t = segundos
	fui_barrado.emit(tipo, motivo, segundos)


var _json := JSON.new()


func _ler(raw: PackedByteArray):
	return _json.data if _json.parse(raw.get_string_from_utf8()) == OK else null


func _poll_conn(cid: String) -> void:
	var c: Dictionary = _conns[cid]
	var pc: WebRTCPeerConnection = c.pc
	pc.poll()
	var ch: WebRTCDataChannel = c.ch
	var st: int = pc.get_connection_state()
	if int(c.get("st", -1)) != st:
		c["st"] = st
		var gs: int = pc.get_gathering_state()
		_log("%s estado %d gelo %d" % [cid, st, gs])
		if cid == _host_conn and not _is_host:
			_diag(_fase_txt())
	if st == WebRTCPeerConnection.STATE_FAILED or st == WebRTCPeerConnection.STATE_CLOSED:
		var porque := _falha_rota(st, c)
		_drop(cid)
		if cid == _host_conn:
			_retry(porque, 1.2)
		return
	if ch == null:
		if Time.get_ticks_msec() - int(c.t0) > 15000:
			var porque2 := _falha_rota(st, c)
			_drop(cid)
			if cid == _host_conn:
				_retry(porque2)
		return
	if not c.open:
		if ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			c.open = true
			c["aberta"] = Time.get_ticks_msec()
			if cid == _host_conn:
				_last_rx = Time.get_ticks_msec()
				if sonda:
					_running = false
					achou.emit()
					return
				_ready = true
				barrado = ""
				dono_do_mundo = {}
				ping = -1
				_diag("Online — servidor do Arson." if oficial else "Online — conectado ao mundo.")
				_send_conn(cid, {"t": "oi", "v": minha_versao, "m": meu_mapa, "p": PROTOCOLO})
		elif Time.get_ticks_msec() - int(c.t0) > 15000:
			var porque3 := _falha_rota(st, c)
			_drop(cid)
			if cid == _host_conn:
				_retry(porque3)
			return
	var t0 := Prof.t()
	var lidas := 0
	while ch.get_available_packet_count() > 0 and lidas < 400:
		lidas += 1
		var raw := ch.get_packet()
		_bytes_rec += raw.size()
		if _is_host and not c.guarda.passa(raw.size()):
			if c.guarda.derrubar():
				break
			continue
		var d = _ler(raw)
		if d is Dictionary:
			_on_data(cid, d)
			if not _conns.has(cid):
				return
		elif _is_host:
			c.guarda.infracao("mensagem ilegível", 2.0)
	Prof.add("rede_recebe", t0)
	if _is_host and not c.has("saindo"):
		if c.guarda.derrubar():
			barradas += 1
			_log("ligação derrubada (%s): %s" % [c.uid, c.guarda.motivo])
			if ao_derrubar.is_valid():
				ao_derrubar.call(c)
			expulsar(cid, "Ligação encerrada pela proteção do servidor.")
		elif servidor and not c.has("v") and Time.get_ticks_msec() - int(c.aberta) > 8000:
			# jogo antigo, que não se apresenta: avisa pelo chat, que ele entende
			_send_conn(cid, {"t": "say", "n": "Servidor", "text": "Esta versão do jogo é antiga. Feche e abra o Arson para atualizar."})
			expulsar(cid, "Feche e abra o jogo para atualizar.", "versao")


## Quantas ligações a proteção derrubou, e quem quer saber disso (servidor dedicado).
var barradas := 0
var ao_derrubar := Callable()
var _resumo := 0.0


func _host_tick() -> void:
	var agora := Time.get_ticks_msec()
	for k in _players.keys():
		if k != uid and agora - int(_players[k].get("seen", 0)) > 6000:
			_players.erase(k)
	if _me != null:
		var eu: Dictionary = (_me as Dictionary).duplicate()
		eu["seen"] = agora
		_players[uid] = eu
	# a lista de todos vai uma vez por segundo; de quem está perto, cada passo já foi repassado na hora
	_resumo -= 0.1
	if _resumo <= 0.0:
		_resumo = 1.0
		var todos := "{\"t\":\"w\",\"p\":" + JSON.stringify(_players) + "}"
		for cid in _conns:
			var c: Dictionary = _conns[cid]
			if c.uid != "" and c.open:
				_send_txt(cid, todos)


func _process(delta: float) -> void:
	_passo(delta)
	if not _fila.is_empty():
		_despachar()


func _passo(delta: float) -> void:
	if not _running:
		return
	if _retry_t >= 0.0:
		_retry_t -= delta
		if _retry_t < 0.0:
			_try_host()
		return
	if _reserva and _ready and not sonda and _sonda == null:
		_sonda_t -= delta
		if _sonda_t <= 0.0:
			_sonda_t = SONDA_CADA
			_sondar()
	if _ws:
		_ws.poll()
		# lê tudo o que chegou, mesmo se o servidor já fechou (ID-TAKEN chega e ele fecha em seguida)
		var ws0 := _ws
		while ws0 == _ws and ws0.get_available_packet_count() > 0:
			_on_server(JSON.parse_string(ws0.get_packet().get_string_from_utf8()))
		if _ws == null or _ws != ws0:
			return
		var st := _ws.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			_hb -= delta
			if _hb <= 0.0:
				_hb = 20.0 if servidor or (oficial and _ready) else 5.0
				_ws_send({"type": "HEARTBEAT"})
		elif st == WebSocketPeer.STATE_CLOSED:
			# tentando ser o anfitrião e o servidor recusou antes de abrir: o ID já tem dono (ID-TAKEN)
			if not _ws_open and _my_id == _host_id():
				var codigo := _ws.get_close_code()
				if codigo == 4003:                 # bloqueado (o motivo quem mostra é player_identity.gd)
					_barrar("ban", "", 60.0)
				elif not servidor:
					oficial = codigo == 4011        # o recado que diz isso pode se perder quando a ligação fecha junto
					_join()
				elif _is_host:
					_reabrir_porta(delta)
				else:
					_retry("O servidor de salas não me aceitou.", 5.0)
				return
			if servidor and _is_host:
				# o servidor de salas caiu ou reiniciou: quem já está jogando continua; só a porta de entrada é reaberta
				_reabrir_porta(delta)
			elif _is_host or not _ready:
				var chegou := _ws.get_close_code() == 4010      # o servidor oficial assumiu este mundo
				_retry("O servidor do jogo chegou; entrando nele." if chegou else "O servidor de salas fechou a conexão (%d %s)." % [_ws.get_close_code(), _ws.get_close_reason()], ESPERA_PASSAGEM if chegou else 3.0)
				return
		if not _ws_open:
			_connect_t -= delta
			if _connect_t <= 0.0 and not (servidor and _is_host):
				_retry("O servidor de salas não respondeu.")
				return
	for cid in _conns.keys():
		if _conns.has(cid):
			if Time.get_ticks_msec() > int(_conns[cid].get("saindo", 1 << 60)):
				_drop(cid)
			else:
				_poll_conn(cid)
	if _ready and not _is_host and not dono_do_mundo.is_empty():
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 3.0
			_send_conn(_host_conn, {"t": "ping", "a": Time.get_ticks_msec()})
	if _is_host and _ready:
		_relay -= delta
		if _relay <= 0.0:
			_relay = 0.1
			_host_tick()
	elif _ready and Time.get_ticks_msec() - _last_rx > 15000:
		_retry("O anfitrião parou de responder.", 1.2)
	elif not _is_host and not _ready and _retry_t < 0.0 and _my_id != "" and _my_id != _host_id():
		_visto += delta
		if _visto >= 2.0:
			_visto = 0.0
			_diag(_fase_txt())


func _on_sdp(tipo: String, sdp: String, cid: String, peer: String) -> void:
	if not _conns.has(cid):
		return
	var pc: WebRTCPeerConnection = _conns[cid].pc
	pc.set_local_description(tipo, sdp)
	var payload := {"sdp": {"type": tipo, "sdp": sdp}, "type": "data", "connectionId": cid, "browser": "godot"}
	if tipo == "offer":
		payload.merge({"label": cid, "serialization": "json", "reliable": true, "metadata": null})
	var err := _ws_send({"type": tipo.to_upper(), "payload": payload, "dst": peer})
	_log("%s %s enviada (erro %d, %d bytes)" % [cid, tipo, err, sdp.length()])
	if not _is_host:
		_diag("Entrando… %s enviada (erro %d)" % [tipo, err])


func _on_ice(mid: String, idx: int, cand: String, cid: String, peer: String) -> void:
	var linha := cand
	if linha.begins_with("a="):
		linha = linha.substr(2)
	if not linha.begins_with("candidate:"):
		linha = "candidate:" + linha
	var meio := mid if mid != "" else "0"
	var tipo := "outro"
	if " typ host" in linha:
		tipo = "host"
	elif " typ srflx" in linha:
		tipo = "pública"
	elif " typ relay" in linha:
		tipo = "relay"
	if _conns.has(cid):
		var c: Dictionary = _conns[cid]
		c["nc"] = int(c.get("nc", 0)) + 1
		if tipo == "host":
			c["nh"] = int(c.get("nh", 0)) + 1
		elif tipo == "pública":
			c["ns"] = int(c.get("ns", 0)) + 1
	var err := _ws_send({"type": "CANDIDATE", "payload": {"candidate": {"candidate": linha, "sdpMid": meio, "sdpMLineIndex": idx}, "type": "data", "connectionId": cid}, "dst": peer})
	_log("%s candidato %s mid=%s (erro %d)" % [cid, tipo, meio, err])
	if not _is_host and _conns.has(cid) and int(_conns[cid].get("nc", 0)) <= 4:
		_diag(_fase_txt())


func _on_canal(ch: WebRTCDataChannel, cid: String) -> void:
	if _conns.has(cid):
		_conns[cid].ch = ch


## Servidor dedicado: registra de novo o lugar dele no servidor de salas sem derrubar quem está jogando.
var _porta_t := 0.0


func _reabrir_porta(delta: float) -> void:
	_porta_t -= delta
	if _porta_t > 0.0:
		return
	_porta_t = 5.0
	_log("reabrindo a porta de entrada")
	_open_ws(_host_id())
