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
				_is_host = true
				_ready = true
				_players = {}
				_falhas = 0
				_diag("Online — mundo reserva, você hospeda." if _reserva else "Online — você está hospedando o mundo.")
			else:
				_ws_open = true
				_connect_to_host()
		"ID-TAKEN":
			_ws_open = true
			_join()  # outro jogador é o anfitrião: entro no mundo dele
		"ERROR", "INVALID-KEY":
			_retry("Falha no servidor de salas.")
		"EXPIRE":
			# mensagem para alguém que não está mais lá
			if not _is_host:
				_retry("O anfitrião saiu; assumindo o mundo…", 1.2)
		"LEAVE":
			var src := str(m.get("src", ""))
			for cid in _conns.keys():
				if str(_conns[cid].peer) == src:
					_drop(cid)
			if not _is_host and src == _host_id():
				_retry("O anfitrião saiu.", 1.2)
		"OFFER":
			_on_offer(str(m.get("src", "")), m.get("payload", {}))
		"ANSWER":
			var p: Dictionary = m.get("payload", {})
			var cid := str(p.get("connectionId", ""))
			if _conns.has(cid):
				var sdp: Dictionary = p.get("sdp", {})
				var pc_r: WebRTCPeerConnection = _conns[cid].pc
				var er: int = pc_r.set_remote_description("answer", str(sdp.get("sdp", "")))
				_diag("Entrando… resposta do anfitrião (erro %d)" % er)
		"CANDIDATE":
			var p2: Dictionary = m.get("payload", {})
			var cid2 := str(p2.get("connectionId", ""))
			if _conns.has(cid2):
				var c: Dictionary = p2.get("candidate", {})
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
	var c: Dictionary = _conns[cid]
	var t := str(d.get("t", ""))
	if _is_host:
		if t == "st" and d.get("s") is Dictionary:
			c.uid = str(d.get("uid", "")).substr(0, 16)
			var s = _clean(d.s)
			if s != null:
				s["seen"] = Time.get_ticks_msec()
				_players[c.uid] = s
				_repassar(c.uid, s, cid)
		elif t == "say" and c.uid != "":
			_relay_say(c.uid, str(d.get("text", "")))
		elif t == "ev" and c.uid != "" and d.get("e") is Dictionary and _inbox.size() < 200:
			_inbox.append({"from": c.uid, "e": d.e})
		elif t == "srv":
			_passar_ao_servidor()
	else:
		_last_rx = Time.get_ticks_msec()
		if t == "w" and d.get("p") is Dictionary:
			_players = d.p
			if d.get("m") != null:
				_world_in = d.m
		elif t == "p1" and d.get("s") is Dictionary and str(d.get("u", "")) != uid:
			_players[str(d.get("u", "")).substr(0, 16)] = d.s
		elif t == "say":
			_push_chat(str(d.get("n", "?")), str(d.get("text", "")))
		elif t == "ev2" and d.get("e") is Dictionary and _events.size() < 200:
			_events.append(d.e)
		elif t == "srv":
			_passagem_ate = Time.get_ticks_msec() + 8000


## Anfitrião: o servidor do jogo pediu o mundo. Avisa todos, solta o lugar de anfitrião e, depois que
## o servidor assumir, entra nele como os outros.
func _passar_ao_servidor() -> void:
	if servidor or not _is_host:
		return
	_passagem_ate = Time.get_ticks_msec() + 8000
	for cid in _conns:
		if _conns[cid].open:
			_send_conn(cid, {"t": "srv"})
	get_tree().create_timer(0.3).timeout.connect(func():
		if _is_host:
			_retry("O servidor do jogo chegou; passando o mundo para ele.", ESPERA_PASSAGEM))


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
			if cid == _host_conn:
				_ready = true
				_last_rx = Time.get_ticks_msec()
				_diag("Online — conectado ao mundo.")
				if sonda:
					_running = false
					achou.emit()
					return
		elif Time.get_ticks_msec() - int(c.t0) > 15000:
			var porque3 := _falha_rota(st, c)
			_drop(cid)
			if cid == _host_conn:
				_retry(porque3)
			return
	while ch.get_available_packet_count() > 0:
		var raw := ch.get_packet()
		var d = JSON.parse_string(raw.get_string_from_utf8())
		if d is Dictionary:
			_on_data(cid, d)


func _host_tick() -> void:
	var agora := Time.get_ticks_msec()
	for k in _players.keys():
		if k != uid and agora - int(_players[k].get("seen", 0)) > 6000:
			_players.erase(k)
	if _me != null:
		var eu: Dictionary = (_me as Dictionary).duplicate()
		eu["seen"] = agora
		_players[uid] = eu
	var msg := {"t": "w", "p": _players, "m": _world if agora - _world_t < 2000 else null}
	for cid in _conns:
		var c: Dictionary = _conns[cid]
		if c.uid != "" and c.open:
			_send_conn(cid, msg)


func _process(delta: float) -> void:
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
				_hb = 5.0
				_ws_send({"type": "HEARTBEAT"})
		elif st == WebSocketPeer.STATE_CLOSED:
			# tentando ser o anfitrião e o servidor recusou antes de abrir: o ID já tem dono (ID-TAKEN)
			if not _ws_open and _my_id == _host_id():
				_join()
				return
			if _is_host or not _ready:
				_retry("O servidor de salas fechou a conexão (%d %s)." % [_ws.get_close_code(), _ws.get_close_reason()])
				return
		if not _ws_open:
			_connect_t -= delta
			if _connect_t <= 0.0:
				_retry("O servidor de salas não respondeu.")
				return
	for cid in _conns.keys():
		_poll_conn(cid)
	# servidor que entrou como convidado (alguém já hospedava): pede o mundo ao anfitrião
	if servidor and _ready and not _is_host:
		_pedir_t -= delta
		if _pedir_t <= 0.0:
			_pedir_t = 20.0
			_diag("Pedindo o mundo ao anfitrião atual…")
			_send_conn(_host_conn, {"t": "srv"})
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
