extends RefCounted
## Regras das magias do Necromancer dos níveis 72 a 120 (o desenho é de world/necro_magias3_fx.gd). Quem chama é necro_golpes.gd.
## Os bônus do grupo ficam em `p.nbuf` (nome -> segundos que faltam) e `p.nval` (nome -> valor); quem os soma é necro_estados.gd.
## Sem class_name: quem usa faz preload ou load.

const G := preload("res://scripts/game/necro_golpes.gd")
const G2 := preload("res://scripts/game/necro_golpes2.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_magias3_fx.gd")
const HEMO_DURA := 8.0
const HEMO_GUARDA := 0.15          # do dano do grupo que vira sangue preso
const HEMO_RAIO := 2.4
const MARCA_DURA := 14.0
const MARCA_PULO := 7.0
const MURALHA_BATE := 0.5
const OLHO_BATE := 0.25
const OLHO_RAIO := 1.2
const MARE_CURA := 0.35            # da vida máxima
const FOME_MAX := 10
const FOME_CADA := 0.08            # de dano, por morte
const FOME_TAMANHO := 0.035


static func up(p, id: String) -> int:
	return p.spell_up(id) - 1

const Papeis := preload("res://scripts/game/papeis.gd")


## Liga um bônus do grupo e devolve quanto dura.
static func liga(p, nome: String, dura: float, valor: float) -> void:
	p.nbuf[nome] = maxf(dura, float(p.nbuf.get(nome, 0.0)))
	p.nval[nome] = valor
	if Papeis.BENS.has(nome):      # o bônus vale também para os jogadores do grupo; a cura, não
		Papeis.espalha(p, nome, 1.0 if nome == "noite" else valor, dura)


static func _troca(p, nome: String, cena) -> void:
	if p.has_meta(nome) and is_instance_valid(p.get_meta(nome)):
		p.get_meta(nome).queue_free()
	p.set_meta(nome, cena)


static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var els: Array = s.els
	var pai: Node = p.get_parent()
	var vk := str(s.get("var", ""))
	var grupo := func(): return G.exercito(p) if is_instance_valid(p) else []
	match id:
		G.MANTO:
			var dura := float(s.dur)
			liga(p, "manto", dura, 0.30 + 0.05 * up(p, id))
			msg["du"] = dura
			_troca(p, "manto", Fx.manto(pai, p, dura, grupo))
		G.HEMORRAGIA:
			var alvos: Array = G.alvos_unicos(p, s, aim, vk)
			if alvos.is_empty():
				return false
			msg["tis"] = alvos.map(func(a): return G2._num(a[0]))
			for a in alvos:
				_sangrar(p, a[0], pw * a[1], els)
		G.MARCA:
			var alvos: Array = G.alvos_unicos(p, s, aim, "")
			if alvos.is_empty():
				return false
			msg["tis"] = [G2._num(alvos[0][0])]
			_troca(p, "marca", Fx.marca(pai, p, alvos[0][0], MARCA_DURA, MARCA_PULO, func(m, vez):
				if vez == 0:
					G._bate(p, m, pw, els)
				if is_instance_valid(m) and not m.dead and is_instance_valid(p) and p.has_meta("marca"):
					m.set_meta("marca", p.get_meta("marca"))))
		G.MURALHA:
			var dura := float(s.dur)
			var raio := float(s.radius)
			p.nbuf["muralha"] = dura
			p.nval["muralha"] = raio
			msg["du"] = dura
			_troca(p, "muralha", Fx.muralha(pai, p, raio, dura, MURALHA_BATE, func(_m, _v):
				if not is_instance_valid(p) or p.dead:
					return
				for m2 in p._monsters():
					if absf(Rules.gdist(p.global_position, m2.global_position) - raio) <= 0.95:
						G._bate(p, m2, pw, els, MURALHA_BATE / dura * 2.0)))
		G.MARE:
			Fx.mare(pai, p, float(s.radius), func(m, _v): G._bate(p, m, pw, els), func():
				if is_instance_valid(p) and not p.dead:
					G._cura(p, p.max_hp * MARE_CURA, 0.0)
					for a in G.exercito(p):
						a.heal(a.max_hp * MARE_CURA))
		G.OLHO:
			var c: Vector2 = G2._centro(p, s, aim)
			var dura := float(s.dur)
			msg["ax"] = snappedf(c.x, 0.1)
			msg["ay"] = snappedf(c.y, 0.1)
			msg["du"] = dura
			var vezes := dura / OLHO_BATE
			Fx.olho(pai, p, c, float(s.radius), dura, OLHO_BATE, func(onde: Vector2):
				if not is_instance_valid(p):
					return
				for m2 in p._monsters():
					if Rules.gdist(onde, m2.global_position) <= OLHO_RAIO + 0.2:
						G._bate(p, m2, pw, els, 1.0 / vezes))
		G.FOME:
			var dura := float(s.dur)
			liga(p, "fome", dura, 0.0)
			p.nval["fome_n"] = 0
			msg["du"] = dura
			_troca(p, "fome", Fx.fome(pai, p, dura, grupo))
	return true


## O ferimento guarda parte de tudo o que o grupo bater nele e estoura no fim (ou quando o inimigo cai), ferindo quem está em volta.
static func _sangrar(p, a: Node2D, pw: float, els: Array) -> void:
	var cena = Fx.hemorragia(p.get_parent(), p, a, HEMO_DURA, func(m, vez):
		if vez == 0:
			G._bate(p, m, pw, els, 0.3)
			, func(onde: Vector2, guardado: float, m):
		if not is_instance_valid(p):
			return
		for m2 in p._monsters():
			if m2 == m or Rules.gdist(onde, m2.global_position) <= HEMO_RAIO + 0.2:
				G._bate(p, m2, pw, els, 0.7)
				if guardado >= 1.0:
					E.bruto(m2, int(guardado), p))
	if is_instance_valid(cena):
		cena.guarda = HEMO_GUARDA + 0.03 * up(p, G.HEMORRAGIA)
		a.set_meta("hemo", cena)


## Alguém morreu perto (chamado pelo monstro): a Fome das Trevas engole a alma.
static func morreu(p, m) -> void:
	if float(p.nbuf.get("fome", 0.0)) <= 0.0 or Rules.gdist(p.global_position, m.global_position) > 14.0:
		return
	var n := mini(FOME_MAX, int(p.nval.get("fome_n", 0)) + 1)
	p.nval["fome_n"] = n
	p.nval["fome"] = n * (FOME_CADA + 0.01 * up(p, G.FOME))
	p.nbuf["fome"] = maxf(float(p.nbuf.fome), 12.0)
	Papeis.espalha(p, "fome", float(p.nval.fome), 12.0)
	if p.has_meta("fome") and is_instance_valid(p.get_meta("fome")):
		p.get_meta("fome").devora(m.global_position, n, float(p.nbuf.fome))


## Magia de outro jogador: só o desenho.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, s: Dictionary, monstros: Array) -> void:
	var id := str(e.get("id", ""))
	var onde := Vector2(float(e.get("ax", quem.global_position.x)), float(e.get("ay", quem.global_position.y)))
	var ids: Array = e.tis.slice(0, 4) if e.get("tis") is Array else []
	var alvos := monstros.filter(func(m): return not m.dead and ids.any(func(i): return int(i) == m.idx))
	var raio := float(s.get("radius", 2.0))
	var dura := clampf(float(e.get("du", s.get("dur", 8.0))), 1.0, 60.0)
	var grupo := func():
		var l = quem.get("_sm_puppets") if is_instance_valid(quem) else null
		return l if l is Array else []
	match id:
		G.MANTO: Fx.manto(pai, quem, dura, grupo)
		G.HEMORRAGIA:
			for m in alvos:
				Fx.hemorragia(pai, quem, m, HEMO_DURA)
		G.MARCA:
			if not alvos.is_empty():
				Fx.marca(pai, quem, alvos[0], MARCA_DURA, MARCA_PULO)
		G.MURALHA: Fx.muralha(pai, quem, raio, dura, MURALHA_BATE)
		G.MARE: Fx.mare(pai, quem, raio)
		G.OLHO: Fx.olho(pai, quem, onde, raio, dura, OLHO_BATE)
		G.FOME: Fx.fome(pai, quem, dura, grupo)


# ------------------------------------------------------------ automático
## Magias de fortalecer, que o modo automático lança sozinho.
static func vale(p, id: String) -> bool:
	if p._action_time > 0.0 or not p._alive_foe():
		return false
	var dd: float = Rules.gdist(p.global_position, p.foe.global_position)
	match id:
		G.MANTO: return float(p.nbuf.get("manto", 0.0)) <= 0.0 and dd <= 10.0
		G.FOME: return float(p.nbuf.get("fome", 0.0)) <= 0.0 and dd <= 10.0
		G.MURALHA: return float(p.nbuf.get("muralha", 0.0)) <= 0.0 and dd <= float(p.magia_variada(id).get("radius", 2.4)) + 1.0
	return false


static func vale_atacar(p, id: String, _s: Dictionary) -> bool:
	match id:
		G.MARCA: return not (p.has_meta("marca") and is_instance_valid(p.get_meta("marca")) and p.get_meta("marca").viva()) and not G.exercito(p).is_empty()
		G.HEMORRAGIA: return p._alive_foe() and not p.foe.has_meta("hemo")
	return true
