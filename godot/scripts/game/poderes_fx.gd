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
	BossMagia.Golpes.dreno(tgt, m, col)


## Urro/uivo: ar tremendo saindo da boca, poeira levantando, olhos acendendo.
static func urro(m, col: Color) -> void:
	var sc := float(m.info.scale)
	BossMagia.Golpes.cena(m.get_parent(), m.global_position, 74.0 * sc, "urro", col, col.lightened(0.5), true, 1.0, Vector2(0, -64.0 * sc))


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
	if th in ["faca", "flecha", "lanca"]:
		SpellArt.impact(par, at, th)
	elif r_tiles >= 1.5 and not (th in ["gosma", "teia", "trevas"]):
		SpellArt.cc(par, at, r_tiles, th)
	elif r_tiles >= 1.0 or th in ["gosma", "teia", "trevas"]:
		BossMagia.Golpes.area(par, at, 84.0 * r_tiles, th, r_tiles < 1.5)
	else:
		SpellArt.impact(par, at, th)
