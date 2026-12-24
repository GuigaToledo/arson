extends RefCounted
## Regras das magias do Necromancer dos níveis 100 a 120 (o desenho é de world/necro_magias4_fx.gd). Quem chama é necro_golpes.gd.
## Os bônus do grupo seguem o esquema de necro_golpes3.gd (`p.nbuf` e `p.nval`), somados em necro_estados.gd.
## Sem class_name: quem usa faz preload ou load.

const G := preload("res://scripts/game/necro_golpes.gd")
const G2 := preload("res://scripts/game/necro_golpes2.gd")
const G3 := preload("res://scripts/game/necro_golpes3.gd")
const E := preload("res://scripts/game/necro_estados.gd")
const Fx := preload("res://scripts/world/necro_magias4_fx.gd")
const PODRE_DURA := 10.0
const PODRE_MORDE := 0.12          # da força da magia, por segundo, em cada infectado
const GOLPES_COVA := 40.0          # golpes de esqueleto que somam a força inteira
const BANQUETE_CADA := 0.06        # de dano para o grupo, por corpo devorado
const BANQUETE_MAX := 0.60
const CEIFA_VIDA := 0.25           # abaixo disto a foice mata (chefe: golpe em dobro)


static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var els: Array = s.els
	var pai: Node = p.get_parent()
	var grupo := func(): return G.exercito(p) if is_instance_valid(p) else []
	match id:
		G.PODRIDAO:
			var alvos: Array = G.alvos_unicos(p, s, aim, "")
			if alvos.is_empty():
				return false
			msg["tis"] = [G2._num(alvos[0][0])]
			Fx.podridao(pai, p, alvos[0][0], PODRE_DURA, func(m, _v): G._bate(p, m, pw, els, PODRE_MORDE), func(m):
				if is_instance_valid(m) and is_instance_valid(p):
					m.set_meta("podre", [Time.get_ticks_msec() + int(PODRE_DURA * 1000.0), E.PODRE_ABRE + 0.03 * G3.up(p, id)])
					G._bate(p, m, pw, els, 0.3))
		G.CEMITERIO:
			var c: Vector2 = G2._centro(p, s, aim)
			var dura := float(s.dur)
			msg["ax"] = snappedf(c.x, 0.1)
			msg["ay"] = snappedf(c.y, 0.1)
			msg["du"] = dura
			Fx.cemiterio(pai, p, c, float(s.radius), dura, func(m, _v): G._bate(p, m, pw, els, 1.0 / GOLPES_COVA * 2.0))
		G.BANQUETE:
			var l: Array = G.corpos(p)
			if l.is_empty():
				p._msg("Nenhum corpo à vista para devorar", s.color)
				return false
			var lista := []
			msg["cs"] = []
			for m in l:
				lista.append(G.corpo(m))
				msg["cs"].append([snappedf(m.global_position.x, 0.1), snappedf(m.global_position.y, 0.1), int(m.idx)])
			var dura := float(s.dur)
			var x: float = minf(BANQUETE_MAX, 0.15 + l.size() * (BANQUETE_CADA + 0.005 * G3.up(p, id)))
			msg["du"] = dura
			G3._troca(p, "banquete", Fx.banquete(pai, p, lista, dura + 0.7, grupo, func():
				if not is_instance_valid(p) or p.dead:
					return
				G3.liga(p, "banquete", dura, x)
				p._heal(p.max_hp)
				for a in G.exercito(p):
					a.heal(a.max_hp)))
		G.CEIFA:
			Fx.ceifa(pai, p, float(s.radius), func(m, _v): _ceifar(p, m, pw, els))
		G.PROCISSAO:
			var alvo: Vector2 = p.foe.global_position if p._alive_foe() and Rules.gdist(p.global_position, p.foe.global_position) <= float(s.range) + 0.5 else G2._centro(p, s, aim)
			var v: Vector2 = alvo - p.global_position
			var d: int = Fx.Cena.rumo(Vector2(v.x, -v.y)) if v.length() > 4.0 else maxi(0, Iso.DIRS.find(p.facing))
			p.facing = Iso.DIRS[d]
			msg["ax"] = snappedf(alvo.x, 0.1)
			msg["ay"] = snappedf(alvo.y, 0.1)
			msg["di"] = d
			Fx.procissao(pai, p, alvo, d, func(m, _v):
				if G._bate(p, m, pw, els) > 0 and is_instance_valid(m) and not m.dead:
					m.efeito_necro("erguido", 0.9, p))
		G.NOITE:
			var dura := float(s.dur) + 1.0 * G3.up(p, id)
			G3.liga(p, "noite", dura, 1.0)
			msg["du"] = dura
			G3._troca(p, "noite", Fx.noite(pai, p, dura, grupo))
	return true


## A foice acaba com quem já está no fim; em chefe, dói o dobro.
static func _ceifar(p, m, pw: float, els: Array) -> void:
	if not is_instance_valid(p) or not is_instance_valid(m) or m.dead:
		return
	var fraco: bool = m.hp <= m.max_hp * CEIFA_VIDA and not m.info.get("dummy", false)
	G._bate(p, m, pw * (2.0 if fraco and m.boss else 1.0), els, 0.5)
	if is_instance_valid(m) and not m.dead and not m.boss and not m.info.get("dummy", false) and m.hp <= m.max_hp * CEIFA_VIDA:
		E.bruto(m, int(m.hp) + 1, p)


## Quando escurece, quem tem a Noite Eterna a recebe de graça até o amanhecer. Chamado uma vez por segundo.
static func anoitece(p) -> void:
	if p.dead or not DayNight.is_night_now() or not p.spell_unlocked(G.NOITE):
		if p.has_meta("noite_natural"):
			p.remove_meta("noite_natural")
		return
	if not p.has_meta("noite_natural"):
		p.set_meta("noite_natural", true)
		p._msg("A noite é sua: o grupo bate em dobro até o amanhecer", Color(0.62, 0.35, 1.0))
	G3.liga(p, "noite", 2.5, 1.0)
	var cena = p.get_meta("noite") if p.has_meta("noite") else null
	if is_instance_valid(cena) and not cena.is_queued_for_deletion():
		cena.segue(2.5)
	else:
		p.set_meta("noite", Fx.noite(p.get_parent(), p, 2.5, func(): return G.exercito(p) if is_instance_valid(p) else [], true))


## Magia de outro jogador: só o desenho.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, s: Dictionary, monstros: Array) -> void:
	var id := str(e.get("id", ""))
	var onde := Vector2(float(e.get("ax", quem.global_position.x)), float(e.get("ay", quem.global_position.y)))
	var raio := float(s.get("radius", 3.0))
	var dura := clampf(float(e.get("du", s.get("dur", 8.0))), 1.0, 60.0)
	var grupo := func():
		var l = quem.get("_sm_puppets") if is_instance_valid(quem) else null
		return l if l is Array else []
	match id:
		G.PODRIDAO:
			var ids: Array = e.tis.slice(0, 1) if e.get("tis") is Array else []
			for m in monstros:
				if not m.dead and ids.any(func(i): return int(i) == m.idx):
					Fx.podridao(pai, quem, m, PODRE_DURA)
		G.CEMITERIO: Fx.cemiterio(pai, quem, onde, raio, dura)
		G.BANQUETE: Fx.banquete(pai, quem, G.corpos_da_rede(e, monstros), dura, grupo)
		G.CEIFA: Fx.ceifa(pai, quem, raio)
		G.PROCISSAO: Fx.procissao(pai, quem, onde, posmod(int(e.get("di", 0)), 8))
		G.NOITE: Fx.noite(pai, quem, dura, grupo)


# ------------------------------------------------------------ automático
static func vale(p, id: String) -> bool:
	if p._action_time > 0.0 or not p._alive_foe() or Rules.gdist(p.global_position, p.foe.global_position) > 10.0:
		return false
	match id:
		G.NOITE: return float(p.nbuf.get("noite", 0.0)) <= 0.0
		G.BANQUETE:
			var n: int = G.corpos(p).size()
			return float(p.nbuf.get("banquete", 0.0)) <= 0.0 and (n >= 3 or (n >= 1 and (p.hp < p.max_hp * 0.5 or p.foe.boss)))
	return false


static func vale_atacar(p, id: String, _s: Dictionary) -> bool:
	if id == G.PODRIDAO:
		return p._alive_foe() and not E.podre(p.foe)
	return true
