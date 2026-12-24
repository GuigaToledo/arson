extends RefCounted
## Quem hospeda o mundo: os pedidos dos jogadores (dano, efeitos, controles, magias, trocas, leilão).
## Os campos já chegam limpos (net_guarda.gd); aqui se confere se o pedido faz sentido no jogo: distância, força, ritmo e de
## quem é. O que passa do limite é cortado e anotado, sem castigo: uma internet que engasga também junta golpes.
## Sem class_name: quem usa faz preload.

const Guarda := preload("res://scripts/net/net_guarda.gd")
const Aranhas := preload("res://scripts/game/aranhas.gd")
const LONGE := 45.0                # quadrados entre quem bate (ou a invocação dele) e o monstro
const NECRO := ["medo", "erguido", "cego", "costelas"]
## Ajudas de um jogador a outro -> o valor que levam.
const AJUDAS := {"heal": "n", "renasc": "n", "hot": "d", "buff": "d", "rev": ""}

var rede                           # NetSync
var _contas := {}                  # uid -> {pedido: [créditos, ms]}
var _leilao = null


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
			if _ritmo(de, "pinv", 0.5, 4.0):
				var p := Guarda.codigo(e.get("to", ""), 16)
				rede.send_to(p, {"t": "pinv", "to": p, "from": de, "nome": quem.display_name, "grupo": Guarda.texto(e.get("grupo", ""), 24)})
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
	if _dist(quem, alvo) > (8.0 if k == "rev" else 35.0):
		return
	var vai := {"t": "ally", "k": k, "to": para, "de": str(quem.display_name).get_slice(" · ", 0)}
	match str(AJUDAS[k]):
		"n": vai["n"] = Guarda.num(e.get("n"), 0.0, Guarda.dano_max(quem.level))
		"d": vai["d"] = Guarda.num(e.get("d"), 0.0, 300.0)
	rede.send_to(para, vai)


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
