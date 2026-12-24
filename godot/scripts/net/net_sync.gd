class_name NetSync
extends Node

const BossPhases := preload("res://scripts/game/boss_phases.gd")
## Ponte entre o jogo e a rede (net_nativo.gd: PeerJS com WebRTC nativo).
## Envia o estado do jogador 10x/s e cria/atualiza/remove os outros jogadores.
## Monstros compartilhados: quem hospeda roda a inteligência dos monstros e envia o
## estado deles; os outros só espelham. Dano em monstro vai para o anfitrião; a
## experiência e o dano que os monstros causam voltam para cada jogador.
## Fora do navegador (editor, PC) o jogo roda offline.

signal chat_received(who: String, text: String)

const PAINEL_TROCA = preload("res://scripts/ui/trade_panel.gd")
const GRUPO_PAINEL = preload("res://scripts/ui/grupo_panel.gd")
const PAINEL_LEILAO = preload("res://scripts/ui/leilao_painel.gd")
const Grupo := preload("res://scripts/game/grupo.gd")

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
var player: Player
var world: Node2D
var remotes: Dictionary = {}
var _net = null
var _acc := 0.0
var _acc_mundo := 0.0
## Último estado enviado de cada monstro (idx -> [linha, ms]): parado só vai de novo a cada segundo.
var _enviado := {}
const LEMBRETE_MS := 1000
## Diagnóstico (?debug=1 no endereço): escreve no console do navegador a cada 5 s.
var debug := false
var _dbg_t := 0.0
var _dbg := {"mundo": 0, "dano_env": 0, "dano_rec": 0, "xp": 0, "hit": 0}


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
	var quer: bool = AppUpdate.no_pc() or args.has("--rede") or servidor()
	var NN = load("res://scripts/net/net_nativo.gd")
	if not quer or not NN.disponivel():
		status = "offline" if not quer else "offline (rede indisponível)"
		return
	_net = NN.new()
	_srv = servidor()
	_net.servidor = _srv
	for a in args:
		if str(a).begins_with("--sala="):
			_net.sala = str(a).split("=")[1]
	add_child(_net)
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


## Teste (--teste-congela): o anfitrião para de calcular os monstros depois de 20 s.
var _congela := false
## Sou o servidor dedicado (sem personagem).
var _srv := false
## Casa de leilões (só no servidor dedicado).
var _leilao = null


func say(text: String) -> void:
	if enabled:
		_net.say(text)
	else:
		chat_received.emit(player.display_name, text)


## Evento para o anfitrião (no anfitrião, cai na própria caixa de entrada).
func send(e: Dictionary) -> void:
	if enabled:
		_dbg.dano_env += 1
		_net.send(JSON.stringify(e))


## Anfitrião -> um jogador.
func send_to(to: String, e: Dictionary) -> void:
	if enabled:
		_net.sendTo(to, JSON.stringify(e))


func _monsters() -> Array:
	return get_tree().get_nodes_in_group("monsters")


## O navegador recusa mensagem de 16.300 bytes ou mais (e derruba o jogador). Com o mundo grande,
## o anfitrião manda só os monstros perto dos outros jogadores, os mais próximos primeiro.
const RAIO_REDE := 30.0
const LIMITE_MSG := 13000
var _quadro := 0


## Quem o chefe persegue: o convidado mostra a barra de vida dele só enquanto for ele.
func _mira(m) -> String:
	var quem = null if m.dead else m.jogador_alvo()
	return uid if quem != null and quem == player else (str(quem.uid) if quem is RemotePlayer else "")


func monstros_para_os_outros() -> Array:
	var gente: Array = []
	for r in get_tree().get_nodes_in_group("remote_players"):
		gente.append(Iso.to_grid(r.global_position))
	if gente.is_empty():
		return []
	var perto: Array = []
	var agora := Time.get_ticks_msec()
	for m in _monsters():
		var g := Iso.to_grid(m.global_position)
		var d := 1e9
		for p: Vector2 in gente:
			d = minf(d, g.distance_squared_to(p))
		if d < RAIO_REDE * RAIO_REDE:
			var linha := [m.idx, roundi(m.global_position.x), roundi(m.global_position.y), m.facing, m.anim,
				int(round(100.0 * m.hp / m.max_hp)), 1 if m.dead else 0]
			# só o que mudou (ou um lembrete por segundo): a mensagem fica bem menor
			var mira := _mira(m) if m.boss else ""
			var ult = _enviado.get(m.idx)
			if ult != null and ult[0] == linha and ult[2] == mira and agora - int(ult[1]) < LEMBRETE_MS:
				continue
			perto.append([d, linha, mira])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	# o que os jogadores ocupam na mensagem sai da cota dos monstros
	var cota := maxi(2500, LIMITE_MSG - 650 * (gente.size() + 1))
	_quadro += 1
	var out: Array = []
	var bytes := 0
	for it in perto:
		it[1].append(_quadro)  # contador: o convidado percebe se o anfitrião parou
		if it[2] != "":
			it[1].append(it[2])
		var n := JSON.stringify(it[1]).length() + 1
		if bytes + n > cota:
			break
		bytes += n
		out.append(it[1])
		_enviado[it[1][0]] = [it[1].slice(0, 7), agora, it[2]]
	return out


## Meu estado (20x/s) e, no anfitrião, os monstros perto dos outros (10x/s).
func _enviar_eu() -> void:
	var eq := {}
	var ids := player.equipment.to_ids()
	for k in ids:
		eq[str(k)] = ids[k]
	_net.setMe(JSON.stringify({
		"x": snappedf(player.global_position.x, 0.1), "y": snappedf(player.global_position.y, 0.1),
		"vx": snappedf(player.velocity.x, 1.0), "vy": snappedf(player.velocity.y, 1.0),
		"sh": player.shield_els if player.shield_hp > 0.0 else [], "shp": 1 if player.shield_prim and player.shield_hp > 0.0 else 0, "shf": snappedf(player.shield_hp / maxf(1.0, player.shield_max), 0.01) if player.shield_hp > 0.0 else 0.0,
		"f": player.facing, "a": Nuvem.na_rede(player) if not player.dead and Nuvem.na_rede(player) != "" else player.anim, "n": player.display_name, "eq": eq,
		"d": player.dead, "k": int(ceil(player.caido_t)) if player.caido_t > 0.0 else 0, "sf": Rules.is_safe(player.global_position), "l": player.level, "c": player.classe, "hp": int(round(player.hp * 100.0 / player.max_hp)), "mp": int(round(player.mp * 100.0 / maxf(1.0, player.max_mp))), "sm": player.summons_state(), "pt": player.grupo,
	}))
	if is_host and net_ready and _acc_mundo >= 0.1:
		_acc_mundo = 0.0
		if not _congela:
			_net.setWorld(JSON.stringify(monstros_para_os_outros()))


func _process(delta: float) -> void:
	if not enabled:
		return
	_acc += delta
	_acc_mundo += delta
	# o meu estado vai 20x/s (o anfitrião repassa na hora); os monstros seguem 10x/s
	if _acc >= 0.05:
		_acc = 0.0
		if _srv:
			if is_host and net_ready and _acc_mundo >= 0.1:
				_acc_mundo = 0.0
				_net.setWorld(JSON.stringify(monstros_para_os_outros()))
		else:
			_enviar_eu()
	if debug:
		_dbg_t += delta
		if _dbg_t >= 5.0:
			_dbg_t = 0.0
			var alive := 0
			for m in _monsters():
				if not m.dead:
					alive += 1
			var rinfo := []
			for rp in get_tree().get_nodes_in_group("remote_players"):
				rinfo.append("%s:%s:hp%d:inv%d" % [rp.display_name, rp.classe, rp.hp_pct, rp._sm_puppets.size()])
			print("ARSONDBG host=%s pronto=%s jogadores=%d monstros_vivos=%d %s outros=%s aliado=%d hot=%d janela=%s fps=%d" % [is_host, net_ready, online_count, alive, JSON.stringify(_dbg), rinfo, _dbg.get("aliado", 0), int(player.hot_t), get_window().size, Engine.get_frames_per_second()])
	var d = JSON.parse_string(str(_net.poll()))
	if typeof(d) != TYPE_DICTIONARY:
		return
	status = str(d.get("status", ""))
	is_host = bool(d.get("host", false))
	net_ready = bool(d.get("ready", false))
	# por enquanto todo mundo que entra no servidor fica no mesmo grupo (divide xp, ouro e saque)
	if net_ready and player != null and player.grupo != Grupo.TODOS:
		player.grupo = Grupo.TODOS
	uid = str(d.get("uid", ""))
	for c in d.get("chat", []):
		chat_received.emit(str(c.get("n", "?")), str(c.get("text", "")))
	var players: Dictionary = d.get("players", {})
	online_count = 1 + players.size() if net_ready else 1
	for id in players:
		var s: Dictionary = players[id]
		var r: RemotePlayer = remotes.get(id)
		if r == null:
			r = RemotePlayer.new()
			r.name = "Remoto_" + str(id)
			r.uid = str(id)
			r.position = Vector2(float(s.get("x", 0)), float(s.get("y", 0)))
			world.add_child(r)
			remotes[id] = r
		r.apply_state(s)
	for id in remotes.keys():
		if not players.has(id):
			remotes[id].queue_free()
			remotes.erase(id)
	# cliente: espelha os monstros do anfitrião
	var w = d.get("world")
	if w is Array:
		_dbg.mundo += 1
		var by_idx := {}
		for m in _monsters():
			by_idx[m.idx] = m
		for row in w:
			if row is Array and row.size() >= 7:
				var m = by_idx.get(int(row[0]))
				if m != null:
					m.apply_remote(row)
	# anfitrião: eventos dos jogadores (dano nos monstros)
	for item in d.get("inbox", []):
		var e = item.get("e")
		if not e is Dictionary:
			continue
		var from := str(item.get("from", ""))
		if str(e.get("t", "")) == "dmg":
			_dbg.dano_rec += 1
			var who: Node2D = player if from == uid else remotes.get(from)
			for m in _monsters():
				if m.idx == int(e.get("i", -1)):
					m.take_damage(clampi(int(e.get("n", 0)), 0, 99999), who, true)
					break
		elif str(e.get("t", "")) in ["cap", "solta"]:
			for m in _monsters():
				if m.idx == int(e.get("i", -1)):
					if str(e.t) == "cap":
						m.capturado(true)
					else:
						m.escapou(true)
					break
		elif str(e.get("t", "")) == "ally":
			# magia de Luz de um jogador para outro: o anfitrião repassa
			send_to(str(e.get("to", "")), e)
		elif str(e.get("t", "")) == "pinv":
			# convite de grupo: o anfitrião carimba quem mandou e repassa
			e["from"] = from
			if str(e.get("to", "")) == uid:
				if GRUPO_PAINEL.inst:
					GRUPO_PAINEL.inst.receber(e)
			else:
				send_to(str(e.get("to", "")), e)
		elif str(e.get("t", "")) == "troca":
			# troca: o anfitrião carimba quem mandou e repassa (também entre dois convidados)
			e["from"] = from
			var destino := str(e.get("to", ""))
			if destino != "":
				send_to(destino, e)
		elif str(e.get("t", "")) == "leilao":
			# leilão: só o servidor dedicado guarda anúncios; com outro jogador de anfitrião, fica indisponível
			var resp: Dictionary
			if servidor():
				if _leilao == null:
					_leilao = load("res://scripts/net/leilao_casa.gd").new()
					_leilao.carregar()
				resp = _leilao.processar(str(e.get("dono", "")), str(e.get("nome", "")), e)
			else:
				resp = {"t": "leilao", "op": "indisp", "r": int(e.get("r", 0)), "ok": false, "msg": "O leilão só funciona quando o servidor do jogo está ligado."}
			if from == uid:
				if PAINEL_LEILAO.inst:
					PAINEL_LEILAO.inst.receber(resp)
			else:
				send_to(from, resp)
		elif str(e.get("t", "")) == "sp":
			# magia lançada: o anfitrião mostra (se não foi ele) e repassa a todos os outros
			e["from"] = from
			if from != uid:
				_show_spell(remotes.get(from), e)
			for rid in remotes:
				if str(rid) != from:
					send_to(str(rid), e)
		elif str(e.get("t", "")) == "fx":
			var who2: Node2D = player if from == uid else remotes.get(from)
			for m in _monsters():
				if m.idx == int(e.get("i", -1)):
					if str(e.get("el", "")) in ["medo", "erguido", "cego", "costelas"]:
						m.efeito_necro(str(e.el), clampf(float(e.get("p", 0)), 0.0, 9.0), who2, true)
						break
					m.apply_effect(str(e.get("el", "")), clampf(float(e.get("p", 0)), 0, 9999), who2, bool(e.get("h", false)), true, clampf(float(e.get("k", 1.0)), 0.0, 1.0))
					break
	# eventos para mim (experiência, dano dos monstros)
	for e in d.get("events", []):
		if not e is Dictionary:
			continue
		match str(e.get("t", "")):
			"sp":
				if str(e.get("from", "")) != uid:
					_show_spell(remotes.get(str(e.get("from", ""))), e)
			"xp":
				_dbg.xp += 1
				player.gain_xp(int(e.get("n", 0)), int(e.get("g", 0)), str(e.get("src", "")), int(e.get("k", 1)), bool(e.get("r", true)))
			"pinv":
				if GRUPO_PAINEL.inst:
					GRUPO_PAINEL.inst.receber(e)
			"hit":
				_dbg.hit += 1
				player.take_damage(int(e.get("n", 0)), str(e.get("src", "monstro")), int(e.get("lv", -1)))
			"emp":
				player.empurrar(Vector2(float(e.get("x", 0)), float(e.get("y", 0))), float(e.get("d", 0.3)))
			"bao":
				# aviso no chão do chefe (só o desenho; o dano sai no anfitrião)
				if world != null:
					BossPhases.avisos_rede(world, e)
			"ally":
				_dbg["aliado"] = int(_dbg.get("aliado", 0)) + 1
				player.receive_ally(e)
			"troca":
				if PAINEL_TROCA.inst:
					PAINEL_TROCA.inst.receber(e)
			"leilao":
				if PAINEL_LEILAO.inst:
					PAINEL_LEILAO.inst.receber(e)


const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const NecroGolpes := preload("res://scripts/game/necro_golpes.gd")


## Desenha a magia que outro jogador lançou (só o visual: o dano é do anfitrião).
func _show_spell(caster, e: Dictionary) -> void:
	# a magia de outro jogador só faz a SUA tela tremer se você a estiver vendo
	SpellArt.sem_tremor = caster != null and is_instance_valid(caster) and player != null and not player.view_world_rect().grow(160.0).has_point(caster.global_position)
	_show_spell_inner(caster, e)
	SpellArt.sem_tremor = false


func _show_spell_inner(caster, e: Dictionary) -> void:
	if caster == null or not is_instance_valid(caster) or world == null:
		return
	var sp := Spells.get_spell(str(e.get("id", "")), str(e.get("c", "")))
	if sp.is_empty():
		return
	sp = Variantes.aplicar(sp, str(e.get("v", "")))
	if sp.has("radius") and e.has("rm"):
		sp.radius = float(sp.radius) * clampf(float(e.rm), 0.3, 3.0)
	var parent: Node = world
	var pos: Vector2 = caster.global_position
	var els: Array = sp.els
	var aim := Vector2(float(e.get("ax", pos.x)), float(e.get("ay", pos.y)))
	if caster.has_method("play_action"):
		caster.play_action("cast", 0.45)
	SpellArt.boost = clampi(int(e.get("up", 0)), 0, 4)
	Player.conjurar_fx(parent, pos, str(e.get("id", "")), int(sp.get("tier", 1)), els)
	match str(sp.type):
		_ when NecroGolpes.COM_GOLPE.has(str(e.get("id", ""))):
			if caster is Node2D:
				NecroGolpes.mostrar(parent, caster, e, sp, get_tree().get_nodes_in_group("monsters"))
		"single" when str(e.get("id", "")) == "natureza:1":
			if caster is Node2D:
				preload("res://scripts/world/natureza_fx.gd").invocar_planta(caster, 0.0, float(sp.range), false)
		"single" when str(e.get("id", "")) == "terra:1":
			var ti2 := int(e.get("ti", -1))
			for m in _monsters():
				if m.idx == ti2:
					preload("res://scripts/world/terra_fx.gd").pedrada(parent, m, pos)
					break
		"single", "chain":
			var tgt: Node2D = null
			var ti := int(e.get("ti", -1))
			for m in _monsters():
				if m.idx == ti:
					tgt = m
					break
			var temp := false
			if tgt == null:
				tgt = Node2D.new()
				tgt.global_position = aim
				parent.add_child(tgt)
				temp = true
			var big: bool = sp.get("big", false)
			var pel: String = els[els.size() - 1] if big else els[0]
			var alvo := tgt
			if caster.has_method("staff_tip"):
				caster.facing = Iso.dir_from_vector(tgt.global_position - pos)
				pos = caster.staff_tip()
			SpellArt.projectile(parent, pos, tgt, pel, big, els, func():
				if is_instance_valid(alvo):
					for el in els:
						SpellArt.impact(parent, alvo.global_position, el, big)
					ElemZone.atingir(parent, alvo.global_position, 1.2 if big else 0.9, els, 0.0, null)
					if big and els.size() > 1 and str(els[0]) == "vento":
						preload("res://scripts/world/tempestade_fx.gd").corrente_vista(parent, alvo, float(Spells.get_spell("raio:1", "").get("range", 8.0)) * 2.0 / 3.0))
			if temp:
				get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(alvo): alvo.queue_free())
		"cc":
			if str(e.get("id", "")) == "terra:2":
				preload("res://scripts/world/terra_fx.gd").caixao(parent, pos, aim, float(sp.radius))
			elif str(e.get("id", "")) == "fogo:2":
				preload("res://scripts/world/fogo_fx.gd").marca(parent, pos, aim, [])
			else:
				for el in els:
					SpellArt.cc(parent, aim, float(sp.radius), el)
			ElemZone.atingir(parent, aim, float(sp.radius), els, 0.0, null)
		"cone", "line":
			var sd := Vector2(float(e.get("dx", 1.0)), float(e.get("dy", 0.0)))
			if str(sp.type) == "cone":
				SpellArt.cone(parent, pos, sd, float(sp.range) * 64.0, float(sp.ang), els[0])
			else:
				var gd := Vector2(float(e.get("gx", 1.0)), float(e.get("gy", 0.0)))
				SpellArt.line(parent, pos, Iso.to_screen(Iso.to_grid(pos) + gd * float(sp.range)), els[0])
			var dg := Vector2(float(e.get("gx", 1.0)), float(e.get("gy", 0.0)))
			for frac in ([0.55] if str(sp.type) == "cone" else [0.35, 0.8]):
				ElemZone.atingir(parent, Iso.to_screen(Iso.to_grid(pos) + dg * float(sp.range) * frac), 1.4 if str(sp.type) == "cone" else 1.0, els, 0.0, null)
		"area":
			SpellArt.area(parent, aim, float(sp.radius), els[0], func(): pass, els)
			ElemZone.atingir(parent, aim, float(sp.radius) * 0.85, els, 0.0, null)
		"heal":
			if els.has("sangue"):
				if caster is Node2D:
					preload("res://scripts/world/necro_fx.gd").gole(parent, caster)
			elif sp.has("ring"):
				preload("res://scripts/world/luz_fx.gd").circulo(parent, pos, float(sp.ring))
			else:
				preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"chainheal":
			preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"hot":
			preload("res://scripts/world/luz_fx.gd").cura(parent, pos)
		"buff":
			preload("res://scripts/world/luz_fx.gd").aura(parent, pos)
		"retorno":
			preload("res://scripts/world/luz_fx.gd").lotus(parent, pos)
		"immortal":
			preload("res://scripts/world/luz_fx.gd").ascensao(parent, pos)
	SpellArt.boost = 0
