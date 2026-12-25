extends RefCounted
## Regras das primordiais do Necromancer (o desenho é de world/necro_prim_fx.gd): Lua de Sangue, Exército Infinito, Avatar da Morte,
## Coração do Abismo, Eclipse, Julgamento das Almas, Fusão Profana (o corpo é game/colosso.gd) e Trono do Rei Morto. São "prim:", mas passam por necro_golpes.gd como as outras magias dele: assim valem na rede e no
## automático. Os bônus do grupo ficam em `p.nbuf` e `p.nval` e são somados em necro_estados.gd. Sem class_name: use preload ou load.

const G := preload("res://scripts/game/necro_golpes.gd")
const G2 := preload("res://scripts/game/necro_golpes2.gd")
const G3 := preload("res://scripts/game/necro_golpes3.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_prim_fx.gd")
const Fx2 := preload("res://scripts/world/necro_prim2_fx.gd")
const LUA_X := 1.5                 # a mais, somado ao grupo
const COPIA := 0.30                # do golpe da invocação, batido de novo pela cópia
const AVATAR_X := 0.8
const AVATAR_CADA := 0.9           # segundos entre uma ceifada e outra
const CORACAO_CADA := 0.10         # de força para o grupo, por batida
const CORACAO_MAX := 1.2
const JULGA := [0.25, 1.0, 0.35, 0.30]      # da força: alma arrancada, alma que volta, vizinho da explosão, alma de um corpo
const LANCA_PARTE := 0.30          # da força da magia, por lança do Eclipse


static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var els: Array = s.els
	var pai: Node = p.get_parent()
	var up: int = G3.up(p, id)
	var dura := float(s.dur)
	var grupo := func(): return G.exercito(p) if is_instance_valid(p) else []
	msg["du"] = dura
	match id:
		G.LUA:
			G3.liga(p, "lua", dura, LUA_X + 0.1 * up)
			G3._troca(p, "lua", Fx.lua(pai, p, dura, grupo, func(m, _v): G._bate(p, m, pw, els)))
		G.EXERCITO:
			if G.exercito(p).is_empty():
				p._msg("Nenhuma invocação de pé para copiar", s.color)
				return false
			G3.liga(p, "exercito", dura, COPIA + 0.05 * up)
			G3._troca(p, "exercito", Fx.exercito(pai, p, dura, grupo, func(m, _v, n := 0):
				if is_instance_valid(p) and is_instance_valid(m) and not m.dead and n > 0:
					E.bruto(m, n, p)))
		G.AVATAR:
			G3.liga(p, "avatar", dura, AVATAR_X + 0.05 * up)
			p._heal(p.max_hp)
			G3._troca(p, "avatar", Fx.avatar(pai, p, dura, float(s.radius), AVATAR_CADA, func(m, _v): _ceifar(p, m, pw, els)))
		G.CORACAO:
			var c: Vector2 = G2._centro(p, s, aim)
			msg["ax"] = snappedf(c.x, 0.1)
			msg["ay"] = snappedf(c.y, 0.1)
			p.nval["coracao"] = 0.0
			G3._troca(p, "coracao", Fx.coracao(pai, p, c, float(s.radius), dura, grupo, func(m, _v): G._bate(p, m, pw, els), func():
				if is_instance_valid(p) and not p.dead:
					G3.liga(p, "coracao", 6.0, minf(CORACAO_MAX, float(p.nval.get("coracao", 0.0)) + CORACAO_CADA + 0.005 * up))
					p._heal(p.max_hp * 0.05)
					for a in G.exercito(p):
						a.heal(a.max_hp * 0.05)))
		G.ECLIPSE:
			G3.liga(p, "eclipse", dura, 0.0)
			G3._troca(p, "eclipse", Fx.eclipse(pai, p, dura, float(s.range), func(m, v): G._bate(p, m, pw, els, LANCA_PARTE * (1.0 if v == 0 else 0.4))))
		G.JULGAMENTO:
			var alc := float(s.radius)
			if not p._monsters().any(func(m): return Rules.gdist(p.global_position, m.global_position) <= alc):
				p._msg("Nenhuma alma viva por perto para julgar", s.color)
				return false
			var caidos: Array = G.corpos(p).map(func(m): return m.global_position)
			msg["cs"] = caidos.map(func(v): return [snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
			Fx2.julgamento(pai, p, alc, caidos, func(m, v): G._bate(p, m, pw, els, JULGA[v]))
		G.FUSAO:
			if p.has_meta("colosso") and is_instance_valid(p.get_meta("colosso")):
				return false
			var l: Array = G.exercito(p)
			if l.size() < 2:
				p._msg("Preciso de pelo menos duas invocações para fundir", s.color)
				return false
			var c := Vector2.ZERO
			for a in l:
				c += a.global_position / l.size()
			if Rules.gdist(c, p.global_position) > 7.0 or (Actor.walkable.is_valid() and not Actor.walkable.call(c)):
				c = p.global_position + Iso.dir_vector(p.facing) * 90.0
				if Actor.walkable.is_valid() and not Actor.walkable.call(c):
					c = p.global_position
			var de: Array = l.map(func(a): return a.global_position)
			var col = load("res://scripts/game/colosso.gd").criar(p, l, up, dura)
			if col == null:
				return false
			msg["ax"] = snappedf(c.x, 0.1)
			msg["ay"] = snappedf(c.y, 0.1)
			msg["cs"] = de.map(func(v): return [snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
			col.position = c
			Fx2.fusao(pai, p, c, de)
			pai.add_child(col)
			p.set_meta("colosso", col)
		G.TRONO:
			if p.voando:
				p._prim().pousar()      # desce da montaria e já se senta
			p.MontariaDe.descer(p, false)
			G3.liga(p, "trono", dura, E.TRONO_RITMO + 0.1 * up)
			p.target = null
			G3._troca(p, "trono", Fx2.trono(pai, p, dura, grupo))
	return true


## Andou: levanta do trono, que desaba.
static func levantar(p) -> void:
	p.nbuf.erase("trono")
	if p.has_meta("trono") and is_instance_valid(p.get_meta("trono")):
		p.get_meta("trono").acaba()


static func _lugares(e: Dictionary) -> Array:
	var l = e.get("cs", [])
	var out := []
	if l is Array:
		for v in l.slice(0, 40):
			if v is Array and v.size() >= 2:
				out.append(Vector2(float(v[0]), float(v[1])))
	return out


## A foice do Avatar: quem está no fim cai na hora; chefe no fim leva o dobro.
static func _ceifar(p, m, pw: float, els: Array) -> void:
	load("res://scripts/game/necro_golpes4.gd")._ceifar(p, m, pw, els)


## Magia de outro jogador: só o desenho.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, s: Dictionary, _monstros: Array) -> void:
	var onde := Vector2(float(e.get("ax", quem.global_position.x)), float(e.get("ay", quem.global_position.y)))
	var dura := clampf(float(e.get("du", s.get("dur", 8.0))), 1.0, 60.0)
	var grupo := func():
		var l = quem.get("_sm_puppets") if is_instance_valid(quem) else null
		return l if l is Array else []
	match str(e.get("id", "")):
		G.LUA: Fx.lua(pai, quem, dura, grupo)
		G.EXERCITO: Fx.exercito(pai, quem, dura, grupo)
		G.AVATAR: Fx.avatar(pai, quem, dura, float(s.radius), AVATAR_CADA)
		G.CORACAO: Fx.coracao(pai, quem, onde, float(s.radius), dura, grupo)
		G.ECLIPSE: Fx.eclipse(pai, quem, dura, float(s.range))
		G.JULGAMENTO: Fx2.julgamento(pai, quem, float(s.radius), _lugares(e))
		G.FUSAO: Fx2.fusao(pai, quem, onde, _lugares(e))
		G.TRONO: Fx2.trono(pai, quem, dura, grupo)


# ------------------------------------------------------------ automático
static func vale(p, id: String) -> bool:
	if not p._alive_foe() or Rules.gdist(p.global_position, p.foe.global_position) > 10.0:
		return false
	match id:
		G.LUA, G.ECLIPSE: return float(p.nbuf.get(id.get_slice(":", 1), 0.0)) <= 0.0
		G.EXERCITO: return float(p.nbuf.get("exercito", 0.0)) <= 0.0 and G.exercito(p).size() >= 2
		G.FUSAO: return G.exercito(p).size() >= 4
		G.TRONO: return not p.voando and float(p.nbuf.get("trono", 0.0)) <= 0.0 and G.exercito(p).size() >= 1 and p.foe.hp > p.foe.max_hp * 0.3
		G.AVATAR: return float(p.nbuf.get("avatar", 0.0)) <= 0.0 and (p.foe.boss or p.hp < p.max_hp * 0.6 or Rules.gdist(p.global_position, p.foe.global_position) < 3.5)
	return true
