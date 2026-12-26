## Parte 1 de 2 de net_nativo.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node

## Rede do jogo (PeerJS com WebRTC):
## fala o mesmo protocolo do PeerJS (servidor de salas 0.peerjs.com por WebSocket, dados por WebRTC
## com mensagens JSON), então o app entra no mesmo mundo que os jogadores do navegador.
## O primeiro a chegar vira o anfitrião (ID fixo); os outros se conectam nele.
## Funções que o NetSync chama.
## Precisa da extensão WebRTC nativa (addons/webrtc_native).

const SERVIDOR := "wss://arson-sinal.arson-rpg.workers.dev/peerjs"
const CHAVE := "peerjs"
const HOST_ID := "arson-godot-mundo-v2-q9w4z"
const MAX_PLAYERS := 20
const Guarda := preload("res://scripts/net/net_guarda.gd")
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
var _world_in = null
var _aliados_in := {}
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
## Servidor dedicado: o servidor de salas reserva o lugar para ele (senha_sala) e tira de lá o jogador que estiver
## hospedando; todos entram de novo, agora no servidor. Nunca entra como convidado nem vai para o mundo reserva.
var servidor := false
## Prova, para o servidor de salas, de que este é o servidor oficial (só existe na máquina dele).
var senha_sala := ""
## Endereço do servidor de salas (os testes no editor podem usar um local: --sinal=ws://...).
var salas := SERVIDOR
## O mundo em que entrei é hospedado pelo servidor oficial (quem diz é o servidor de salas, não o anfitrião).
var oficial := false
## Quem hospeda já respondeu ao "oi" (jogo desta versão em diante): {v, m, of}.
var dono_do_mundo := {}
## Muda quando as mensagens da rede mudam de um jeito que a versão anterior não entende.
const PROTOCOLO := 3
## Quem sou eu para o anfitrião: versão do jogo e a marca do mapa (NetSync preenche).
var minha_versao := ""
var meu_mapa := ""
## Expulso ou recusado: não tenta de novo até alguém mandar (NetSync mostra o motivo).
var barrado := ""
## Demora de ida e volta até o anfitrião, em ms (-1 = ainda não mediu).
var ping := -1
var _ping_t := 1.0
var _bytes_env := 0
var _bytes_rec := 0
var recusadas := 0
## Até quando (ms) esperar o servidor assumir antes de procurar o mundo de novo.
var _passagem_ate := 0
const ESPERA_PASSAGEM := 4.0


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
	randomize()
	uid = _rnd(12)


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
	_fila.clear()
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


## conta = a tentativa falhou de verdade (muitas seguidas levam ao mundo reserva).
func _retry(why: String, segundos := 3.0, conta := true) -> void:
	if sonda:
		_running = false
		sumiu.emit(why.begins_with("O anfitrião saiu"))
		return
	if Time.get_ticks_msec() < _passagem_ate:
		segundos = maxf(segundos, ESPERA_PASSAGEM)
	# estava tentando entrar e não chegou a conectar
	if conta and not servidor and not _ready and _my_id.begins_with("arsonapp"):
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
	if senha_sala != "":
		_ws.handshake_headers = PackedStringArray(["x-servidor: " + senha_sala])
	var url := "%s?key=%s&id=%s&token=%s&version=1.5.4" % [salas, CHAVE, id, _rnd(10) + PlayerIdentity.instalacao_id()]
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


# ------------------------------------------------------------ API
func start(nome: String) -> void:
	if _running:
		return
	_name = nome.substr(0, 16)
	_running = true
	_try_host()


func _send_conn(cid: String, d: Dictionary) -> void:
	_send_txt(cid, JSON.stringify(d))


## Anfitrião: o que vai para cada jogador neste quadro sai junto, numa mensagem só (cada envio custa bem mais que os bytes dele).
var _fila := {}                    # ligação -> [textos]
const FILA_BYTES := 15000


func _send_txt(cid: String, s: String) -> void:
	if not _is_host:
		_mandar(cid, s)
	elif _conns.has(cid):
		if not _fila.has(cid):
			_fila[cid] = []
		_fila[cid].append(s)


## Fim do quadro: manda o que juntou.
func _despachar() -> void:
	for cid: String in _fila:
		if not _conns.has(cid):
			continue
		var junta: bool = _conns[cid].has("v")      # um jogo antigo não entende mensagens juntas
		var parte := PackedStringArray()
		var tam := 0
		for s: String in _fila[cid]:
			if tam > 0 and (tam + s.length() > FILA_BYTES or not junta):
				_mandar(cid, _juntar(parte))
				parte.clear()
				tam = 0
			parte.append(s)
			tam += s.length()
		_mandar(cid, _juntar(parte))
	_fila.clear()


func _juntar(l: PackedStringArray) -> String:
	return l[0] if l.size() == 1 else "{\"t\":\"j\",\"l\":[" + ",".join(l) + "]}"


func _mandar(cid: String, s: String) -> void:
	if not _conns.has(cid):
		return
	var ch: WebRTCDataChannel = _conns[cid].ch
	if ch and ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
		# PeerJS (serialization "json") manda e lê JSON em bytes UTF-8
		var t0 := Prof.t()
		var b := s.to_utf8_buffer()
		_bytes_env += b.size()
		ch.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
		ch.put_packet(b)
		Prof.add("rede_envia", t0)


## Fila de saída de uma ligação, em bytes: quem não dá conta de receber fica sem os quadros que podem esperar.
func _entupida(cid: String) -> bool:
	var ch: WebRTCDataChannel = _conns[cid].ch
	return ch != null and ch.get_buffered_amount() > 400000


## Maior posição aceita, bem além do mapa (com 20.000 a cidade ficava de fora e o outro jogador era desenhado longe de
## onde estava; só as invocações dele apareciam no lugar).
const LIMITE_POS := 200000.0


## Só campos conhecidos, cada um no tipo e no tamanho certos.
func _clean(s):
	if not s is Dictionary or not (s.get("x") is float or s.get("x") is int):
		return null
	var eq := {}
	if s.get("eq") is Dictionary:
		for k in s.eq:
			if eq.size() >= 24:
				break
			eq[Guarda.codigo(str(k), 3)] = Guarda.codigo(s.eq[k], 40)
	var sh: Array = []
	if s.get("sh") is Array:
		for x in (s.sh as Array).slice(0, 2):
			sh.append(Guarda.codigo(x, 9))
	return {
		"x": Guarda.num(s.x, -LIMITE_POS, LIMITE_POS), "y": Guarda.num(s.get("y"), -LIMITE_POS, LIMITE_POS),
		"vx": Guarda.num(s.get("vx"), -600, 600), "vy": Guarda.num(s.get("vy"), -600, 600),
		"f": Guarda.codigo(s.get("f", "S"), 2), "a": Guarda.codigo(s.get("a", "idle"), 12), "n": Guarda.nome(s.get("n")),
		"eq": eq, "d": 1 if s.get("d") else 0, "k": int(Guarda.num(s.get("k"), 0, 60)), "sf": 1 if s.get("sf") else 0, "l": int(Guarda.num(s.get("l"), 1, 9999, 1)),
		"c": Guarda.codigo(s.get("c", ""), 8), "hp": int(Guarda.num(s.get("hp"), 0, 100, 100)), "mp": int(Guarda.num(s.get("mp"), 0, 100, 100)), "iv": 1 if s.get("iv") else 0,
		"pt": Guarda.codigo(s.get("pt", ""), 24), "pv": 1 if s.get("pv") else 0, "mt": Guarda.codigo(s.get("mt", ""), 8), "ap": Guarda.codigo(s.get("ap", ""), 24), "sh": sh, "arm": Guarda.codigo(s.get("arm", ""), 10), "shf": Guarda.num(s.get("shf"), 0, 1), "shp": 1 if s.get("shp") else 0,
	}


var _me_t := 0


func setMe(estado: Dictionary) -> void:
	var s = _clean(estado)
	if s == null:
		return
	# parado e igual: só de vez em quando, para o anfitrião saber que continuo aqui
	var agora := Time.get_ticks_msec()
	if not _is_host and _me is Dictionary and agora - _me_t < 400 and s == _me:
		return
	_me = s
	_me_t = agora
	if not _is_host and _ready and _host_conn != "":
		_send_conn(_host_conn, {"t": "st", "uid": uid, "s": s})
	elif _is_host and _ready:
		_repassar(uid, s, "")


## Até onde (em quadrados) um jogador recebe o que o outro faz a cada instante. Mais longe, só o resumo de cada segundo.
const PERTO := 45.0


## Onde está (na grade) o jogador desta ligação. INF = ainda não disse.
func _lugar(cid: String) -> Vector2:
	return _conns[cid].get("g", Vector2.INF)


func _ao_alcance(cid: String, onde: Vector2) -> bool:
	var g := _lugar(cid)
	return g != Vector2.INF and onde != Vector2.INF and g.distance_squared_to(onde) < PERTO * PERTO


var _resto := {}                   # jogador -> o que ele tinha na ficha (menos o que muda o tempo todo)


## Anfitrião: repassa na hora o estado de um jogador a quem está perto dele (sem esperar o próximo envio do mundo).
func _repassar(u: String, s: Dictionary, exceto: String) -> void:
	var onde := Iso.to_grid(Vector2(float(s.x), float(s.y)))
	if exceto != "":
		_conns[exceto]["g"] = onde
	# o que muda o tempo todo vai curto ("q"); a ficha inteira só quando algo nela muda (e no resumo de cada segundo)
	var resto: int = [s.eq, s.d, s.k, s.sf, s.l, s.c, s.iv, s.pt, s.sh, s.shp, s.n, s.get("gm", 0), s.get("mt", ""), s.get("pv", 0), s.get("ap", "")].hash()
	var inteiro: bool = int(_resto.get(u, 0)) != resto
	_resto[u] = resto
	var m1 := ""
	for cid in _conns:
		var o: Dictionary = _conns[cid]
		if cid != exceto and str(o.get("uid", "")) != "" and o.get("open", false) and _ao_alcance(cid, onde) and not _entupida(cid):
			if m1 == "":
				m1 = JSON.stringify({"t": "p1", "u": u, "s": s} if inteiro else {"t": "q", "l": [u, snappedf(s.x, 0.1), snappedf(s.y, 0.1), int(s.vx), int(s.vy), s.f, s.a, s.hp, s.mp, s.shf]})
			_send_txt(cid, m1)


## Anfitrião: manda uma mensagem a todos os que estão perto de um lugar (menos quem a causou).
func espalhar(d: Dictionary, onde: Vector2, exceto_uid := "") -> void:
	var txt := ""
	for cid in _conns:
		var o: Dictionary = _conns[cid]
		if o.open and o.uid != "" and o.uid != exceto_uid and _ao_alcance(cid, onde):
			if txt == "":
				txt = JSON.stringify(d)
			_send_txt(cid, txt)


## Invocações: as minhas (para o anfitrião ou, se sou eu, para quem está perto).
func setAliados(d: Dictionary, onde: Vector2) -> void:
	if not _ready:
		return
	if _is_host:
		d["u"] = uid
		espalhar(d, onde)
	elif _host_conn != "" and not dono_do_mundo.is_empty():
		_send_conn(_host_conn, d)


func _push_chat(n: String, text: String, tipo := "") -> void:
	_chat.append({"n": Guarda.texto(n, 24), "text": Guarda.texto(text, 200), "k": tipo})
	if _chat.size() > 30:
		_chat.pop_front()


func _relay_say(from_uid: String, text: String) -> void:
	text = Guarda.texto(text, 120)
	if text == "":
		return
	var p = _me if from_uid == uid else _players.get(from_uid)
	var n: String = str(p.get("n", "?")) if p is Dictionary else "?"
	falar_como(n, text, "gm" if p is Dictionary and p.get("gm") else "")


## Anfitrião: uma fala para todos. tipo "gm" = equipe do servidor, "srv" = o próprio servidor.
func falar_como(n: String, text: String, tipo := "") -> void:
	_push_chat(n, text, tipo)
	for cid in _conns:
		if _conns[cid].open:
			_send_conn(cid, {"t": "say", "n": n, "text": text, "k": tipo})


func say(text: String) -> void:
	text = Guarda.texto(text, 120)
	if text == "" or not _ready:
		return
	if _is_host:
		_relay_say(uid, text)
	elif _host_conn != "":
		_send_conn(_host_conn, {"t": "say", "text": text})


## Tudo o que chegou desde a última vez.
func poll() -> Dictionary:
	var others := {}
	for k in _players:
		if k != uid:
			others[k] = _players[k]
	var out := {"status": _status, "host": _is_host, "ready": _ready, "uid": uid, "players": others,
		"chat": _chat, "events": _events, "inbox": _inbox, "world": null if _is_host else _world_in, "aliados": _aliados_in}
	_chat = []
	_events = []
	_inbox = []
	_world_in = null
	_aliados_in = {}
	return out


## Anfitrião: manda a cada jogador os monstros dele (uid -> texto pronto da lista). Devolve quem não pôde receber agora
## (a ligação dele está entupida): para ele a lista precisa ir de novo.
func setWorld(por_uid: Dictionary) -> Array:
	var faltou := []
	for u: String in por_uid:
		var cid := _de_quem(u)
		if cid == "" or not _conns[cid].open:
			continue
		if _entupida(cid):
			faltou.append(u)
		else:
			_send_txt(cid, "{\"t\":\"w\",\"m\":" + str(por_uid[u]) + "}")
	return faltou


func send(e: Dictionary) -> void:
	if not _ready:
		return
	if _is_host:
		_inbox.append({"from": uid, "e": e})
	elif _host_conn != "":
		_send_conn(_host_conn, {"t": "ev", "e": e})


## Vários eventos pequenos (dano, efeitos) numa mensagem só.
func sendLote(l: Array) -> void:
	if not _ready:
		return
	if _is_host:
		for e in l:
			_inbox.append({"from": uid, "e": e})
	elif _host_conn != "":
		for i in range(0, l.size(), 60):
			_send_conn(_host_conn, {"t": "evs", "l": l.slice(i, i + 60)})


func sendTo(to: String, e: Dictionary) -> void:
	if not _is_host:
		return
	if to == uid:
		_events.append(e)
		return
	var cid := _de_quem(to)
	if cid != "" and _conns[cid].open:
		_send_conn(cid, {"t": "ev2", "e": e})


## A ligação de um jogador ("" se ele não está mais aqui).
func _de_quem(u: String) -> String:
	for cid in _conns:
		if _conns[cid].uid == u:
			return cid
	return ""


## Instalação de quem está nesta identificação, carimbada pelo servidor de salas ("" se não dá para saber).
func instalacao_de(u: String) -> String:
	var cid := _de_quem(u)
	return str(_conns[cid].get("de", {}).get("inst", "")) if cid != "" else ""


## Papel de um jogador no servidor: "" (jogador), "gm" ou "admin".
func papel_de(u: String) -> String:
	var cid := _de_quem(u)
	return str(_conns[cid].get("papel", "")) if cid != "" else ""


func savedName() -> String:
	return FileAccess.get_file_as_string("user://nome.txt").strip_edges() if FileAccess.file_exists("user://nome.txt") else ""


func saveName(n: String) -> void:
	var f := FileAccess.open("user://nome.txt", FileAccess.WRITE)
	if f:
		f.store_string(n.substr(0, 16))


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
	s.salas = salas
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
	# consulta algumas vezes para a oferta sair logo (sinal session_description_created); se não sair agora,
	# sai nos próximos quadros, que também consultam a conexão (_poll_conn)
	for i in range(30):
		pc.poll()
		if eo == OK and _has_offer_sent(cid):
			break
	if eo != OK:
		_diag("Entrando… oferta falhou (%d)" % eo)

func _has_offer_sent(cid: String) -> bool:
	# Check if the offer was already sent via the session_description_created signal
	return bool(_conns.get(cid, {}).get("_offer_sent", false))



## Anfitrião: alguém pediu para entrar.
## `de` vem carimbado pelo servidor de salas (só para o servidor oficial): instalação, marca do IP e nome.
func _on_offer(src: String, p, de := {}) -> void:
	if not _is_host or not p is Dictionary or not p.get("sdp") is Dictionary:
		return
	if _conns.size() >= MAX_PLAYERS or not _aceita(de):
		recusadas += 1
		return
	var cid := Guarda.codigo(p.get("connectionId", ""), 40)
	if cid == "" or _conns.has(cid):
		cid = "dc_" + _rnd(12)
	var no := _novo_no(cid, src)
	var pc: WebRTCPeerConnection = no.pc
	_conns[cid] = {"pc": pc, "ch": null, "peer": src, "uid": "", "open": false, "t0": Time.get_ticks_msec(), "nc": 0, "nh": 0, "ns": 0, "no": no, "_offer_sent": true,
		"guarda": Guarda.new(), "de": de}
	var sdp: Dictionary = p.get("sdp", {})
	pc.set_remote_description("offer", str(sdp.get("sdp", "")))
	pc.poll()


## Quem pode entrar (o servidor dedicado troca por uma conferência dele: banidos e ligações demais do mesmo lugar).
var porteiro := Callable()


func _aceita(de: Dictionary) -> bool:
	return not porteiro.is_valid() or bool(porteiro.call(de))


## Derruba uma ligação dizendo o motivo.
func expulsar(cid: String, motivo: String, tipo := "fora") -> void:
	if not _conns.has(cid):
		return
	if _conns[cid].open:
		_send_conn(cid, {"t": "fora", "k": tipo, "m": motivo})
	_conns[cid]["saindo"] = Time.get_ticks_msec() + 700      # dá tempo de o aviso chegar


func _drop(cid: String) -> void:
	if not _conns.has(cid):
		return
	var c: Dictionary = _conns[cid]
	if c.uid != "":
		_players.erase(c.uid)
		_resto.erase(c.uid)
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
