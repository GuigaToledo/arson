## Parte 1 de 2 de net_nativo.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node

## Rede do app (celular/computador), compatível com a rede do navegador (web/arson_net.js):
## fala o mesmo protocolo do PeerJS (servidor de salas 0.peerjs.com por WebSocket, dados por WebRTC
## com mensagens JSON), então o app entra no mesmo mundo que os jogadores do navegador.
## O primeiro a chegar vira o anfitrião (ID fixo); os outros se conectam nele.
## Mesmas funções que o NetSync chama no ArsonNet do navegador.
## Precisa da extensão WebRTC nativa (addons/webrtc_native).

const SERVIDOR := "wss://arson-sinal.arson-rpg.workers.dev/peerjs"
const CHAVE := "peerjs"
const HOST_ID := "arson-godot-mundo-v2-q9w4z"
const MAX_PLAYERS := 20
const ICE_STUN := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]}]}
## TURN gratuito (openrelay.metered.ca) está fora do ar. No celular a coleta espera
## esses servidores e a oferta não chega no navegador. Sem credencial nova, só STUN.
const ICE := {"iceServers": [
	{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302", "stun:global.stun.twilio.com:3478"]},
	{"urls": ["turn:openrelay.metered.ca:80", "turn:openrelay.metered.ca:443", "turn:openrelay.metered.ca:443?transport=tcp"],
		"username": "openrelayproject", "credential": "openrelayproject"},
]}

var uid := ""
## Sala separada (igual ao ?sala= do navegador): HOST_ID + "-" + sala.
var sala := ""
var _ws: WebSocketPeer
var _my_id := ""
var _is_host := false
var _ready := false
var _running := false
var _status := "desconectado"
var _name := "Viajante"
var _me = null
var _players := {}
var _chat: Array = []
var _events: Array = []
var _inbox: Array = []
var _world = null
var _world_in = null
## conexões: connectionId -> {pc, ch, peer, uid, open}
var _conns := {}
var _host_conn := ""
var _hb := 0.0
var _relay := 0.0
var _retry_t := -1.0
var _last_rx := 0
var _ws_open := false
var _connect_t := 0.0
var _visto := 0.0
## Mundo reserva (igual ao navegador): usado depois de várias tentativas sem conseguir entrar.
const FALHAS_ATE_RESERVA := 6
## No mundo reserva, de tempos em tempos uma "sonda" (outra ligação, sem sair de onde está) tenta
## o mundo principal; conseguindo, vamos todos para lá.
const SONDA_CADA := 25.0
signal achou
signal sumiu(vazio: bool)
var sonda := false
var _sonda_t := SONDA_CADA
var _sonda: Node = null
var _falhas := 0
var _reserva := false
## Servidor dedicado: se outro jogador já hospeda o mundo, entra nele como convidado (invisível) e
## pede o mundo; o anfitrião avisa todos e sai, o servidor assume e todos se reconectam nele.
## Nunca vai para o mundo reserva.
var servidor := false
var _pedir_t := 0.0
## Até quando (ms) esperar o servidor assumir antes de procurar o mundo de novo.
var _passagem_ate := 0
const ESPERA_PASSAGEM := 4.0


var _world_t := 0


## Texto do teste do WebRTC nativo (aba Diagnóstico): diz se a extensão carregou e se cria canal de dados.
static func teste_webrtc() -> String:
	var t := PackedStringArray()
	t.append("classe WebRTCPeerConnection: %s" % ClassDB.class_exists("WebRTCPeerConnection"))
	t.append("extensão nativa (WebRTCLibPeerConnection) carregada: %s" % ClassDB.class_exists("WebRTCLibPeerConnection"))
	if ClassDB.class_exists("WebRTCPeerConnection"):
		var pc := WebRTCPeerConnection.new()
		var e := pc.initialize({"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]})
		t.append("initialize: erro %d" % e)
		var ch := pc.create_data_channel("teste")
		t.append("create_data_channel: %s" % ("OK" if ch != null else "NULO (WebRTC não funciona neste aparelho)"))
		pc.close()
	return "\n".join(t)


static func disponivel() -> bool:
	# a classe vazia do motor responde "ok" a tudo: só vale se a extensão nativa carregou de verdade
	if not ClassDB.class_exists("WebRTCPeerConnection") or not ClassDB.class_exists("WebRTCLibPeerConnection"):
		return false
	var pc := WebRTCPeerConnection.new()
	var ok := pc.initialize({}) == OK
	pc.close()
	return ok


func _rnd(n: int) -> String:
	var a := "abcdefghijklmnopqrstuvwxyz0123456789"
	var s := ""
	for i in n:
		s += a[randi() % a.length()]
	return s


func _init() -> void:
	uid = _rnd(8)


func _log(m: String) -> void:
	print("[arson-net] ", m)
	NetSync.diag_log(m)


func _diag(m: String) -> void:
	_status = m
	_log(m)


# ------------------------------------------------------------ conexão com o servidor de salas
func _kill() -> void:
	for cid in _conns:
		var c: Dictionary = _conns[cid]
		var no: Node = c.get("no")
		if no and is_instance_valid(no):
			no.fechar()
			no.queue_free()
		else:
			if c.ch:
				c.ch.close()
			if c.pc:
				c.pc.close()
	_conns.clear()
	_host_conn = ""
	if _ws:
		_ws.close()
	_ws = null
	_ws_open = false
	_ready = false
	_is_host = false


## App em segundo plano: solta a sala (senão o mundo fica preso num celular parado e os outros
## não conseguem entrar). Ao voltar, conecta de novo.
func _notification(what: int) -> void:
	if not _running:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_kill()
		_retry_t = -1.0
		_diag("Jogo em segundo plano.")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_retry_t = 0.8


func _retry(why: String, segundos := 3.0) -> void:
	if sonda:
		_running = false
		sumiu.emit(why.begins_with("O anfitrião saiu"))
		return
	if servidor and _ready and not _is_host:
		segundos = 0.2  # o anfitrião saiu: o servidor pega o lugar antes dos outros
		_pedir_t = 0.0
	elif Time.get_ticks_msec() < _passagem_ate:
		segundos = maxf(segundos, ESPERA_PASSAGEM)
	# estava tentando entrar e não chegou a conectar
	if not servidor and not _ready and _my_id.begins_with("arsonapp"):
		_falhas += 1
		if _falhas >= FALHAS_ATE_RESERVA:
			_falhas = 0
			_reserva = not _reserva
	elif _ready:
		_falhas = 0
	_kill()
	_diag(why + " Tentando de novo…")
	_retry_t = segundos + (0.0 if servidor else randf())


func _open_ws(id: String) -> void:
	_my_id = id
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 1 << 20
	_ws.outbound_buffer_size = 1 << 20
	var url := "%s?key=%s&id=%s&token=%s&version=1.5.4" % [SERVIDOR, CHAVE, id, _rnd(10) + PlayerIdentity.instalacao_id()]
	var err := _ws.connect_to_url(url)
	_ws_open = false
	_connect_t = 12.0
	if err != OK:
		_retry("Erro ao iniciar a rede.")


func _host_id() -> String:
	return HOST_ID + ("-" + sala if sala != "" else "") + ("-reserva" if _reserva else "")


func _try_host() -> void:
	_kill()
	_diag("Procurando o mundo…")
	_open_ws(_host_id())


# ------------------------------------------------------------ API (igual ao ArsonNet do navegador)
func start(nome: String) -> void:
	if _running:
		return
	_name = nome.substr(0, 16)
	_running = true
	_try_host()


func _send_conn(cid: String, d: Dictionary) -> void:
	if not _conns.has(cid):
		return
	var ch: WebRTCDataChannel = _conns[cid].ch
	if ch and ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		# PeerJS (serialization "json") manda e lê JSON em bytes UTF-8
		ch.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
		ch.put_packet(JSON.stringify(d).to_utf8_buffer())


## Só campos conhecidos (igual ao clean() do navegador).
func _clean(s):
	if not s is Dictionary or not (s.get("x") is float or s.get("x") is int):
		return null
	var eq := {}
	if s.get("eq") is Dictionary:
		for k in s.eq:
			eq[str(k).substr(0, 3)] = str(s.eq[k]).substr(0, 40)
	var sm: Array = []
	if s.get("sm") is Array:
		for a in (s.sm as Array).slice(0, 2):
			if a is Array and a.size() == 6:
				sm.append(a)
	var sh: Array = []
	if s.get("sh") is Array:
		for x in (s.sh as Array).slice(0, 2):
			sh.append(str(x).substr(0, 9))
	return {
		"x": clampf(float(s.x), -20000, 20000), "y": clampf(float(s.get("y", 0)), -20000, 20000),
		"vx": clampf(float(s.get("vx", 0)), -600, 600), "vy": clampf(float(s.get("vy", 0)), -600, 600),
		"f": str(s.get("f", "S")).substr(0, 2), "a": str(s.get("a", "idle")).substr(0, 8), "n": str(s.get("n", "Viajante")).substr(0, 16),
		"eq": eq, "d": 1 if s.get("d") else 0, "k": clampi(int(s.get("k", 0)), 0, 60), "sf": 1 if s.get("sf") else 0, "l": clampi(int(s.get("l", 1)), 1, 9999),
		"c": str(s.get("c", "")).substr(0, 8), "hp": clampi(int(s.get("hp", 100)), 0, 100), "mp": clampi(int(s.get("mp", 100)), 0, 100), "sm": sm,
		"pt": str(s.get("pt", "")).substr(0, 24),
		"sh": sh, "shf": clampf(float(s.get("shf", 0)), 0, 1),
	}


func setMe(json: String) -> void:
	var s = _clean(JSON.parse_string(json))
	if s == null:
		return
	_me = s
	if not _is_host and _ready and _host_conn != "":
		_send_conn(_host_conn, {"t": "st", "uid": uid, "s": s})
	elif _is_host and _ready:
		_repassar(uid, s, "")


## Anfitrião: repassa na hora o estado de um jogador aos outros (sem esperar o próximo envio do mundo).
func _repassar(u: String, s: Dictionary, exceto: String) -> void:
	var m1 := {"t": "p1", "u": u, "s": s}
	for cid in _conns:
		var o: Dictionary = _conns[cid]
		if cid != exceto and str(o.get("uid", "")) != "" and o.get("open", false):
			_send_conn(cid, m1)


func _push_chat(n: String, text: String) -> void:
	_chat.append({"n": n.substr(0, 16), "text": text.substr(0, 120)})
	if _chat.size() > 30:
		_chat.pop_front()


func _relay_say(from_uid: String, text: String) -> void:
	var p = _me if from_uid == uid else _players.get(from_uid)
	var n: String = str(p.get("n", "?")) if p is Dictionary else "?"
	_push_chat(n, text)
	for cid in _conns:
		if _conns[cid].open:
			_send_conn(cid, {"t": "say", "n": n, "text": text.substr(0, 120)})


func say(text: String) -> void:
	text = text.strip_edges().substr(0, 120)
	if text == "" or not _ready:
		return
	if _is_host:
		_relay_say(uid, text)
	elif _host_conn != "":
		_send_conn(_host_conn, {"t": "say", "text": text})


func poll() -> String:
	var others := {}
	for k in _players:
		if k != uid:
			others[k] = _players[k]
	var out := {"status": _status, "host": _is_host, "ready": _ready, "uid": uid, "players": others,
		"chat": _chat, "events": _events, "inbox": _inbox, "world": null if _is_host else _world_in}
	_chat = []
	_events = []
	_inbox = []
	_world_in = null
	return JSON.stringify(out)


func setWorld(json: String) -> void:
	if _is_host:
		_world = JSON.parse_string(json)
		_world_t = Time.get_ticks_msec()


func send(json: String) -> void:
	var e = JSON.parse_string(json)
	if not e is Dictionary or not _ready:
		return
	if _is_host:
		_inbox.append({"from": uid, "e": e})
	elif _host_conn != "":
		_send_conn(_host_conn, {"t": "ev", "e": e})


func sendTo(to: String, json: String) -> void:
	var e = JSON.parse_string(json)
	if not e is Dictionary or not _is_host:
		return
	if to == uid:
		_events.append(e)
		return
	for cid in _conns:
		var c: Dictionary = _conns[cid]
		if c.uid == to and c.open:
			_send_conn(cid, {"t": "ev2", "e": e})


func savedName() -> String:
	return FileAccess.get_file_as_string("user://nome.txt").strip_edges() if FileAccess.file_exists("user://nome.txt") else ""


func saveName(n: String) -> void:
	var f := FileAccess.open("user://nome.txt", FileAccess.WRITE)
	if f:
		f.store_string(n.substr(0, 16))


func updateReady() -> bool:
	return false  # o app se atualiza pelo AppUpdate


func reloadForUpdate(_slot) -> void:
	pass


func _join() -> void:
	if servidor:
		_reserva = false
	_kill()
	_diag("Mundo encontrado. Entrando…")
	_open_ws("arsonapp" + _rnd(10))


func _fim_sonda(s) -> void:
	if is_instance_valid(s):
		s._kill()
		s.queue_free()
		if _sonda == s:
			_sonda = null


func _ao_achar() -> void:
	_fim_sonda(_sonda)
	if _reserva:
		_reserva = false
		_falhas = 0
		_retry("Achei os outros jogadores, juntando todos.", 0.5)


## Principal vazio e eu sozinho na reserva: volto para lá, onde quem chegar me encontra.
func _ao_sumir(vazio: bool) -> void:
	_fim_sonda(_sonda)
	if vazio and _reserva and _is_host and _conns.is_empty():
		_reserva = false
		_retry("Voltando ao mundo principal.", 0.5)


func _sondar() -> void:
	var s: Node = get_script().new()
	s.sonda = true
	s.sala = sala
	_sonda = s
	s.achou.connect(_ao_achar, CONNECT_DEFERRED)
	s.sumiu.connect(_ao_sumir, CONNECT_DEFERRED)
	add_child(s)
	s._running = true
	s._join()
	get_tree().create_timer(10.0).timeout.connect(_fim_sonda.bind(s))


func _ws_send(d: Dictionary) -> int:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return ERR_UNCONFIGURED
	return _ws.send_text(JSON.stringify(d))


## Nó próprio por ligação: no Android a extensão não chama lambda nem Callable.bind.
func _novo_no(cid: String, peer: String) -> Node:
	var no := Node.new()
	no.set_script(load("res://scripts/net/net_pc.gd"))
	no.cid = cid
	no.peer_id = peer
	no.dono = self
	add_child(no)
	# TURN morto trava a coleta no celular. Só STUN; se o aparelho recusar, o padrão.
	var err: int = no.montar(ICE_STUN)
	_log("conexão %s iniciada (erro %d)" % [cid, err])
	if not _is_host:
		_diag("Entrando… iniciada (erro %d)" % err)
	return no


## Cliente: conecta no anfitrião (eu ofereço, como o PeerJS do navegador faz).
func _connect_to_host() -> void:
	var cid := "dc_" + _rnd(12)
	var no := _novo_no(cid, _host_id())
	var pc: WebRTCPeerConnection = no.pc
	var ch: WebRTCDataChannel = pc.create_data_channel(cid, {"ordered": true})
	if ch == null:
		ch = pc.create_data_channel(cid)
	no.ch = ch
	_conns[cid] = {"pc": pc, "ch": ch, "peer": _host_id(), "uid": "", "open": false, "t0": Time.get_ticks_msec(), "st": -1, "nc": 0, "nh": 0, "ns": 0, "no": no, "_offer_sent": false}
	_host_conn = cid
	_diag("Entrando… canal %s" % ["ok" if ch != null else "NULO"])
	var eo := pc.create_offer()
	# Poll to let the session_description_created signal fire and send SDP via WebSocket.
	# In Godot 4 WebRTC native extension, we may need to poll multiple times OR
	# directly get the SDP and send it manually to ensure it reaches the host.
	for i in range(30):
		pc.poll()
		if eo == OK and _has_offer_sent(cid):
			break
	# Fallback: get local description directly and send if not sent via signal
	if eo == OK and not _has_offer_sent(cid):
		_send_offer_directly(pc, cid)
	if eo != OK:
		_diag("Entrando… oferta falhou (%d)" % eo)

func _has_offer_sent(cid: String) -> bool:
	# Check if the offer was already sent via the session_description_created signal
	return _conns.get(cid, {}).has("_offer_sent") and _conns[cid]._offer_sent

func _send_offer_directly(pc: WebRTCPeerConnection, cid: String) -> void:
	# On native Godot 4 WebRTC, we need to get the local description and send it
	# The native extension may not emit the signal reliably, so we send directly
	var sdp := pc.get_local_description("offer")
	if sdp and typeof(sdp) == TYPE_DICTIONARY:
		var sdp_str := sdp.get("sdp", "")
		var tipo := sdp.get("type", "offer")
		if sdp_str != "":
			_on_sdp(tipo, sdp_str, cid, _host_id())
			_conns[cid]._offer_sent = true


## Anfitrião: alguém pediu para entrar.
func _on_offer(src: String, p) -> void:
	if not _is_host or not p is Dictionary:
		return
	if _conns.size() >= MAX_PLAYERS:
		return
	var cid := str(p.get("connectionId", "dc_" + _rnd(12)))
	var no := _novo_no(cid, src)
	var pc: WebRTCPeerConnection = no.pc
	_conns[cid] = {"pc": pc, "ch": null, "peer": src, "uid": "", "open": false, "t0": Time.get_ticks_msec(), "nc": 0, "nh": 0, "ns": 0, "no": no, "_offer_sent": true}
	var sdp: Dictionary = p.get("sdp", {})
	pc.set_remote_description("offer", str(sdp.get("sdp", "")))
	pc.poll()


func _drop(cid: String) -> void:
	if not _conns.has(cid):
		return
	var c: Dictionary = _conns[cid]
	if c.uid != "":
		_players.erase(c.uid)
	var no: Node = c.get("no")
	if no and is_instance_valid(no):
		no.fechar()
		no.queue_free()
	else:
		if c.ch:
			c.ch.close()
		if c.pc:
			c.pc.close()
	_conns.erase(cid)
