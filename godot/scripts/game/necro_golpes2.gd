extends RefCounted
## Regras das magias do Necromancer dos níveis 40 a 68 (o desenho é de world/necro_magias2_fx.gd). Quem chama é necro_golpes.gd.
## Sem class_name: quem usa faz preload ou load.

const G := preload("res://scripts/game/necro_golpes.gd")
const Fx := preload("res://scripts/world/necro_magias2_fx.gd")
const MAX_ELOS := 6
const PARTE_COSTELAS := [0.36, 0.16, 0.16, 0.16, 0.16]
const PRENDE := 3.7
const PRENDE_CHEFE := 1.8
const CEGO_GOLPE := 2.0            # o primeiro golpe do jogador em cada cego
const PACTO_CUSTO := 0.15          # da vida máxima
const PASSO := 0.25                # quadrados entre as conferências do caminho dos corvos


static func _num(m) -> int:
	return int(m.get("idx")) if m.get("idx") != null else -1


## Até onde os corvos levam o jogador: param antes de parede, água ou beirada.
static func pouso(p, gd: Vector2, alcance: float) -> Vector2:
	var de := Iso.to_grid(p.global_position)
	var fim: Vector2 = p.global_position
	var d := PASSO
	while d <= alcance + 0.001:
		var onde := Iso.to_screen(de + gd * d)
		if (Actor.walkable.is_valid() and not Actor.walkable.call(onde)) or Actor.dentro_do_mapa(onde) != onde:
			break
		fim = onde
		d += PASSO
	return fim


static func _centro(p, s: Dictionary, aim: Vector2) -> Vector2:
	var de := Iso.to_grid(p.global_position)
	return Iso.to_screen(de + (Iso.to_grid(aim) - de).limit_length(float(s.range)))


static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var els: Array = s.els
	var pai: Node = p.get_parent()
	var vk := str(s.get("var", ""))
	match id:
		G.CORVOS:
			var gd: Vector2 = G._direcao(p, aim)
			var fim := pouso(p, gd, float(s.range))
			if Rules.gdist(p.global_position, fim) < 1.0:
				p._msg("Sem espaço para a revoada nessa direção", s.color)
				return false
			p.facing = Iso.dir_from_vector(fim - p.global_position)
			msg["ax"] = snappedf(fim.x, 0.1)
			msg["ay"] = snappedf(fim.y, 0.1)
			p.corvos = {"de": p.global_position, "ate": fim, "t": 0.0}
			p.target = null
			p._esq_imune = maxf(p._esq_imune, Fx.Corvos.CHEGA + 0.15)
			Fx.corvos(pai, p, fim, func(m, _v): G._bate(p, m, pw, els))
		G.CASULO:
			p.casulo_t = Fx.Casulo.QUEBRA
			p.target = null
			p.debuffs.clear()
			var raio := float(s.radius)
			p.set_meta("casulo", Fx.casulo(pai, p, raio, func(_m, _v):
				if not is_instance_valid(p) or p.dead:
					return
				for m2 in p._monsters():
					if Rules.gdist(p.global_position, m2.global_position) <= raio + 0.3:
						G._bate(p, m2, pw, els)))
		G.PRAGA, G.COSTELAS:
			var alvos: Array = G.alvos_unicos(p, s, aim, vk)
			if alvos.is_empty():
				return false
			msg["tis"] = []
			for i in alvos.size():
				msg["tis"].append(_num(alvos[i][0]))
				_no_alvo(p, id, alvos[i][0], pw * alvos[i][1], els, i)
		G.CORRENTES:
			var c := _centro(p, s, aim)
			var l: Array = p._monsters().filter(func(m): return Rules.gdist(c, m.global_position) <= float(s.radius) + 0.3)
			l.sort_custom(func(a, b): return c.distance_squared_to(a.global_position) < c.distance_squared_to(b.global_position))
			l = l.slice(0, MAX_ELOS)
			if l.is_empty():
				p._msg("Nenhum inimigo para acorrentar", s.color)
				return false
			var meio: Vector2 = l.reduce(func(v, m): return v + m.global_position, Vector2.ZERO) / l.size()
			msg["ax"] = snappedf(meio.x, 0.1)
			msg["ay"] = snappedf(meio.y, 0.1)
			msg["tis"] = l.map(_num)
			var guarda := []
			var cena = Fx.correntes(pai, p, meio, l, func(m, _v):
				G._bate(p, m, pw, els)
				if is_instance_valid(m) and not m.dead and not guarda.is_empty() and is_instance_valid(guarda[0]):
					m.set_meta("elo", guarda[0]))
			cena.set_meta("parte", 0.25 + 0.04 * (p.spell_up(id) - 1))
			guarda.append(cena)
		G.CRANIOS:
			var l: Array = p._monsters().filter(func(m): return Rules.gdist(p.global_position, m.global_position) <= float(s.range) + 0.5)
			if l.is_empty():
				p._msg("Nenhum alvo ao alcance")
				return false
			l.sort_custom(func(a, b): return p.global_position.distance_squared_to(a.global_position) < p.global_position.distance_squared_to(b.global_position))
			l = l.slice(0, Fx.Cranios.N)
			var raio := float(s.radius)
			var vezes := 3 if vk == "tripla" else 1
			var eco: bool = p.conjunto("cataclismo")
			msg["tis"] = l.map(_num)
			msg["ec"] = 1 if eco else 0
			p.facing = Iso.dir_from_vector(l[0].global_position - p.global_position)
			Fx.cranios(pai, p, l, raio, func(onde: Vector2, parte: float):
				if not is_instance_valid(p):
					return
				for v in vezes:
					for m2 in p._monsters():
						if Rules.gdist(onde, m2.global_position) <= raio + 0.3:
							G._bate(p, m2, pw * parte, els), eco)
		G.PACTO:
			var custo: float = p.max_hp * PACTO_CUSTO
			if p.hp <= custo + p.max_hp * 0.1:
				p._msg("Você está fraco demais para o pacto", s.color)
				return false
			p.hp -= custo
			CombatText.add(p.global_position + Vector2(0, -88), "-%d" % int(custo), Color(0.95, 0.2, 0.22))
			var dura := float(s.dur)
			p.pacto_t = dura
			p.pacto_x = 0.30 + 0.05 * (p.spell_up(id) - 1)
			load("res://scripts/game/papeis.gd").espalha(p, "pacto", p.pacto_x, dura)
			msg["du"] = dura
			if p.has_meta("pacto") and is_instance_valid(p.get_meta("pacto")):
				p.get_meta("pacto").queue_free()
			p.set_meta("pacto", Fx.pacto(pai, p, dura, func(): return G.exercito(p) if is_instance_valid(p) else []))
		G.CEGUEIRA:
			var c := _centro(p, s, aim)
			var dura: float = 5.0 + 0.5 * (p.spell_up(id) - 1)
			var ate := Time.get_ticks_msec() + int((Fx.Cegueira.FECHA + dura) * 1000.0)
			msg["ax"] = snappedf(c.x, 0.1)
			msg["ay"] = snappedf(c.y, 0.1)
			msg["du"] = dura
			Fx.cegueira(pai, p, c, float(s.radius), dura, func(m, vez):
				if vez == 0:
					G._bate(p, m, pw, els)
				if is_instance_valid(p) and is_instance_valid(m) and not m.dead:
					m.efeito_necro("cego", maxf(0.5, (ate - Time.get_ticks_msec()) / 1000.0), p)
					m.set_meta("cego_golpe", [CEGO_GOLPE, ate]))
	return true


static func _no_alvo(p, id: String, a: Node2D, pw: float, els: Array, vez: int) -> void:
	if id == G.PRAGA:
		Fx.praga(p.get_parent(), p, a, func(m, _v): G._bate(p, m, pw, els, 1.0 / Fx.Praga.MORDIDAS), 64 if vez == 0 else 36)
		return
	Fx.costelas(p.get_parent(), p, a, func(m, v: int):
		if v == 0 and is_instance_valid(p) and is_instance_valid(m) and not m.dead:
			m.efeito_necro("costelas", PRENDE_CHEFE if m.boss else PRENDE, p)
		G._bate(p, m, pw, els, PARTE_COSTELAS[v]),
		func(m): return not is_instance_valid(p) or not is_instance_valid(m) or load("res://scripts/game/necromante.gd").servo(p, m))


## Magia de outro jogador: só o desenho.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, s: Dictionary, monstros: Array) -> void:
	var id := str(e.get("id", ""))
	var onde := Vector2(float(e.get("ax", quem.global_position.x)), float(e.get("ay", quem.global_position.y)))
	var ids: Array = e.tis.slice(0, MAX_ELOS) if e.get("tis") is Array else []
	var alvos := []
	for i in ids:
		for m in monstros:
			if m.idx == int(i) and not m.dead:
				alvos.append(m)
				break
	var raio := float(s.get("radius", 2.0))
	match id:
		G.CORVOS: Fx.corvos(pai, quem, onde)
		G.CASULO: Fx.casulo(pai, quem, raio)
		G.PRAGA:
			for m in alvos.slice(0, 4):
				Fx.praga(pai, quem, m, Callable(), 40)
		G.COSTELAS:
			for m in alvos.slice(0, 4):
				Fx.costelas(pai, quem, m)
		G.CORRENTES:
			if not alvos.is_empty():
				Fx.correntes(pai, quem, onde, alvos)
		G.CRANIOS: Fx.cranios(pai, quem, alvos, raio, Callable(), int(e.get("ec", 0)) == 1)
		G.PACTO: Fx.pacto(pai, quem, clampf(float(e.get("du", 12.0)), 1.0, 20.0), func():
			var l = quem.get("_sm_puppets") if is_instance_valid(quem) else null
			return l if l is Array else [])
		G.CEGUEIRA: Fx.cegueira(pai, quem, onde, raio, clampf(float(e.get("du", 5.0)), 1.0, 10.0))


# ------------------------------------------------------------ automático
static func vale(p, id: String) -> bool:
	if p._action_time > 0.0 or not p._alive_foe():
		return false
	var dd: float = Rules.gdist(p.global_position, p.foe.global_position)
	match id:
		G.CASULO: return p.hp < p.max_hp * 0.45 and p.casulo_t <= 0.0 and p.immortal_t <= 0.0 and dd <= 4.0
		G.PACTO: return p.pacto_t <= 0.0 and p.hp > p.max_hp * 0.5 and dd <= 10.0
	return false


## O ataque automático não voa para cima dos inimigos nem gasta as correntes com um só.
static func vale_atacar(p, id: String, s: Dictionary) -> bool:
	match id:
		G.CORVOS: return false
		G.CORRENTES:
			if not p._alive_foe():
				return false
			var c: Vector2 = p.foe.global_position
			return p._monsters().filter(func(m): return Rules.gdist(c, m.global_position) <= float(s.radius)).size() >= 2
	return true
