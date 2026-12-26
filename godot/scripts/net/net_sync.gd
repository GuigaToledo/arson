## Parte 2 de 2 de net_sync.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name NetSync
extends "res://scripts/net/net_sync_p1.gd"
## Ponte entre o jogo e a rede (net_nativo.gd: WebRTC nativo, protocolo do PeerJS).
## O meu estado vai 20 vezes por segundo; os outros jogadores aparecem, andam e somem por aqui.
## Monstros compartilhados: quem hospeda (o servidor dedicado) roda a inteligência deles e manda o estado; os outros só
## espelham. Dano, efeitos e controles vão para o anfitrião, que confere cada pedido (net_pedidos.gd); a experiência e o dano
## que os monstros causam voltam para cada jogador.
## Fora do jogo instalado (editor) roda offline, a não ser com --rede.

signal chat_received(who: String, text: String, tipo: String)

const PAINEL_TROCA = preload("res://scripts/ui/trade_panel.gd")
const Registro := preload("res://scripts/game/registro.gd")
const GRUPO_PAINEL = preload("res://scripts/ui/grupo_panel.gd")
const PAINEL_CIDADE = preload("res://scripts/ui/cidade_painel.gd")
const PAINEL_LEILAO = preload("res://scripts/ui/leilao_painel.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
const Aviso := preload("res://scripts/ui/aviso_servidor.gd")
const GmRede := preload("res://scripts/gm/gm_rede.gd")

static var inst: NetSync = null

var enabled := false
var net_ready := false
var status := "offline"
## Registro da rede em memória (aba Diagnóstico do menu): últimas linhas, com a hora.
static var diag_lines: PackedStringArray = PackedStringArray()


static func diag_log(m: String) -> void:
	diag_lines.append("%s %s" % [Time.get_time_string_from_system(), m])
	if diag_lines.size() > 120:
		diag_lines = diag_lines.slice(diag_lines.size() - 120)


var is_host := false
var online_count := 1
var uid := ""
var _net = null
## Sou o servidor dedicado (sem personagem) e, nele, quem cuida das ordens da administração (servidor_admin.gd).
var _srv := false
var admin = null
## E, em quem joga, a parte da equipe: a chave de GM e as ordens ao servidor.
var gm = null
## Experiência em dobro (ou mais) por ordem da administração.
var xp_vezes := 1.0
var _pedidos = null
var _mundo = null
var _meus_aliados := Aliados.new()
var _acc := 0.0
var _acc_mundo := 0.0
var _acc_lote := 0.0
var _acc_al := 0.0
var _acc_ferir := 0.0
## Diagnóstico (--rede-debug): escreve no console a cada 5 s.
var debug := false
var _dbg_t := 0.0
var _dbg := {"mundo": 0, "dano_env": 0, "xp": 0, "hit": 0, "aliado": 0}
## Teste (--teste-congela): o anfitrião para de mandar os monstros depois de 20 s.
var _congela := false


func _enter_tree() -> void:
	inst = self


func _exit_tree() -> void:
	if inst == self:
		inst = null


## Servidor dedicado (--servidor): o jogo roda sem tela como anfitrião fixo do mundo. Não tem
## personagem (ninguém o vê, não divide experiência); só calcula os monstros e repassa os jogadores.
static func servidor() -> bool:
	return OS.get_cmdline_user_args().has("--servidor")


## Este jogo só espelha os monstros (outro jogador hospeda o mundo)?
static func is_puppet() -> bool:
	return inst != null and inst.enabled and inst.net_ready and not inst.is_host


func setup(p: Player, w: Node2D) -> void:
	player = p
	world = w
	# só o jogo instalado entra na rede; rodando pelo projeto, com --rede (testes), e --sala=x usa uma sala separada
	var args := OS.get_cmdline_user_args()
	_srv = servidor()
	RemotePlayer.leve = _srv
	var quer: bool = AppUpdate.no_pc() or args.has("--rede") or _srv
	var NN = load("res://scripts/net/net_nativo.gd")
	if not quer or not NN.disponivel():
		status = "offline" if not quer else "offline (rede indisponível)"
		return
	_net = NN.new()
	_net.add_to_group("rede_nativa")
	_net.servidor = _srv
	_net.minha_versao = Boot._read("res://app/jogo.txt")
	if _srv:
		_net.senha_sala = _senha_do_servidor()
	for a in args:
		if str(a).begins_with("--sala="):
			_net.sala = str(a).split("=")[1]
		elif str(a).begins_with("--sinal=") and OS.has_feature("editor"):
			_net.salas = str(a).trim_prefix("--sinal=")
	_net.fui_barrado.connect(_ao_ser_barrado)
	_pedidos = load("res://scripts/net/net_pedidos.gd").new(self)
	gm = GmRede.new(self)
	_mundo = load("res://scripts/net/net_mundo.gd").new()
	add_child(_net)
	debug = args.has("--rede-debug")
	if args.has("--teste-reserva"):
		_net._reserva = true
	if args.has("--teste-congela"):
		get_tree().create_timer(20.0).timeout.connect(func(): _congela = true)
	enabled = true
	var nm0 := player.display_name if player.display_name != "" else str(_net.savedName())
	if nm0 == "":
		nm0 = "Mago %d" % randi_range(100, 999)
	_net.saveName(nm0)
	player.display_name = nm0
	_net.start(nm0)


## A prova, para o servidor de salas, de que este é o servidor oficial. Só existe na máquina dele: o systemd a entrega numa
## pasta que só este programa lê. Nunca aparece em registro nenhum.
static func _senha_do_servidor() -> String:
	var pasta := OS.get_environment("CREDENTIALS_DIRECTORY")
	var arq := pasta.path_join("sinal.token")
	return FileAccess.get_file_as_string(arq).strip_edges() if pasta != "" and FileAccess.file_exists(arq) else ""


## Os monstros do mapa têm número: se a lista for outra, os dois jogos falariam de monstros diferentes.
func _marca_do_mapa() -> String:
	var l := []
	for m in _monsters():
		if m.idx >= 0 and m.idx < 100000:
			l.append("%06d:%s" % [m.idx, m.mtype])
	l.sort()
	return "%d-%s" % [l.size(), ",".join(l).md5_text().substr(0, 12)] if not l.is_empty() else ""


# ------------------------------------------------------------ o que o jogo manda
func say(text: String) -> void:
	if enabled:
		_net.say(text)
	else:
		chat_received.emit(player.display_name, text, "")


## O que pode esperar 3 centésimos de segundo vai junto, numa mensagem só. Golpes seguidos no mesmo monstro viram um.
const LOTE := ["dmg", "fx", "cc"]
var _lote: Array = []
var _lote_dano := {}               # idx -> soma
var _lote_fx := {}                 # "idx|elemento|controle" -> evento


## Evento para o anfitrião (no anfitrião, cai na própria caixa de entrada).
func send(e: Dictionary) -> void:
	if not enabled:
		return
	_dbg.dano_env += 1
	var t := str(e.get("t", ""))
	if is_host or not t in LOTE:
		_net.send(e)
		return
	match t:
		"dmg":
			_lote_dano[int(e.i)] = int(_lote_dano.get(int(e.i), 0)) + int(e.n)
		"fx":
			var k := "%d|%s|%s" % [e.i, e.el, e.get("h", false)]
			if _lote_fx.has(k):
				_lote_fx[k]["p"] = maxf(float(_lote_fx[k].p), float(e.p))
			else:
				_lote_fx[k] = e
		_:
			_lote.append(e)


func _mandar_lote() -> void:
	if _lote.is_empty() and _lote_dano.is_empty() and _lote_fx.is_empty():
		return
	for i in _lote_dano:
		_lote.append({"t": "dmg", "i": i, "n": _lote_dano[i]})
	_lote.append_array(_lote_fx.values())
	_net.sendLote(_lote)
	_lote = []
	_lote_dano = {}
	_lote_fx = {}


## Anfitrião -> um jogador.
func send_to(to: String, e: Dictionary) -> void:
	if enabled:
		_net.sendTo(to, e)


## Controle de uma magia num monstro que é do anfitrião (monster.gd, impor). Os que a magia renova a cada quadro vão só
## quatro vezes por segundo, com uma folga na duração.
var _ctl := {}


func controle(m, ef: String, dur: float, v: float, onde: Vector2) -> void:
	if not enabled or is_host:
		return
	if ef in m.CONTINUOS:
		var chave := "%d|%s" % [m.idx, ef]
		var agora := Time.get_ticks_msec()
		if agora < int(_ctl.get(chave, 0)):
			return
		if _ctl.size() > 400:
			_ctl.clear()
		_ctl[chave] = agora + 250
		dur += 0.3
	var e := {"t": "cc", "i": m.idx, "c": ef, "d": snappedf(dur, 0.01)}
	if v != 0.0:
		e["v"] = snappedf(v, 0.01)
	if onde != Vector2.ZERO:
		e["x"] = snappedf(onde.x, 0.1)
		e["y"] = snappedf(onde.y, 0.1)
	send(e)


## Anfitrião: um monstro bateu na invocação de um jogador. Junta e manda ao dono dela 10 vezes por segundo.
var _feridos := {}                 # uid -> {rid: dano}


func ferir_aliado(dono: String, rid: int, n: int, _src := "monstro") -> void:
	if not _feridos.has(dono):
		_feridos[dono] = {}
	_feridos[dono][rid] = int(_feridos[dono].get(rid, 0)) + maxi(0, n)


func _mandar_feridos() -> void:
	for dono in _feridos:
		var l := []
		for rid in _feridos[dono]:
			l.append([rid, _feridos[dono][rid]])
		send_to(dono, {"t": "sdn", "l": l})
	_feridos.clear()


# ------------------------------------------------------------ quem é quem
## O jogador desta identificação (null se não está aqui).
func quem(u: String):
	if u == uid:
		return null if _srv else player
	var r = remotes.get(u)
	return r if is_instance_valid(r) else null


## É da equipe do servidor (entrou com a chave de GM ou de administrador)?
func da_equipe(u: String) -> bool:
	return _net != null and _net.papel_de(u) != ""


var _suspeitas := {}


## Anota um pedido fora do possível: no máximo um por minuto de cada tipo por jogador.
func suspeito(u: String, texto: String) -> void:
	var chave := u + texto.get_slice(" ", 0)
	var agora := Time.get_ticks_msec()
	if agora < int(_suspeitas.get(chave, 0)):
		return
	if _suspeitas.size() > 300:
		_suspeitas.clear()
	_suspeitas[chave] = agora + 60000
	diag_log("suspeito %s: %s" % [u, texto])
	if admin != null:
		admin.suspeita(u, texto)


## Quem o chefe persegue: o convidado mostra a barra de vida dele só enquanto for ele.
const MontariaDe := preload("res://scripts/world/montaria.gd")


func _mira(m) -> String:
	var alvo = null if m.dead else m.jogador_alvo()
	return uid if alvo != null and alvo == player else (str(alvo.uid) if alvo is RemotePlayer else "")


# ------------------------------------------------------------ a cada quadro
## Meu estado (20x/s).
func _enviar_eu() -> void:
	var eq := {}
	var ids: Dictionary = preload("res://scripts/game/transmog.gd").ids(player)      # os outros veem a aparência escolhida
	for k in ids:
		eq[str(k)] = ids[k]
	var voando := Nuvem.na_rede(player)
	_net.setMe({
		"x": snappedf(player.global_position.x, 0.1), "y": snappedf(player.global_position.y, 0.1),
		"vx": snappedf(player.velocity.x, 1.0), "vy": snappedf(player.velocity.y, 1.0),
		"sh": player.shield_els if player.shield_hp > 0.0 else [], "shp": 1 if player.shield_prim and player.shield_hp > 0.0 else 0,
		"arm": player.armadura if not player.dead else "",
		"shf": snappedf(player.shield_hp / maxf(1.0, player.shield_max), 0.01) if player.shield_hp > 0.0 else 0.0,
		"f": player.facing, "a": voando if not player.dead and voando != "" else player.anim, "n": player.display_name, "eq": eq,
		"d": player.dead, "k": int(ceil(player.caido_t)) if player.caido_t > 0.0 else 0, "sf": Rules.is_safe(player.global_position),
		"mt": Nuvem.montaria_na_rede(player) + MontariaDe.na_rede(player) if not player.dead else "", "l": player.level, "c": player.classe, "hp": int(round(player.hp * 100.0 / player.max_hp)),
		"mp": int(round(player.mp * 100.0 / maxf(1.0, player.max_mp))), "iv": player.invis, "ap": Aparencia.codigo(player.aparencia), "pt": player.grupo, "pv": player.pvp,
	})


func _process(delta: float) -> void:
	if not enabled:
		return
	if _net.meu_mapa == "":
		_net.meu_mapa = _marca_do_mapa()
	_acc += delta
	_acc_mundo += delta
	_acc_lote += delta
	_acc_al += delta
	_acc_ferir += delta
	if not _srv:
		if _acc >= 0.05:
			_acc = 0.0
			_enviar_eu()
		if net_ready and _acc_al >= 0.125:
			_acc_al = 0.0
			var al := _meus_aliados.mensagem(player)
			if not al.is_empty():
				_net.setAliados(al, Iso.to_grid(player.global_position))
		if _acc_lote >= 0.033:
			_acc_lote = 0.0
			_mandar_lote()
	if is_host and net_ready:
		if _acc_mundo >= 0.1:
			_acc_mundo = fmod(_acc_mundo, 0.1)
			if not _congela:
				var t0 := Prof.t()
				for u in _net.setWorld(_mundo.montar(self)):
					_mundo.repetir(u)
				Prof.add("rede_mundo", t0)
		if _acc_ferir >= 0.1:
			_acc_ferir = 0.0
			_mandar_feridos()
	var t1 := Prof.t()
	_receber(_net.poll())
	Prof.add("rede_eventos", t1)
	if not _srv:
		gm.passo(delta)
	if debug:
		_dbg_t += delta
		if _dbg_t >= 5.0:
			_dbg_t = 0.0
			_escrever_debug()


func _escrever_debug() -> void:
	var vivos := 0
	for m in _monsters():
		if not m.dead:
			vivos += 1
	var outros := []
	for rp in get_tree().get_nodes_in_group("remote_players"):
		outros.append("%s:%s:hp%d:inv%d" % [rp.display_name, rp.classe, rp.hp_pct, rp._sm_puppets.size()])
	print("ARSONDBG host=%s pronto=%s jogadores=%d monstros_vivos=%d %s outros=%s fps=%d ping=%d" % [is_host, net_ready, online_count, vivos, JSON.stringify(_dbg), outros, int(Engine.get_frames_per_second()), _net.ping])


func _receber(d: Dictionary) -> void:
	status = d.status
	is_host = d.host
	uid = d.uid
	if net_ready and not d.ready:
		for i in _criaturas.keys():
			_tirar_criatura(i)
		if _ceu_do_servidor:
			_ceu_do_servidor = false
			DayNight.force = -1.0
			if Weather.inst != null:
				Weather.inst.natural()
	# caiu a conexão: os convites estavam com quem hospeda, então o grupo acaba e se monta de novo
	if net_ready and not d.ready and player != null and player.grupo != "":
		player.grupo = ""
		Registro.add("aviso", "A conexão caiu e o grupo foi desfeito.")
	net_ready = d.ready
	for c in d.chat:
		chat_received.emit(str(c.n), str(c.text), str(c.k))
	_jogadores(d.players)
	for u in d.aliados:
		if remotes.has(u):
			remotes[u].aliados.receber(d.aliados[u])
	# convidado: espelha os monstros do anfitrião
	if d.world is Array:
		_dbg.mundo += 1
		for row in d.world:
			if row is Array and row.size() >= 7 and row[3] is String and row[4] is String:
				var m = monstro(int(Guarda.num(row[0], -1.0, 1.0e7, -1.0)))
				if m != null:
					m.apply_remote(row)
	# anfitrião: pedidos dos jogadores
	for item in d.inbox:
		_pedidos.tratar(item.from, item.e)
	for e in d.events:
		_evento(e)


func _jogadores(players: Dictionary) -> void:
	online_count = (0 if _srv else 1) + players.size() if net_ready else 1
	for id: String in players:
		var s: Dictionary = players[id]
		var r: RemotePlayer = remotes.get(id)
		if r == null:
			r = RemotePlayer.new()
			r.name = "Remoto_" + id
			r.uid = id
			r.position = Vector2(float(s.get("x", 0)), float(s.get("y", 0)))
			world.add_child(r)
			remotes[id] = r
			if admin != null:
				admin.entrou(id)
		r.apply_state(s)
	for id: String in remotes.keys():
		if not players.has(id):
			if admin != null:
				admin.saiu(id)
			remotes[id].queue_free()
			remotes.erase(id)
			_pedidos.esquecer(id)


# ------------------------------------------------------------ eventos para mim
func _evento(e: Dictionary) -> void:
	match str(e.get("t", "")):
		"sp":
			if str(e.get("from", "")) != uid and not _srv:
				_show_spell(remotes.get(str(e.get("from", ""))), e)
		"xp":
			_dbg.xp += 1
			_recompensa(e)
		"hit":
			_dbg.hit += 1
			player.take_damage(int(Guarda.num(e.get("n"), 0, 1.0e9)), str(e.get("src", "monstro")), int(Guarda.num(e.get("lv"), -1, 9999, -1)))
		"deb":
			player.apply_debuff(Guarda.codigo(e.get("k", ""), 20), Guarda.num(e.get("d"), 0, 60), Guarda.num(e.get("p"), 0, 1.0e8), str(e.get("src", "monstro")))
		"sdn":
			# monstros que bateram nas minhas invocações
			for par in e.get("l", []):
				var sm = Aliados.por_rid(player, int(par[0]))
				if sm != null:
					sm.take_damage(int(Guarda.num(par[1], 0, 1.0e9)), "monstro")
		"emp":
			player.empurrar(Vector2(Guarda.num(e.get("x"), -2000, 2000), Guarda.num(e.get("y"), -2000, 2000)), Guarda.num(e.get("d"), 0, 2, 0.3))
		"bao":
			# aviso no chão do chefe (só o desenho; o dano sai no anfitrião)
			if world != null and not _srv:
				BossPhases.avisos_rede(world, e)
		"ally":
			_dbg.aliado += 1
			player.receive_ally(e)
		"cri":
			_criatura_do_servidor(e)
		"crx":
			_tirar_criatura(int(Guarda.num(e.get("i"))))
		"rede":
			var ar = monstro(int(Guarda.num(e.get("i"), -1, 1.0e7, -1)))
			var qm = remotes.get(str(e.get("from", "")))
			if ar != null and qm != null and str(e.get("from", "")) != uid and not _srv:
				load("res://scripts/game/rede_captura.gd").lancar(qm, ar, bool(e.get("h")), false)
				if bool(e.get("h")):
					ar.enredar()
		"pinv":
			if GRUPO_PAINEL.inst:
				GRUPO_PAINEL.inst.receber(e)
		"pvp":
			player.golpe_pvp(Guarda.num(e.get("f"), 0, 0.3), Guarda.codigo(e.get("k", ""), 12), Guarda.num(e.get("d"), 0, 2), Guarda.nome(e.get("nome")))
		"troca":
			if PAINEL_TROCA.inst:
				PAINEL_TROCA.inst.receber(e)
		"leilao":
			if PAINEL_LEILAO.inst:
				PAINEL_LEILAO.inst.receber(e)
		"comuna":
			if PAINEL_CIDADE.inst and _net.confiavel():
				PAINEL_CIDADE.inst.receber(e)
		"adm":
			# presente, aviso ou ordem da administração: só vale vindo do servidor oficial
			if _net.confiavel():
				_da_administracao(e)
		"gm":
			if _net.confiavel():
				gm.receber(e)


func _recompensa(e: Dictionary) -> void:
	var m = monstro(int(Guarda.num(e.get("i"), -1, 1.0e7, -1)))
	var n := int(Guarda.num(e.get("n"), 0, 1.0e12))
	var g := int(Guarda.num(e.get("g"), 0, 1.0e9))
	if not _net.confiavel():
		# no mundo de outro jogador, a recompensa não passa do que o monstro vale
		if m == null:
			return
		n = mini(n, maxi(1, ceili(float(m.info.xp) * Rules.nivel_xp(m.level, player.level))))
		g = mini(g, int(m.info.gold[1]))
	if m != null:      # a queda própria deste monstro (posta no editor do mapa)
		player.saque_fixo = m.saque_fixo
		player.itens_fixo = m.itens_fixo
	player.gain_xp(n, g, str(e.get("src", "")), int(Guarda.num(e.get("k"), 1, 99, 1)), bool(e.get("r", true)))
	player.saque_fixo = null
	player.itens_fixo = null


## Clima ou hora mudados para todos pela equipe: ao sair do servidor, voltam ao normal.
var _ceu_do_servidor := false


func _da_administracao(e: Dictionary) -> void:
	match str(e.get("tipo", "")):
		"aviso":
			Aviso.mostrar(self, "Aviso do servidor", Guarda.texto(e.get("texto", ""), 200), 10.0)
		"reinicio":
			Aviso.contagem(self, "O servidor vai reiniciar", Guarda.texto(e.get("texto", ""), 200), int(Guarda.num(e.get("seg"), 0, 3600)))
		"evento_xp":
			var vezes := Guarda.num(e.get("vezes"), 1, 20, 1)
			Aviso.mostrar(self, "Evento de experiência" if vezes > 1.0 else "O evento acabou",
				"Todos ganham %s vezes a experiência por %d minutos." % [str(vezes).trim_suffix(".0"), int(Guarda.num(e.get("min"), 1, 100000, 1))] if vezes > 1.0 else "A experiência voltou ao normal.", 10.0)
		"clima":
			var est := int(Guarda.num(e.get("e"), -1, 40, -1))
			_ceu_do_servidor = true
			if Weather.inst != null and est >= 0 and est < Weather.NOMES.size():
				Weather.inst.forcar(est)
			elif Weather.inst != null:
				Weather.inst.natural()
		"hora":
			_ceu_do_servidor = true
			DayNight.force = Guarda.num(e.get("f"), -1.0, 0.999, -1.0)
		_:
			if PlayerIdentity.aplicar_acao(player, e):
				player.save()


## O servidor me tirou ou não me deixou entrar.
func _ao_ser_barrado(tipo: String, motivo: String, segundos: float) -> void:
	match tipo:
		"versao", "reinicio":
			Aviso.mostrar(self, "O servidor está sendo atualizado", motivo, minf(segundos, 14.0))
			get_tree().call_group("atualizador", "conferir_ja")
		"ban":
			get_tree().call_group("identidade", "conferir_ja")
			Aviso.mostrar(self, "Você saiu do servidor", motivo, 14.0)
		_:
			Aviso.mostrar(self, "Você saiu do servidor", motivo, 14.0)
	diag_log("fora do servidor (%s): %s" % [tipo, motivo])
