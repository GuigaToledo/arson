extends RefCounted
## O desenho das habilidades dos monstros, o mesmo quando um deles luta ao lado do jogador (dominado ou invocado).
## m é o Monster ou o aliado (scripts/gm/aliado.gd): os dois têm info, mtype e boss. Sem class_name: use preload.

const BossMagia := preload("res://scripts/game/boss_magia.gd")


## O que o monstro atira no ataque normal à distância.
static func tiro(m) -> String:
	var t: String = m.mtype
	if t.contains("arqueiro"):
		return "flecha"
	if t.contains("lanceiro"):
		return "lanca"
	if t.contains("korvo") or t == "bandido":
		return "faca"
	if t.contains("aranha") or t.contains("aracn"):
		return "teia"
	if t.contains("slime"):
		return "gosma"
	if t.contains("necro") or t.contains("lich") or t.contains("fantasma"):
		return "trevas"
	var el := str(m.info.get("el", ""))
	return el if el != "" else "trevas"


## Dreno: fio de vida saindo do alvo e entrando no monstro (gotas correndo pela corrente).
static func dreno(m, tgt: Node2D, col: Color) -> void:
	var me: Node2D = m
	SpellArt.fx(m.get_parent(), Vector2.ZERO, 0.7, func(n, k: float):
		if not is_instance_valid(tgt) or not is_instance_valid(me):
			return
		var p0: Vector2 = tgt.global_position + Vector2(0, -40)
		var p1: Vector2 = me.global_position + Vector2(0, -40)
		var nrm := (p1 - p0).orthogonal().normalized()
		var lp := PackedVector2Array()
		for i in 14:
			var f := i / 13.0
			lp.append(p0.lerp(p1, f) + nrm * sin(f * PI * 3.0 + n.t * 14.0) * 8.0 * sin(f * PI))
		ElemArt.ribbon(n, lp, 4.0, 2.0, Color(col, 0.35 * (1.0 - k)))
		ElemArt.ribbon(n, lp, 1.5, 0.8, Color(col.lightened(0.4), 0.8 * (1.0 - k)))
		for i in 6:
			var f := fmod(n.t * 1.8 + i / 6.0, 1.0)
			var q: Vector2 = lp[int(f * 13.0)]
			ElemArt.drop(n, q, (p1 - p0).normalized() * 300.0, 2.5, Color(col.lightened(0.2), 1.0 - k)))


## Urro/uivo: ar tremendo saindo da boca, poeira levantando, olhos acendendo.
static func urro(m, col: Color) -> void:
	var sc := float(m.info.scale)
	var at: Vector2 = m.global_position + Vector2(0, -60 * sc)
	SpellArt.fx(m.get_parent(), at, 0.8, func(n, k: float):
		for i in 5:
			var f := fmod(k * 1.6 + i * 0.2, 1.0)
			var r := (14.0 + f * 70.0) * sc
			ElemArt.arc(n, Vector2.ZERO, r, -0.9, 0.9, 16, Color(1, 1, 1, 0.35 * (1.0 - f)), 2.0)
			ElemArt.arc(n, Vector2.ZERO, r, PI - 0.9, PI + 0.9, 16, Color(1, 1, 1, 0.35 * (1.0 - f)), 2.0)
		ElemArt.star(n, Vector2(-5, 2) * sc, 4.0 * sc * (1.0 - k), Color(col, 1.0 - k))
		ElemArt.star(n, Vector2(5, 2) * sc, 4.0 * sc * (1.0 - k), Color(col, 1.0 - k)))
	SpellArt.cloud(m.get_parent(), m.global_position, 40.0 * sc, Color(0.55, 0.47, 0.38, 0.35), 6, 1.0)


## Tema visual da habilidade pelo nome/descrição (e elemento do monstro): fogo, gelo, raio,
## terra, trevas, gosma, teia, vento (urros), faca/flecha/lança (arremessos).
static func tema(m, s: Dictionary) -> String:
	var t := (str(s.get("nome", "")) + " " + str(s.get("desc", ""))).to_lower()
	for pair in [["chama|fogo|brasa|incandesc|flamej|magma|lava", "fogo"], ["gel|neve|congel|frio", "gelo"], ["raio|elétric|trov", "raio"],
			["teia|seda", "teia"], ["veneno|picada|ácido", "gosma"], ["gosma|geleia", "gosma"], ["morte|crânio|sombr|profan|necr|maldi|alma", "trevas"],
			["uivo|grito|rugido|fúria", "vento"], ["faca", "faca"], ["flecha", "flecha"], ["lança", "lanca"],
			["pedra|rocha|terra|terremoto|pisão|esmag|tremor|rúnic|pedregulho", "terra"], ["água|maré", "agua"]]:
		for w in str(pair[0]).split("|"):
			if t.contains(w):
				return str(pair[1])
	var el := str(m.info.get("el", ""))
	return el if el != "" else "terra"


## Explosão/onda da habilidade com a cara do tema (sem anel no chão).
static func estouro(m, at: Vector2, r_tiles: float, th: String) -> void:
	var par: Node = m.get_parent()
	if m.boss and BossMagia.tem(m.mtype):  # chefe: cada um com o seu desenho
		BossMagia.explodir(par, at, r_tiles, m.mtype)
		if r_tiles >= 1.5:
			SpellArt.shake(par, 4.0, 0.3)
		return
	match th:
		"gosma":
			SpellArt.splash(par, at, int(8 + r_tiles * 4), 60.0 * r_tiles, Color(0.45, 0.9, 0.35, 0.9), 12.0)
			SpellArt.cloud(par, at, 30.0 * r_tiles, Color(0.5, 0.85, 0.35, 0.3), 5, 1.0)
		"teia":
			SpellArt.fxn(par, at, 1.4, func(n, k: float):
				var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
				for i in 10:
					var ang := TAU * i / 10.0
					n.draw_line(Vector2.ZERO, Vector2(cos(ang), sin(ang) * 0.5) * 70.0 * r_tiles * minf(1.0, k * 4.0), Color(0.95, 0.95, 0.9, 0.7 * a), 1.2)
				for j in 4:
					ElemArt.arc(n, Vector2.ZERO, 16.0 * (j + 1) * r_tiles * minf(1.0, k * 4.0), 0, TAU, 20, Color(0.95, 0.95, 0.9, 0.5 * a), 1.0))
		"trevas":
			SpellArt.cloud(par, at, 40.0 * r_tiles, Color(0.25, 0.06, 0.32, 0.55), 9, 1.2, 30.0)
			SpellArt.fx(par, at, 0.9, func(n, k: float):
				for i in 8:
					var ang := TAU * i / 8.0 + k * 2.0
					ElemArt.ribbon(n, PackedVector2Array([Vector2.ZERO + Vector2(0, -10), Vector2(cos(ang), sin(ang) * 0.5) * 60.0 * r_tiles * k + Vector2(0, -30 * k)]), 3.0, 0.5, Color(0.7, 0.35, 1.0, 0.6 * (1.0 - k)), true))
		"faca", "flecha", "lanca":
			SpellArt.impact(par, at, "terra")
		_:
			if r_tiles >= 1.5:
				SpellArt.cc(par, at, r_tiles * 0.8, th)
			else:
				SpellArt.impact(par, at, th, r_tiles >= 1.0)
