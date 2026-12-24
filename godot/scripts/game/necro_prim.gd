extends RefCounted
## Regras das primordiais do Necromancer (o desenho é de world/necro_prim_fx.gd): Lua de Sangue, Exército Infinito, Avatar da Morte,
## Coração do Abismo e Eclipse. São "prim:", mas passam por necro_golpes.gd como as outras magias dele: assim valem na rede e no
## automático. Os bônus do grupo ficam em `p.nbuf` e `p.nval` e são somados em necro_estados.gd. Sem class_name: use preload ou load.

const G := preload("res://scripts/game/necro_golpes.gd")
const G2 := preload("res://scripts/game/necro_golpes2.gd")
const G3 := preload("res://scripts/game/necro_golpes3.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_prim_fx.gd")
const LUA_X := 1.5                 # a mais, somado ao grupo
const COPIA := 0.70                # do golpe da invocação, batido de novo pela cópia
const AVATAR_X := 0.8
const AVATAR_CADA := 0.9           # segundos entre uma ceifada e outra
const CORACAO_CADA := 0.10         # de força para o grupo, por batida
const CORACAO_MAX := 1.2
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
	return true


## A foice do Avatar: quem está no fim cai na hora; chefe no fim leva o dobro.
static func _ceifar(p, m, pw: float, els: Array) -> void:
	load("res://scripts/game/necro_golpes4.gd")._ceifar(p, m, pw * 2.0, els)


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


# ------------------------------------------------------------ automático
static func vale(p, id: String) -> bool:
	if not p._alive_foe() or Rules.gdist(p.global_position, p.foe.global_position) > 10.0:
		return false
	match id:
		G.LUA, G.ECLIPSE: return float(p.nbuf.get(id.get_slice(":", 1), 0.0)) <= 0.0
		G.EXERCITO: return float(p.nbuf.get("exercito", 0.0)) <= 0.0 and G.exercito(p).size() >= 2
		G.AVATAR: return float(p.nbuf.get("avatar", 0.0)) <= 0.0 and (p.foe.boss or p.hp < p.max_hp * 0.6 or Rules.gdist(p.global_position, p.foe.global_position) < 3.5)
	return true
