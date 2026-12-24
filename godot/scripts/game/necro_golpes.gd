extends RefCounted
## Regras das magias do Necromancer dos níveis 12 a 36 (o desenho é de world/necro_magias_fx.gd). O Escudo de Osso usa o
## caminho comum dos escudos; aqui estão as que têm golpe próprio. player_p3.cast_spell cuida de mana, recarga, variante e combo.
## Sem class_name: quem usa faz preload ou load.

const Fx := preload("res://scripts/world/necro_magias_fx.gd")
const ESCUDO := "necro:escudo"
const ESPINHOS := "necro:espinhos"
const GARRAS := "necro:garras"
const SANGRIA := "necro:sangria"
const MEDO := "necro:medo"
const LANCA := "necro:lanca"
const EXPLOSAO := "necro:explosao"
const TRANSFUSAO := "necro:transfusao"
# níveis 40 a 68: regras em necro_golpes2.gd
const CORVOS := "necro:corvos"
const CASULO := "necro:casulo"
const PRAGA := "necro:praga"
const CORRENTES := "necro:correntes"
const CRANIOS := "necro:cranios"
const PACTO := "necro:pacto"
const CEGUEIRA := "necro:cegueira"
const COSTELAS := "necro:costelas"
# níveis 72 a 120: regras em necro_golpes3.gd
const MANTO := "necro:manto"
const HEMORRAGIA := "necro:hemorragia"
const MARCA := "necro:marca"
const MURALHA := "necro:muralha"
const MARE := "necro:mare"
const OLHO := "necro:olho"
const FOME := "necro:fome"
const NOVAS := [MANTO, HEMORRAGIA, MARCA, MURALHA, MARE, OLHO, FOME]
# níveis 100 a 120: regras em necro_golpes4.gd
const PODRIDAO := "necro:podridao"
const CEMITERIO := "necro:cemiterio"
const BANQUETE := "necro:banquete"
const CEIFA := "necro:ceifa"
const PROCISSAO := "necro:procissao"
const NOITE := "necro:noite"
const NOVAS4 := [PODRIDAO, CEMITERIO, BANQUETE, CEIFA, PROCISSAO, NOITE]
# primordiais (277 a 386): regras em necro_prim.gd
const LUA := "prim:lua"
const EXERCITO := "prim:exercito"
const AVATAR := "prim:avatar"
const CORACAO := "prim:coracao"
const ECLIPSE := "prim:eclipse"
const JULGAMENTO := "prim:julgamento"
const DRAGAO := "prim:dragao"        # a montaria: quem voa é game/prim_ctl_p1.gd
const FUSAO := "prim:fusao"
const TRONO := "prim:trono"
const PRIMS := [LUA, EXERCITO, AVATAR, CORACAO, ECLIPSE, JULGAMENTO, FUSAO, TRONO]
const COM_GOLPE := [ESPINHOS, GARRAS, SANGRIA, MEDO, LANCA, EXPLOSAO, TRANSFUSAO, CORVOS, CASULO, PRAGA, CORRENTES, CRANIOS, PACTO, CEGUEIRA, COSTELAS,
	MANTO, HEMORRAGIA, MARCA, MURALHA, MARE, OLHO, FOME, PODRIDAO, CEMITERIO, BANQUETE, CEIFA, PROCISSAO, NOITE, LUA, EXERCITO, AVATAR, CORACAO, ECLIPSE,
	JULGAMENTO, FUSAO, TRONO]      # por extenso: o Godot 4.4 (o do instalador) não soma listas em constante
const MAX_CORPOS := 10
const PARTES_GARRAS := [0.28, 0.28, 0.44]
const CORTE := 0.25                # Sangria: parte do dano no corte; o resto sai em 6 pulsos
const SANGRIA_CURA := 0.40         # do dano de cada pulso
const LANCA_CURA := 0.20           # do dano de cada acerto, nos primeiros 5
const TRANSFUSAO_CUSTO := 0.30     # da vida máxima
const PULSOS := 3


## `parte` = fração da magia neste golpe: a defesa se divide junto, senão as de vários golpes não ferem quem é resistente.
static func _bate(p, m, pw: float, els: Array, parte := 1.0) -> int:
	if not is_instance_valid(p) or not is_instance_valid(m) or m.dead:
		return 0
	var n := Rules.roll(pw * parte, float(m.info.def) * parte)
	m.take_damage(n, p, false, els)
	return n


static func _cura(p, v: float, espera: float) -> void:
	if v < 1.0 or not is_instance_valid(p) or not p.is_inside_tree():
		return
	p.get_tree().create_timer(espera).timeout.connect(func():
		if is_instance_valid(p) and not p.dead:
			p._heal(v))


static func _alvo(p, s: Dictionary, aim: Vector2) -> Node2D:
	var alc := float(s.range)
	if p._alive_foe() and Rules.gdist(p.global_position, p.foe.global_position) <= alc + 0.5:
		return p.foe
	var t: Node2D = p._nearest_to(aim, 3.0, {})
	if t == null or Rules.gdist(p.global_position, t.global_position) > alc + 0.5:
		t = p._nearest_to(p.global_position, alc, {})
	return t


## Quem uma magia de alvo único acerta: [[monstro, parte do dano]]. Vazio (com aviso) se não há ninguém ao alcance.
static func alvos_unicos(p, s: Dictionary, aim: Vector2, vk: String) -> Array:
	var t := _alvo(p, s, aim)
	if t == null:
		p._msg("Nenhum alvo ao alcance")
		return []
	if not p._alive_foe():
		p.foe = t
	p.facing = Iso.dir_from_vector(t.global_position - p.global_position)
	var alvos := [[t, 1.0]]
	var vistos := {t: true}
	if vk == "dupla":
		var outro: Node2D = p._nearest_to(t.global_position, 5.0, vistos)
		if outro != null and Rules.gdist(p.global_position, outro.global_position) <= float(s.range) + 1.5:
			alvos.append([outro, 1.0])
			vistos[outro] = true
	if p.conjunto("arcanista"):      # ricocheteia em até dois inimigos próximos, com metade do dano
		for i in 2:
			var prox: Node2D = p._nearest_to(t.global_position, 4.0, vistos)
			if prox == null:
				break
			vistos[prox] = true
			alvos.append([prox, 0.5])
	return alvos


static func _direcao(p, aim: Vector2) -> Vector2:
	var gd := Iso.to_grid(aim) - Iso.to_grid(p.global_position)
	if gd.length() < 0.01:
		gd = Iso.to_grid(p.global_position + Iso.dir_vector(p.facing)) - Iso.to_grid(p.global_position)
	return gd.normalized()


## Corpos à vista que podem explodir, do mais perto ao mais longe.
static func corpos(p) -> Array:
	var vr: Rect2 = p.view_world_rect()
	var l: Array = p.get_tree().get_nodes_in_group("monsters").filter(func(m):
		return m is Monster and m.dead and m.visible and m.nocaute_t <= 0.0 and not m.has_meta("levantado") and vr.has_point(m.global_position))
	l.sort_custom(func(a, b): return p.global_position.distance_squared_to(a.global_position) < p.global_position.distance_squared_to(b.global_position))
	return l.slice(0, MAX_CORPOS)


## Tudo que luta pelo jogador: Chamado do Abismo, mortos levantados, almas do Ceifador e o chefe possuído.
static func exercito(p) -> Array:
	return p.get_tree().get_nodes_in_group("summons").filter(func(a):
		if not is_instance_valid(a) or a.dead or not a is Summon:
			return false
		var d = a.get("owner_p")
		return is_instance_valid(d) and (d == p or d.get("owner_p") == p))


## Lança. `msg` é o aviso aos outros jogadores (só o desenho). Devolve false se a magia não saiu.
static func lancar(p, id: String, s: Dictionary, aim: Vector2, pw: float, msg: Dictionary) -> bool:
	var els: Array = s.els
	var pai: Node = p.get_parent()
	var vk := str(s.get("var", ""))
	if NOVAS.has(id):
		return load("res://scripts/game/necro_golpes3.gd").lancar(p, id, s, aim, pw, msg)
	if NOVAS4.has(id):
		return load("res://scripts/game/necro_golpes4.gd").lancar(p, id, s, aim, pw, msg)
	if PRIMS.has(id):
		return load("res://scripts/game/necro_prim.gd").lancar(p, id, s, aim, pw, msg)
	match id:
		ESPINHOS, LANCA:
			var gd := _direcao(p, aim)
			msg["gx"] = snappedf(gd.x, 0.001)
			msg["gy"] = snappedf(gd.y, 0.001)
			p.facing = Iso.dir_from_vector(Iso.to_screen(gd))
			if id == ESPINHOS:
				Fx.espinhos(pai, p, gd, float(s.range), func(m, _v):
					if _bate(p, m, pw, els) > 0 and not m.dead:
						m.efeito_necro("erguido", 0.9, p))
			else:
				var ja := [0]
				Fx.lanca(pai, p, gd, float(s.range), func(m, _v):
					var n := _bate(p, m, pw, els)
					ja[0] += 1
					if ja[0] <= 5:
						_cura(p, n * LANCA_CURA, Fx.Lanca.DEVOLVE))
		GARRAS, SANGRIA:
			var alvos := alvos_unicos(p, s, aim, vk)
			if alvos.is_empty():
				return false
			msg["tis"] = []
			for a in alvos:
				msg["tis"].append(int(a[0].get("idx")) if a[0].get("idx") != null else -1)
				_no_alvo(p, id, a[0], pw * a[1], els)
		MEDO:
			var dura: float = 3.0 + 0.4 * (p.spell_up(id) - 1)
			msg["du"] = dura
			Fx.medo(pai, p, float(s.radius), dura, func(m, _v):
				_bate(p, m, pw, els)
				if is_instance_valid(m) and not m.dead:
					m.efeito_necro("medo", dura, p))
		EXPLOSAO:
			var l := corpos(p)
			if l.is_empty():
				p._msg("Nenhum corpo à vista para explodir", s.color)
				return false
			var lista := []
			msg["cs"] = []
			for m in l:
				lista.append(corpo(m))
				msg["cs"].append([snappedf(m.global_position.x, 0.1), snappedf(m.global_position.y, 0.1), int(m.idx)])
			var raio := float(s.radius)
			var vezes := 3 if vk == "tripla" else 1
			var eco: bool = p.conjunto("cataclismo")
			msg["ec"] = 1 if eco else 0
			Fx.explosao(pai, p, lista, func(_i, onde: Vector2, parte: float):
				if not is_instance_valid(p):
					return
				for v in vezes:
					for m2 in p._monsters():
						if Rules.gdist(onde, m2.global_position) <= raio + 0.3:
							_bate(p, m2, pw * parte, els), eco)
		CORVOS, CASULO, PRAGA, CORRENTES, CRANIOS, PACTO, CEGUEIRA, COSTELAS:
			return load("res://scripts/game/necro_golpes2.gd").lancar(p, id, s, aim, pw, msg)
		TRANSFUSAO:
			var feridos := exercito(p).filter(func(a): return a.hp < a.max_hp)
			if feridos.is_empty():
				p._msg("Nenhuma invocação ferida", s.color)
				return false
			if p.hp <= p.max_hp * 0.2:
				p._msg("Você está fraco demais para dar o seu sangue", s.color)
				return false
			Fx.transfusao(pai, p, feridos)
			var custo: float = minf(p.max_hp * TRANSFUSAO_CUSTO, p.hp - p.max_hp * 0.1) / PULSOS
			var parte: float = (0.4 + 0.12 * (p.spell_up(id) - 1)) / PULSOS
			for i in PULSOS:
				p.get_tree().create_timer(0.8 + 0.8 * i).timeout.connect(func():
					if not is_instance_valid(p) or p.dead:
						return
					p.hp = maxf(1.0, p.hp - custo)
					CombatText.add(p.global_position + Vector2(0, -88), "-%d" % int(custo), Color(0.95, 0.2, 0.22))
					for a in feridos:
						if is_instance_valid(a) and not a.dead:
							a.heal(a.max_hp * parte))
	return true


static func _no_alvo(p, id: String, a: Node2D, pw: float, els: Array) -> void:
	if id == GARRAS:
		Fx.garras(p.get_parent(), p, a, func(m, vez: int): _bate(p, m, pw, els, PARTES_GARRAS[vez]))
		return
	var bolsa := [0.0]
	Fx.sangria(p.get_parent(), p, a, func(m, vez: int):
		var parte := CORTE if vez == 0 else (1.0 - CORTE) / Fx.Sangria.N
		_bate(p, m, pw, els, parte)
		if vez == 0:
			return
		# 40% do sangue puxado, e não do que sobrou depois da defesa: senão cada pulso cura 0
		bolsa[0] += pw * parte * SANGRIA_CURA
		var n := int(bolsa[0])
		bolsa[0] -= n
		_cura(p, n, Fx.Sangria.VOLTA))


## O corpo passa a ser da explosão: some do chão e o monstro renasce no tempo normal dele.
static func corpo(m: Monster) -> Array:
	m.set_meta("levantado", true)
	m.visible = false
	return [m.global_position, m.body_path if str(m.body_path).ends_with(".json") else "", m.facing, m.visual.scale.x]


## Os corpos que outro jogador usou, como a cena pede: [lugar, folha, direção, tamanho].
static func corpos_da_rede(e: Dictionary, monstros: Array) -> Array:
	var lista := []
	for c in (e.cs.slice(0, MAX_CORPOS) if e.get("cs") is Array else []):
		if not (c is Array and c.size() == 3):
			continue
		var meu: Array = monstros.filter(func(m): return m.idx == int(c[2]) and m is Monster and m.dead and m.visible)
		lista.append(corpo(meu[0]) if not meu.is_empty() else [Vector2(float(c[0]), float(c[1])), "", "S", 1.0])
	return lista


## Magia de outro jogador: só o desenho.
static func mostrar(pai: Node, quem: Node2D, e: Dictionary, s: Dictionary, monstros: Array) -> void:
	var id := str(e.get("id", ""))
	var gd := Vector2(float(e.get("gx", 1.0)), float(e.get("gy", 0.0))).normalized()
	match id:
		ESPINHOS: Fx.espinhos(pai, quem, gd, float(s.range))
		LANCA: Fx.lanca(pai, quem, gd, float(s.range))
		GARRAS, SANGRIA:
			var ids: Array = e.tis.slice(0, 4) if e.get("tis") is Array else []
			for m in monstros:
				if ids.any(func(i): return int(i) == m.idx) and not m.dead:
					if id == GARRAS:
						Fx.garras(pai, quem, m)
					else:
						Fx.sangria(pai, quem, m)
		MEDO: Fx.medo(pai, quem, float(s.radius), clampf(float(e.get("du", 3.0)), 1.0, 6.0))
		EXPLOSAO:
			var lista := corpos_da_rede(e, monstros)
			if not lista.is_empty():
				Fx.explosao(pai, quem, lista, Callable(), int(e.get("ec", 0)) == 1)
		TRANSFUSAO:
			var dele = quem.get("_sm_puppets")
			Fx.transfusao(pai, quem, dele.duplicate() if dele is Array else [])
		_ when PRIMS.has(id): load("res://scripts/game/necro_prim.gd").mostrar(pai, quem, e, s, monstros)
		_ when NOVAS4.has(id): load("res://scripts/game/necro_golpes4.gd").mostrar(pai, quem, e, s, monstros)
		_ when NOVAS.has(id): load("res://scripts/game/necro_golpes3.gd").mostrar(pai, quem, e, s, monstros)
		_: load("res://scripts/game/necro_golpes2.gd").mostrar(pai, quem, e, s, monstros)


## O ataque automático só explode corpos com inimigo em volta e que Levantar os Mortos não vai querer.
static func vale_explodir(p, raio: float) -> bool:
	var vivos: Array = p._monsters()
	if not corpos(p).any(func(c): return vivos.any(func(m): return Rules.gdist(c.global_position, m.global_position) <= raio)):
		return false
	var N = load("res://scripts/game/necromante.gd")
	return not p.bar.has(N.MORTOS) or not p.spell_unlocked(N.MORTOS) or not Settings.auto.get("summon_auto", true) \
			or not N._corpos(p).any(func(m): return N.cabe(p, m.level, 1 if m.boss else 0))


static func vale_transfundir(p) -> bool:
	if p.hp < p.max_hp * 0.8:
		return false
	var l := exercito(p)
	return l.filter(func(a): return a.hp < a.max_hp * 0.45).size() * 3 >= maxi(1, l.size())
