extends RefCounted
## Quem hospeda o mundo: os pedidos dos jogadores (dano, efeitos, controles, magias, trocas, leilão).
## Os campos já chegam limpos (net_guarda.gd); aqui se confere se o pedido faz sentido no jogo: distância, força, ritmo e de
## quem é. O que passa do limite é cortado e anotado, sem castigo: uma internet que engasga também junta golpes.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const Grupo := preload("res://scripts/game/grupo.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const LONGE := 45.0                # quadrados entre quem bate (ou a invocação dele) e o monstro
const Papeis := preload("res://scripts/game/papeis.gd")
const NECRO := ["provocar", "medo", "erguido", "cego", "costelas"]
## Ajudas de um jogador a outro -> o valor que levam.
const AJUDAS := {"heal": "n", "renasc": "n", "hot": "d", "buff": "d", "rev": "", "bem": "bem", "limpa": "", "dor": "n"}
## Só o Druida cura os outros (game/papeis.gd).
const CURAS := ["heal", "renasc", "hot", "limpa"]

var rede                           # NetSync
var _contas := {}                  # uid -> {pedido: [créditos, ms]}
var _leilao = null
var _comuna = null


func _init(r) -> void:
	rede = r


## Ritmo de um tipo de pedido: `por_s` por segundo, com folga para `rajada` de uma vez.
func _ritmo(de: String, pedido: String, por_s: float, rajada: float, gasta := 1.0) -> bool:
	if de == rede.uid:
		return true
	if not _contas.has(de):
		_contas[de] = {}
	var agora := Time.get_ticks_msec()
	var q: Array = _contas[de].get(pedido, [rajada, agora])
	q[0] = minf(rajada, float(q[0]) + (agora - int(q[1])) / 1000.0 * por_s)
	q[1] = agora
	_contas[de][pedido] = q
	if float(q[0]) < gasta:
		return false
	q[0] = float(q[0]) - gasta
	return true


func esquecer(uid: String) -> void:
	_contas.erase(uid)


## Convite de grupo: c = convite, a = aceitou, r = recusou, x = expulsou. Só vale convidar para o grupo em que a pessoa está.
func _grupo(de: String, quem, e: Dictionary) -> void:
	var p := Guarda.codigo(e.get("to", ""), 16)
	var k := Guarda.codigo(e.get("k", "c"), 1)
	var g := Guarda.codigo(e.get("grupo", ""), 24)
	var alvo = rede.quem(p)
	if alvo == null or p == de or g == "" or g == Grupo.TODOS:
		return
	var da_casa := Grupo.vale(de, g)
	match k:
		"c", "":
			var ja: Array = [rede.player] + rede.remotes.values()
			if not da_casa or ja.filter(func(x): return x != null and is_instance_valid(x) and Grupo.grupo_de(x) == g).size() >= Grupo.MAXIMO:
				return
			Grupo.convidar(g, p)
			k = "c"
		"a", "r":
			if k == "a" and not da_casa:
				return
		"x":
			var uids: Array = ([rede.player] + rede.remotes.values()).filter(func(x): return x != null and is_instance_valid(x) and Grupo.grupo_de(x) == g).map(func(x): return Grupo.id_de(x))
			if not da_casa or Grupo.lider(g, uids) != de:
				return
			Grupo.tirar(g, p)
		_:
			return
	rede.send_to(p, {"t": "pinv", "to": p, "k": k, "from": de, "nome": quem.display_name, "grupo": g})


## Golpe entre jogadores: os dois com o PvP ligado, de grupos diferentes, perto e fora da cidade. O balde é conferido aqui também:
## um jogo adulterado não bate mais do que os outros.
func _pvp(de: String, quem, e: Dictionary) -> void:
	var p := Guarda.codigo(e.get("to", ""), 16)
	var alvo = rede.quem(p)
	if alvo == null or p == de or bool(alvo.dead) or bool(quem.dead) or not bool(quem.pvp) or not bool(alvo.pvp):
		return
	var g := Grupo.grupo_de(quem)
	if (g != "" and g == Grupo.grupo_de(alvo)) or _dist(quem, alvo) > 24.0 or Rules.is_safe(quem.global_position) or Rules.is_safe(alvo.global_position):
		return
	var f := Guarda.num(e.get("f"), 0.0, 0.23)
	var k := Guarda.codigo(e.get("k", ""), 12)
	if k != "" and (not ["atordoado", "preso", "lento"].has(k) or not _ritmo(de, "pvpk" + p, 0.15, 1.0)):
		k = ""
	if f > 0.0 and not _ritmo(de, "pvp", 0.08, 0.27, f):
		f = 0.0
	if f > 0.0 or k != "":
		rede.send_to(p, {"t": "pvp", "f": f, "k": k, "d": Guarda.num(e.get("d"), 0.0, 2.0), "nome": str(quem.display_name).get_slice(" · ", 0)})


func _dist(a, b) -> float:
	return Iso.to_grid(a.global_position).distance_to(Iso.to_grid(b.global_position))


func tratar(de: String, e: Dictionary) -> void:
	var quem = rede.quem(de)
	if quem == null:
		return
	match str(e.get("t", "")):
		"dmg":
			_dano(de, quem, e)
		"fx", "cc":
			_efeito(de, quem, e)
		"cap", "solta":
			var m = rede.monstro(int(e.get("i", -1)))
			if m != null and Aranhas.TIPOS.has(m.mtype) and _dist(quem, m) < 16.0 and _ritmo(de, "cap", 1.0, 4.0):
				if str(e.t) == "cap":
					m.capturado(true)
				else:
					m.escapou(true)
		"rede":
			# rede de captura: prende aqui e mostra a quem está perto
			var a = rede.monstro(int(e.get("i", -1)))
			if a != null and Aranhas.TIPOS.has(a.mtype) and _dist(quem, a) < 16.0 and _ritmo(de, "rede", 1.0, 3.0):
				if de != rede.uid:
					if a.rede_t > 0.0:
						return
					if not rede._srv:
						load("res://scripts/game/rede_captura.gd").lancar(quem, a, bool(e.get("h")), false)
					if bool(e.get("h")):
						a.enredar()
				rede._net.espalhar({"t": "ev2", "e": {"t": "rede", "i": a.idx, "h": bool(e.get("h")), "from": de}}, Iso.to_grid(quem.global_position), de)
		"cova":
			# o Necromancer abriu uma cova do cemitério e alguém levantou: só à noite, ali dentro, e no máximo 24 de pé
			var onde := Vector2(Guarda.num(e.get("x")), Guarda.num(e.get("y")))
			var Cem = load("res://scripts/world/cemiterio.gd")
			var Al = load("res://scripts/game/almas.gd")
			if Cem.dentro(Iso.to_grid(onde), 1.0) and Iso.to_grid(quem.global_position).distance_to(Iso.to_grid(onde)) < 6.0 and Al.noite() and _ritmo(de, "cova", 0.1, 3.0):
				if rede.world.get_children().filter(func(m): return m is Monster and m.idx > 300000 and m.idx < 400000 and not m.dead).size() < 24:
					Al.erguer(rede.world, onde, Monster.level_of(quem))
		"sp":
			if not _ritmo(de, "sp", 25.0, 60.0):
				return
			# magia lançada: mostra aqui (se não fui eu e há tela) e repassa a quem está perto
			e["from"] = de
			if de != rede.uid and not rede._srv:
				rede._show_spell(quem, e)
			rede._net.espalhar({"t": "ev2", "e": e}, Iso.to_grid(quem.global_position), de)
		"ally":
			_ajuda(de, quem, e)
		"pinv":
			if _ritmo(de, "pinv", 0.5, 6.0):
				_grupo(de, quem, e)
		"pvp":
			_pvp(de, quem, e)
		"troca":
			if str(e.get("to", "")) != "" and _ritmo(de, "troca", 15.0, 60.0):
				e["from"] = de
				if e.has("de"):
					e["de"] = quem.display_name.get_slice(" · ", 0)
				if rede.admin != null and str(e.get("k", "")) in ["fechar", "aplicar", "reverter"]:
					rede.admin.troca(de, e)
				rede.send_to(str(e.to), e)
		"leilao":
			rede.send_to(de, _no_leilao(de, quem, e))
		"comuna":
			var r := _na_comuna(de, quem, e)
			if not r.is_empty():
				rede.send_to(de, r)
		"gm":
			if rede.admin != null:
				rede.admin.do_jogador(de, e)


func _dano(de: String, quem, e: Dictionary) -> void:
	var m = rede.monstro(int(e.get("i", -1)))
	if m == null or m.dead:
		return
	var n := maxf(0.0, Guarda.num(e.get("n")))
	if de != rede.uid and not rede.da_equipe(de):
		var d := _dist(quem, m)
		if d > LONGE:
			if d > LONGE * 2.0:
				rede.suspeito(de, "bateu em %s a %d quadrados" % [m.display_name, int(d)])
			return
		var teto := Guarda.dano_max(quem.level)
		if n > teto:
			rede.suspeito(de, "golpe de %d no nível %d (o limite é %d)" % [int(n), quem.level, int(teto)])
			n = teto
		if not _ritmo(de, "dano", teto * 3.0, teto * 8.0, n):
			rede.suspeito(de, "dano por segundo acima do limite no nível %d" % quem.level)
			return
	m.take_damage(int(n), quem, true)


func _efeito(de: String, quem, e: Dictionary) -> void:
	var m = rede.monstro(int(e.get("i", -1)))
	if m == null or m.dead or _dist(quem, m) > LONGE:
		return
	if str(e.t) == "fx":
		var el := str(e.get("el", ""))
		if el in NECRO:
			m.efeito_necro(el, Guarda.num(e.get("p"), 0.0, 9.0), quem, true)
		else:
			m.apply_effect(el, Guarda.num(e.get("p"), 0.0, Guarda.dano_max(quem.level)), quem, bool(e.get("h", false)), true, Guarda.num(e.get("k", 1.0), 0.0, 1.0, 1.0))
		return
	var c := str(e.get("c", ""))
	if not m.CONTROLES.has(c):
		return
	var onde := Vector2(Guarda.num(e.get("x")), Guarda.num(e.get("y")))
	var v := Guarda.num(e.get("v"))
	match c:
		"mover":
			var longe: bool = Iso.to_grid(onde).distance_to(Iso.to_grid(m.global_position)) > 16.0
			if m.boss or longe or (Actor.walkable.is_valid() and not Actor.walkable.call(onde)) or not _ritmo(de, "mover", 0.5, 3.0):
				return
		"puxar":
			v = clampf(v, 0.0, 400.0)
		"frear":
			v = clampf(v, 0.03, 1.0)
		"caos":
			v = clampf(v, 0.0, 2.0)
		"assustar":
			if onde == Vector2.ZERO:
				onde = quem.global_position
	m.impor(c, Guarda.num(e.get("d"), 0.0, float(m.CONTROLES[c])), v, onde, true)


## Cura, bênção ou reanimação de um jogador em outro que está perto.
func _ajuda(de: String, quem, e: Dictionary) -> void:
	var k := str(e.get("k", ""))
	var para := Guarda.codigo(e.get("to", ""), 16)
	var alvo = rede.quem(para)
	if not AJUDAS.has(k) or alvo == null or alvo == quem or not _ritmo(de, "ally", 20.0, 80.0):
		return
	if (k in CURAS and not Papeis.do_druida(str(quem.classe))) or (k in ["bem", "dor"] and (str(quem.grupo) == "" or str(quem.grupo) != str(alvo.grupo))):
		return
	if _dist(quem, alvo) > (8.0 if k == "rev" else 35.0):
		return
	var vai := {"t": "ally", "k": k, "to": para, "de": str(quem.display_name).get_slice(" · ", 0)}
	match str(AJUDAS[k]):
		"n": vai["n"] = Guarda.num(e.get("n"), 0.0, Guarda.dano_max(quem.level))
		"d": vai["d"] = Guarda.num(e.get("d"), 0.0, 300.0)
		"bem":
			var q := str(e.get("q", ""))
			if not Papeis.BENS.has(q):
				return
			vai["q"] = q
			vai["x"] = Guarda.num(e.get("x"), 0.0, Papeis.BENS[q])
			vai["d"] = Guarda.num(e.get("d"), 0.0, 60.0)
	rede.send_to(para, vai)


## Correio, obras, guildas e arena (net/comuna.gd e net/eventos.gd): também só no servidor dedicado.
func _na_comuna(de: String, quem, e: Dictionary) -> Dictionary:
	var op := str(e.get("op", ""))
	var r := {"t": "comuna", "op": op, "r": int(Guarda.num(e.get("r"))), "ok": false}
	if not NetSync.servidor() or rede.admin == null:
		r["msg"] = "Isso só funciona com o servidor do jogo ligado."
		return r
	if not _ritmo(de, "comuna", 3.0, 12.0):
		r["msg"] = "Devagar: muitos pedidos seguidos."
		return r
	if op == "arena_vem":
		var g: Vector2 = rede.admin.eventos.entrar_arena(de)
		if g == Vector2.INF:
			r["msg"] = "A arena está cheia. Espere uma luta terminar."
			return r
		return {"t": "comuna", "op": "arena_vai", "x": g.x, "y": g.y}
	if op == "vila_ataque":
		rede.admin.eventos.atacar_vila(de)
		return {}
	if op == "arena_sai":
		rede.admin.eventos.sair_arena(de)
		return {}
	var nome := str(quem.display_name).get_slice(" · ", 0)
	if op == "arena":
		e = {"op": "arena", "r": e.get("r", 0)}      # a marca só vale contada pelo servidor
	r = _a_comuna().processar(nome, e)
	if r.ok and op in ["enviar", "pegar", "doar", "g_criar", "g_ouro"]:
		rede.admin.registrar("CIDADE %s %s %s" % [nome, op, str({"para": e.get("para", ""), "x": e.get("x", ""), "q": e.get("q", ""), "ouro": e.get("ouro", "")})])
	return r


func _a_comuna():
	if _comuna == null:
		_comuna = load("res://scripts/net/comuna.gd").new()
		_comuna.carregar()
		_comuna.online_fn = func() -> Dictionary:
			var d := {}
			for u in rede.remotes:
				var rp = rede.remotes[u]
				if is_instance_valid(rp) and not rp.invis:      # da equipe, invisível, não aparece
					var n := str(rp.display_name).get_slice(" · ", 0)
					d[n.strip_edges().to_lower()] = [n, int(rp.level)]
			return d
	return _comuna


func marca_da_arena(nome: String, ondas: int, nivel: int) -> void:
	_a_comuna().processar(nome, {"op": "arena", "ondas": ondas, "nivel": nivel})


## Só o servidor dedicado guarda anúncios. O dono de um anúncio é a instalação que o servidor de salas carimbou, não a que
## a mensagem diz: ninguém mexe no que é de outro.
func _no_leilao(de: String, quem, e: Dictionary) -> Dictionary:
	if not NetSync.servidor():
		return {"t": "leilao", "op": "indisp", "r": int(e.get("r", 0)), "ok": false, "msg": "O leilão só funciona quando o servidor do jogo está ligado."}
	if not _ritmo(de, "leilao", 4.0, 16.0):
		return {"t": "leilao", "op": str(e.get("op", "")), "r": int(e.get("r", 0)), "ok": false, "msg": "Devagar: muitos pedidos seguidos."}
	if _leilao == null:
		_leilao = load("res://scripts/net/leilao_casa.gd").new()
		_leilao.carregar()
	var dono := str(e.get("dono", ""))
	var inst: String = rede._net.instalacao_de(de)
	if inst != "":
		dono = inst.substr(0, 16) + ":" + dono.substr(dono.find(":") + 1)
	var r: Dictionary = _leilao.processar(dono, str(quem.display_name).get_slice(" · ", 0), e)
	if rede.admin != null and r.get("ok", false):
		rede.admin.leilao(de, e, r)
	return r
