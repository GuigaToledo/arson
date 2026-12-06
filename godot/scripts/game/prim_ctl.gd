extends Node2D
## Controle das Magias Primordiais do Mago Primordial (data em game/primordiais.gd). Fica como filho do
## jogador (criado na primeira magia) e cuida do que dura no tempo: prismas, zonas, marcas,
## vínculos, o voo e a carga do Colapso. Desenha no mundo (top_level). Sem class_name.

var pl: Player
var _t := 0.0
var _redesenho := 0.0
var prismas_t := 0.0
var dominio_t := 0.0
## Zonas: {tipo, pos (tela), raio (tiles), t, dur, ...}
var zonas: Array = []
var marcas: Array = []
var elos: Array = []
var colapso := {}
var cata := {}
var essencias: Array = []
var ascensoes: Array = []
var _voo_y := 0.0
var _mask_antes := 1


func _ready() -> void:
	top_level = true
	z_index = 4
	add_to_group("prim_morte")


# ------------------------------------------------------------ utilidades
func _mons() -> Array:
	return pl._monsters()


func _g(p: Vector2, q: Vector2) -> float:
	return Rules.gdist(p, q)


func _alvo_unico(aim: Vector2, alcance: float) -> Node2D:
	if pl._alive_foe() and _g(pl.global_position, pl.foe.global_position) <= alcance + 0.5:
		return pl.foe
	var m: Node2D = pl._nearest_to(aim, 3.0, {})
	if m == null:
		m = pl._nearest_to(pl.global_position, alcance, {})
	return m


func _aqui(aim: Vector2, alcance: float) -> Vector2:
	var g0 := Iso.to_grid(pl.global_position)
	var g1 := Iso.to_grid(aim) - g0
	if g1.length() > alcance:
		g1 = g1.normalized() * alcance
	return Iso.to_screen(g0 + g1)


func _dano(m: Node2D, pw: float, els: Array) -> void:
	if is_instance_valid(m) and not m.dead:
		m.take_damage(Rules.roll(pw, float(m.info.def)), pl, false, els)


## Todos os monstros a até r tiles de um ponto.
func _perto(p: Vector2, r: float) -> Array:
	return _mons().filter(func(m): return _g(m.global_position, p) <= r)


func _cor_els() -> Color:
	var e := Spellbook.elements_of(pl.classe)
	return (Spellbook.ELEMENTS[e[0]].cor as Color).lerp(Spellbook.ELEMENTS[e[1]].cor, 0.5)


# ------------------------------------------------------------ lançar
func lancar(id: String, s: Dictionary, aim: Vector2, pw: float) -> bool:
	match id.get_slice(":", 1):
		"fenda": return _fenda()
		"escudo": return _escudo(pw)
		"voar": return _voar()
		"refracao":
			prismas_t = 30.0
			SpellFx.ring(pl.get_parent(), pl.global_position, 2.5, s.color, 0.8)
			SpellFx.burst(pl.get_parent(), pl.global_position + Vector2(0, -50), 30, 140.0, 0.8, 0.07, Color(1, 1, 0.9), s.color)
			return true
		"morte": return _morte(pw, s)
		"silencio": return _zona("silencio", _aqui(aim, 7.0), 5.0, 12.0, pw, s)
		"ruina": return _ruina(aim, pw)
		"ruptura": return _zona("ruptura", _aqui(aim, 8.0), 4.0, 10.0, pw, s)
		"ascensao": return _ascensao()
		"cata": return _cata(pw, s)
		"colapso":
			colapso = {"t": 0.0, "pw": pw, "auto": pl.auto_cast, "s": s}
			SpellFx.ring(pl.get_parent(), pl.global_position, 1.5, s.color, 0.5)
			return true
		"caos": return _zona("caos", _aqui(aim, 8.0), 3.5, 6.0, pw, s)
		"aceleracao":
			pl.acel_t = 20.0
			SpellFx.ring(pl.get_parent(), pl.global_position, 3.0, s.color, 0.7)
			SpellFx.burst(pl.get_parent(), pl.global_position + Vector2(0, -40), 40, 200.0, 0.7, 0.06, Color(1, 1, 0.8), s.color)
			return true
		"singularidade": return _zona("sing", _aqui(aim, 8.0), 7.0, 6.0, pw, s)
		"materia": return _materia(pw)
		"genese": return _zona("genese", _aqui(aim, 8.0), 4.0, 5.0, pw, s)
		"eco":
			pl.eco_t = 30.0
			SpellFx.ring(pl.get_parent(), pl.global_position, 2.5, s.color, 0.7)
			return true
		"transposicao": return _transposicao(aim, pw, s)
		"dizimo": return _dizimo(aim, s)
	return false


## Cataclismo Primordial: por 6 s caem meteoros dos dois elementos na área e ondas de choque saem de você.
func _cata(pw: float, s: Dictionary) -> bool:
	cata = {"t": 0.0, "prox": 0.0, "onda": 0.0, "pw": pw, "els": Spellbook.elements_of(pl.classe), "cor": s.color}
	SpellFx.ring(pl.get_parent(), pl.global_position, 5.0, s.color, 1.0)
	SpellFx.burst(pl.get_parent(), pl.global_position + Vector2(0, -60), 60, 260.0, 1.0, 0.1, Color(1, 1, 0.9), s.color, 40.0)
	CombatText.add(pl.global_position + Vector2(0, -150), "Cataclismo!", s.color, true)
	return true


func _tick_cata(delta: float) -> void:
	if cata.is_empty():
		return
	cata.t = float(cata.t) + delta
	cata.prox = float(cata.prox) - delta
	cata.onda = float(cata.onda) - delta
	var par := pl.get_parent()
	var cor: Color = _cor_els()
	var els: Array = cata.els
	if float(cata.prox) <= 0.0:
		cata.prox = 0.22
		for i in 3:
			var r := randf_range(1.0, 10.0)
			var pos := Iso.to_screen(Iso.to_grid(pl.global_position) + Vector2.from_angle(randf() * TAU) * r)
			SpellFx.burst(par, pos + Vector2(0, -26), 16, 170.0, 0.5, 0.1, Color(1, 1, 0.8), cor, 90.0)
			SpellFx.ring(par, pos, 1.5, cor, 0.35)
			for m in _perto(pos, 2.4):
				_dano(m, float(cata.pw) * 0.55, els)
				for e in els:
					m.apply_effect(e, float(cata.pw), pl, false, false, 0.4)
	if float(cata.onda) <= 0.0:
		cata.onda = 1.5
		SpellFx.ring(par, pl.global_position, 10.0, cata.cor, 0.7)
		for m in _perto(pl.global_position, 10.0):
			_dano(m, float(cata.pw) * 0.35, els)
	if float(cata.t) >= 6.0:
		cata = {}


func _fenda() -> bool:
	var dir := pl.velocity.normalized() if pl.velocity.length() > 5.0 else Iso.dir_vector(pl.facing).normalized()
	var g0 := Iso.to_grid(pl.global_position)
	var gd := (Iso.to_grid(pl.global_position + dir * 100.0) - g0).normalized()
	var dest := Vector2.INF
	var d := 7.0
	while d >= 1.0:
		var p := Iso.to_screen(g0 + gd * d)
		if pl.voando or not Actor.walkable.is_valid() or Actor.walkable.call(p):
			dest = p
			break
		d -= 0.5
	if dest == Vector2.INF:
		pl._msg("Sem espaço para a fenda")
		return false
	var c := Color(0.62, 0.45, 1.0)
	SpellFx.ring(pl.get_parent(), pl.global_position, 1.8, c, 0.5)
	SpellFx.burst(pl.get_parent(), pl.global_position + Vector2(0, -40), 26, 150.0, 0.6, 0.06, Color(1, 1, 1), c)
	pl.global_position = dest
	SpellFx.ring(pl.get_parent(), dest, 1.8, c, 0.5)
	SpellFx.burst(pl.get_parent(), dest + Vector2(0, -40), 26, 150.0, 0.6, 0.06, Color(1, 1, 1), c)
	pl.reset_physics_interpolation()
	pl.camera.reset_smoothing()
	return true


func _escudo(pw: float) -> bool:
	pl.shield_hp = pl.max_hp * 2.0
	pl.shield_max = pl.shield_hp
	pl.shield_t = 60.0
	pl.shield_els = Array(Spellbook.elements_of(pl.classe)).duplicate()
	pl.shield_col = _cor_els().lightened(0.25)
	pl.shield_boom = pw
	pl._msg("Escudo Primordial (%d)" % int(pl.shield_hp), pl.shield_col)
	SpellFx.ring(pl.get_parent(), pl.global_position, 2.4, pl.shield_col, 0.7)
	return true


func _voar() -> bool:
	if pl.voando:
		pousar()
		return false
	pl.voando = true
	_mask_antes = pl.collision_mask
	pl.collision_mask = 0
	pl._msg("Voando! (10 de mana por segundo)", Color(0.75, 0.9, 1.0))
	SpellFx.burst(pl.get_parent(), pl.global_position, 24, 120.0, 0.6, 0.06, Color(1, 1, 1), Color(0.7, 0.85, 1.0))
	return true


func pousar() -> void:
	if not pl.voando:
		return
	pl.voando = false
	pl.collision_mask = _mask_antes
	# pousou num lugar que não se anda (água, parede): procura o chão mais perto
	if Actor.walkable.is_valid() and not Actor.walkable.call(pl.global_position):
		var achou := false
		for r in range(16, 640, 16):
			for a in 16:
				var p := pl.global_position + Vector2.from_angle(TAU * a / 16.0) * float(r)
				if Actor.walkable.call(p):
					pl.global_position = p
					achou = true
					break
			if achou:
				break
	pl._msg("Pousou", Color(0.75, 0.9, 1.0))


func _morte(pw: float, s: Dictionary) -> bool:
	dominio_t = 12.0
	var c: Color = s.color
	SpellFx.ring(pl.get_parent(), pl.global_position, 9.0, c, 0.9)
	SpellArt.fx(pl.get_parent(), pl.global_position, 0.9, func(n, k):
		var r: float = 9.0 * 64.0 * k
		SpellArt.ellipse(n, Vector2.ZERO, r, Color(c, 0.35 * (1.0 - k)), false, 6.0)
		SpellArt.ellipse(n, Vector2.ZERO, r * 0.8, Color(0.1, 0.0, 0.15, 0.25 * (1.0 - k)), true))
	for m in _perto(pl.global_position, 9.0):
		m.fraco_t = 12.0
		_dano(m, pw * 0.5, ["luz"])
		SpellFx.burst(pl.get_parent(), m.global_position + Vector2(0, -36), 10, 70.0, 0.6, 0.05, c.lightened(0.4), c.darkened(0.4))
	return true


func _ruina(aim: Vector2, pw: float) -> bool:
	var m := _alvo_unico(aim, 9.0)
	if m == null:
		pl._msg("Nenhum alvo ao alcance")
		return false
	m.set_meta("ruina", {"t": 8.0, "acc": 0, "pw": pw})
	if not marcas.has(m):
		marcas.append(m)
	pl.foe = m
	SpellFx.burst(pl.get_parent(), m.global_position + Vector2(0, -40), 24, 90.0, 0.7, 0.06, Color(1, 0.8, 0.4), Color(0.8, 0.1, 0.0))
	return true


## Golpe em quem está marcado: dano extra e a marca guarda o total (também dos summons).
static func ruina_golpe(m: Node, n: int) -> int:
	var d: Dictionary = m.get_meta("ruina")
	var novo := int(n * 1.3)
	d["acc"] = int(d.acc) + novo
	return novo


func _explodir_ruina(m: Node2D, d: Dictionary) -> void:
	var pos := m.global_position
	var dano := float(int(d.acc)) + float(d.pw) * 4.0
	if is_instance_valid(m) and m.has_meta("ruina"):
		m.remove_meta("ruina")
	var par := pl.get_parent()
	SpellFx.explosion(par, pos, 3.5)
	SpellFx.ring(par, pos, 3.5, Color(1.0, 0.4, 0.1), 0.6)
	SpellFx.burst(par, pos + Vector2(0, -30), 60, 220.0, 0.9, 0.09, Color(1, 0.9, 0.5), Color(0.8, 0.1, 0.0))
	pl._msg("RUÍNA! %d" % int(dano), Color(1, 0.5, 0.2))
	for t in _perto(pos, 3.5):
		_dano(t, dano * (1.0 if t == m else 0.5), ["fogo", "lava"])


func _ascensao() -> bool:
	var alvo: Node2D = null
	for sm in pl.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			alvo = sm
	if alvo == null:
		pl._msg("Invoque um summon primeiro")
		return false
	for a in ascensoes:
		if a.sm == alvo:
			a.t = 20.0
			return true
	var esc: Vector2 = alvo.visual.scale
	alvo.asc = true
	alvo.visual.scale = esc * 1.45
	ascensoes.append({"sm": alvo, "t": 20.0, "cd": 0.5, "esc": esc})
	SpellFx.level_up(pl.get_parent(), alvo.global_position, alvo.color)
	pl._msg("%s ascendeu!" % alvo.display_name, alvo.color)
	return true


func _zona(tipo: String, pos: Vector2, raio: float, dur: float, pw: float, s: Dictionary) -> bool:
	var z := {"tipo": tipo, "pos": pos, "raio": raio, "t": 0.0, "dur": dur, "pw": pw, "cor": s.color, "tick": 0.0, "passos": {}, "seed": randi()}
	zonas.append(z)
	var par := pl.get_parent()
	SpellFx.ring(par, pos, raio, s.color, 0.6)
	if tipo == "ruptura":
		var rx := raio * 64.0
		SpellArt.fxg(par, pos, dur, func(n, k):
			var a := minf(1.0, k * 8.0) * (1.0 - maxf(0.0, k - 0.9) / 0.1)
			SpellArt.lava(n, Vector2.ZERO, rx, n.t, n.seed_v, a))
	return true


func _materia(pw: float) -> bool:
	var par := pl.get_parent()
	var dir := Iso.dir_vector(pl.facing).normalized()
	var g0 := Iso.to_grid(pl.global_position)
	var gd := (Iso.to_grid(pl.global_position + dir * 100.0) - g0).normalized()
	var lado := gd.orthogonal()
	var feitos := 0
	for i in range(-3, 4):
		var gp := g0 + gd * 3.2 + lado * (float(i) * 1.15)
		var p := Iso.to_screen(gp)
		if Actor.walkable.is_valid() and not Actor.walkable.call(p):
			continue
		var pil: Node2D = Pilar.new()
		pil.position = p
		pil.lanca = absi(i) % 2 == 1
		pil.cor = Color(0.62, 0.55, 0.42).lerp(_cor_els(), 0.15)
		par.add_child(pil)
		feitos += 1
		for m in _perto(p, 1.5):
			_dano(m, pw * 1.3, ["terra"])
			m._stun_t = maxf(m._stun_t, 1.2)
	SpellFx.burst(par, pl.global_position + Vector2(0, -10), 20, 100.0, 0.6, 0.06, Color(0.8, 0.7, 0.5), Color(0.4, 0.3, 0.2), 200.0)
	return feitos > 0


## Pilar ou lança de pedra que sobe do chão, bloqueia e some em 10 s.
class Pilar:
	extends StaticBody2D
	var lanca := false
	var cor := Color(0.6, 0.55, 0.4)
	var _t := 0.0
	var _forma: PackedVector2Array

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 13.0
		cs.shape = c
		add_child(cs)
		var h := 78.0 if lanca else 58.0
		var w := 9.0 if lanca else 15.0
		_forma = PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.8, -h * 0.8), Vector2(0, -h), Vector2(w * 0.8, -h * 0.8), Vector2(w, 0)])

	func _process(d: float) -> void:
		_t += d
		if _t >= 10.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var sobe := clampf(_t / 0.35, 0.0, 1.0)
		var some := 1.0 - clampf((_t - 9.2) / 0.8, 0.0, 1.0)
		var f := sobe * some
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, f))
		draw_colored_polygon(_forma, cor.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([_forma[0], _forma[1] * 0.9, _forma[2], Vector2(0, 0)]), cor.lightened(0.15))
		draw_polyline(_forma, cor.darkened(0.6), 1.5)
		draw_set_transform(Vector2.ZERO)


func _transposicao(aim: Vector2, pw: float, s: Dictionary) -> bool:
	var alvo: Node2D = null
	for sm in pl.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			alvo = sm
	if alvo == null:
		alvo = _alvo_unico(aim, 9.0)
	if alvo == null:
		pl._msg("Sem summon nem alvo para trocar")
		return false
	var par := pl.get_parent()
	var a := pl.global_position
	var b := alvo.global_position
	SpellFx.burst(par, a + Vector2(0, -36), 20, 120.0, 0.5, 0.06, Color(1, 1, 1), s.color)
	pl.global_position = b
	alvo.global_position = a
	pl.reset_physics_interpolation()
	pl.camera.reset_smoothing()
	SpellFx.explosion(par, b, 3.5)
	SpellFx.ring(par, b, 3.5, s.color, 0.6)
	SpellFx.burst(par, a + Vector2(0, -36), 20, 120.0, 0.5, 0.06, Color(1, 1, 1), s.color)
	for m in _perto(b, 3.5):
		if m != alvo:
			_dano(m, pw * 2.2, ["agua", "gelo"])
			m._stun_t = maxf(m._stun_t, 1.0)
	return true


func _dizimo(aim: Vector2, s: Dictionary) -> bool:
	var m := _alvo_unico(aim, 9.0)
	if m == null:
		pl._msg("Nenhum alvo ao alcance")
		return false
	for e in elos:
		if e.m == m:
			return false
	elos.append({"m": m, "acc": 0.0, "tick": 0.0, "cor": s.color})
	pl.foe = m
	return true


# ------------------------------------------------------------ colapso
func colapso_ativo() -> bool:
	return not colapso.is_empty()


func colapso_solta() -> void:
	if colapso.is_empty():
		return
	var t := clampf(float(colapso.t), 0.5, 10.0)
	var pw := float(colapso.pw)
	var s: Dictionary = colapso.s
	colapso = {}
	var raio := 3.0 + 0.9 * t
	var par := pl.get_parent()
	var c: Color = s.color
	SpellFx.explosion(par, pl.global_position, raio)
	SpellFx.ring(par, pl.global_position, raio, c, 0.8)
	SpellFx.blast(par, pl.global_position, raio, c, true)
	SpellArt.fx(par, pl.global_position, 0.8, func(n, k):
		var r: float = raio * 64.0 * k
		SpellArt.ellipse(n, Vector2.ZERO, r, Color(c, 0.6 * (1.0 - k)), false, 8.0)
		SpellArt.ellipse(n, Vector2.ZERO, r * 0.6, Color(1, 1, 1, 0.3 * (1.0 - k)), false, 4.0))
	pl._msg("COLAPSO! raio %.1f" % raio, c)
	var dano := pw * (1.0 + 0.7 * t)
	for m in _perto(pl.global_position, raio):
		_dano(m, dano, Array(Spellbook.elements_of(pl.classe)))
		m._stun_t = maxf(m._stun_t, 1.0 + t * 0.15)
	pl.cds["prim:colapso"] = float(s.cd)
	pl.play_action("cast", 0.4)


# ------------------------------------------------------------ hooks
## Chamado depois de cada magia que o jogador lança (refração dos prismas).
func ao_lancar(s: Dictionary, pw: float) -> void:
	if prismas_t <= 0.0 or not Spells.is_attack(s):
		return
	var alvos: Array = _perto(pl.global_position, 10.0)
	if alvos.is_empty():
		return
	var els: Array = s.els
	var par := pl.get_parent()
	for i in 12:
		var origem := _pos_prisma(i)
		var m: Node2D = alvos[(i * 5 + randi()) % alvos.size()]
		var cor: Color = Spellbook.ELEMENTS[els[0]].cor
		get_tree().create_timer(0.05 * i + 0.1).timeout.connect(func():
			if is_instance_valid(m) and not m.dead:
				SpellFx.line(par, origem, m.global_position + Vector2(0, -30), cor, false)
				SpellFx.burst(par, m.global_position + Vector2(0, -30), 6, 60.0, 0.3, 0.05, cor.lightened(0.5), cor)
				_dano(m, pw * 0.25, els))


func _pos_prisma(i: int) -> Vector2:
	var a := _t * 0.9 + TAU * float(i) / 12.0
	return pl.global_position + Vector2(cos(a) * 66.0, sin(a) * 33.0 - 52.0)


func monstro_morreu(m: Node2D) -> void:
	if dominio_t > 0.0 and is_instance_valid(pl) and _g(pl.global_position, m.global_position) < 16.0:
		essencias.append({"pos": m.global_position + Vector2(0, -10), "t": 0.0})


# ------------------------------------------------------------ tempo
func _physics_process(delta: float) -> void:
	if not is_instance_valid(pl):
		return
	_t += delta
	_tick_cata(delta)
	# voo: gasta mana e para quando acaba
	if pl.voando:
		pl.mp = maxf(0.0, pl.mp - 10.0 * delta)
		if pl.mp <= 0.0 or pl.dead:
			pousar()
	_voo_y = lerpf(_voo_y, -44.0 if pl.voando else 0.0, minf(1.0, delta * 8.0))
	if pl.visual != null:
		pl.visual.position.y = _voo_y
	if prismas_t > 0.0:
		prismas_t -= delta
	if dominio_t > 0.0:
		dominio_t -= delta
	_tick_essencias(delta)
	_tick_marcas(delta)
	_tick_elos(delta)
	_tick_ascensoes(delta)
	_tick_zonas(delta)
	if not colapso.is_empty():
		colapso.t = float(colapso.t) + delta
		if float(colapso.t) >= (5.0 if colapso.auto else 10.0):
			colapso_solta()
	# aceleração ancestral: recarga x5 e summons x10
	var acel: bool = pl.acel_t > 0.0
	if acel:
		pl.acel_t -= delta
		for k in pl.cds:
			pl.cds[k] = maxf(0.0, float(pl.cds[k]) - 4.0 * delta)
	for sm in pl.summons.values():
		if is_instance_valid(sm):
			sm.ritmo_x = 10.0 if acel else 1.0
	if pl.eco_t > 0.0:
		pl.eco_t -= delta
	_redesenho -= delta
	if _redesenho <= 0.0 and _tem_visual():
		_redesenho = 1.0 / 30.0
		queue_redraw()


func _tem_visual() -> bool:
	return prismas_t > 0.0 or not colapso.is_empty() or not zonas.is_empty() or not marcas.is_empty() or not elos.is_empty() or not essencias.is_empty() or pl.acel_t > 0.0 or pl.eco_t > 0.0


func _tick_essencias(delta: float) -> void:
	for e in essencias.duplicate():
		e.t = float(e.t) + delta
		if float(e.t) >= 2.0:
			var to: Vector2 = pl.global_position + Vector2(0, -30) - e.pos
			if to.length() < 14.0:
				pl.mp = minf(pl.max_mp, pl.mp + pl.max_mp * 0.04)
				CombatText.add(pl.global_position + Vector2(0, -120), "+mana", Color(0.6, 0.7, 1.0))
				essencias.erase(e)
			else:
				e.pos = e.pos + to.normalized() * 380.0 * delta


func _tick_marcas(delta: float) -> void:
	for m in marcas.duplicate():
		if not is_instance_valid(m) or not m.has_meta("ruina"):
			marcas.erase(m)
			continue
		var d: Dictionary = m.get_meta("ruina")
		d.t = float(d.t) - delta
		if float(d.t) <= 0.0 or m.dead:
			marcas.erase(m)
			_explodir_ruina(m, d)


func _tick_elos(delta: float) -> void:
	for e in elos.duplicate():
		var m: Node2D = e.m
		if not is_instance_valid(m):
			elos.erase(e)
			continue
		if m.dead or pl.dead or _g(pl.global_position, m.global_position) > 18.0:
			if m.dead and not pl.dead and float(e.acc) > 0.0:
				pl._heal(float(e.acc), e.cor)
				pl._msg("Dízimo: +%d vida" % int(e.acc), e.cor)
				SpellFx.burst(pl.get_parent(), pl.global_position + Vector2(0, -40), 24, 100.0, 0.7, 0.06, Color(1, 0.6, 0.8), e.cor)
			elos.erase(e)
			continue
		e.tick = float(e.tick) + delta
		if float(e.tick) >= 0.5:
			e.tick = 0.0
			var dreno := int(float(m.max_hp) / m.vida_mult * 0.025)
			m.take_damage(maxi(1, dreno), pl, false, ["gelo"])
			e.acc = float(e.acc) + float(dreno)
			if m.dead:
				continue


func _tick_ascensoes(delta: float) -> void:
	for a in ascensoes.duplicate():
		var sm: Node2D = a.sm
		if not is_instance_valid(sm) or sm.dead:
			ascensoes.erase(a)
			continue
		a.t = float(a.t) - delta
		a.cd = float(a.cd) - delta
		if float(a.cd) <= 0.0:
			a.cd = 1.2
			var alvos := _perto(sm.global_position, 9.0)
			if not alvos.is_empty():
				alvos.sort_custom(func(x, y): return _g(sm.global_position, x.global_position) < _g(sm.global_position, y.global_position))
				var m: Node2D = alvos[0]
				SpellFx.line(pl.get_parent(), sm.global_position + Vector2(0, -50), m.global_position + Vector2(0, -30), sm.color, false)
				SpellFx.burst(pl.get_parent(), m.global_position + Vector2(0, -30), 12, 80.0, 0.4, 0.06, sm.color.lightened(0.5), sm.color)
				m.take_damage(Rules.roll(sm.power() * 2.4, float(m.info.def)), pl, false, sm.els)
		if float(a.t) <= 0.0:
			sm.asc = false
			sm.visual.scale = a.esc
			ascensoes.erase(a)
			SpellFx.burst(pl.get_parent(), sm.global_position + Vector2(0, -30), 16, 90.0, 0.5, 0.06, Color(1, 1, 1), sm.color)


func _tick_zonas(delta: float) -> void:
	for z in zonas.duplicate():
		z.t = float(z.t) + delta
		z.tick = float(z.tick) - delta
		var pos: Vector2 = z.pos
		var raio := float(z.raio)
		var pw := float(z.pw)
		match str(z.tipo):
			"silencio":
				for m in _perto(pos, raio):
					m.silencio_t = 0.4
					m._busy = 0.0
					m._buff_t = 0.0
			"ruptura":
				for m in _perto(pos, raio):
					m.lento_x = 0.06
					m.lento_t = 0.4
					var info: Dictionary = z.passos.get(m.get_instance_id(), {"p": m.global_position, "n": 0})
					if m.global_position.distance_to(info.p) >= 14.0:
						info.n = mini(int(info.n) + 1, 14)
						info.p = m.global_position
					z.passos[m.get_instance_id()] = info
				if float(z.tick) <= 0.0:
					z.tick = 0.5
					for m in _perto(pos, raio):
						var n: int = int(z.passos.get(m.get_instance_id(), {"n": 0}).n)
						m.take_damage(int(50.0 * pow(2.0, float(n))), pl, false, ["fogo", "lava"])
			"caos":
				if float(z.tick) <= 0.0:
					z.tick = 0.5
					for m in _perto(pos, raio):
						var modo := randi() % 3
						if modo == 2:
							m.silencio_t = 1.5
							m._busy = 0.0
						m.caos_modo = modo if modo < 2 else 0
						m.caos_t = 1.5
					# explosões medianas espalhadas pela área
					var onde := pos + Vector2.from_angle(randf() * TAU) * randf() * raio * 56.0
					var cor := Color.from_hsv(randf(), 0.7, 1.0)
					SpellFx.burst(pl.get_parent(), onde + Vector2(0, -20), 16, 120.0, 0.5, 0.07, Color(1, 1, 1), cor)
					SpellFx.ring(pl.get_parent(), onde, 1.4, cor, 0.35)
					for m in _perto(onde, 1.5):
						_dano(m, pw * 0.5, Array(Spellbook.elements_of(pl.classe)))
			"sing":
				for m in _perto(pos, raio):
					var to: Vector2 = pos - m.global_position
					if to.length() > 8.0:
						var np: Vector2 = m.global_position + to.normalized() * 120.0 * delta
						if not Actor.walkable.is_valid() or Actor.walkable.call(np):
							m.global_position = np
					m._root_t = 0.3
			"genese":
				if float(z.tick) <= 0.0:
					z.tick = 1.0
					SpellArt.cc(pl.get_parent(), pos, raio, "natureza")
					var total := 0.0
					for m in _perto(pos, raio):
						m._root_t = 1.4
						var dreno := int(float(m.max_hp) / m.vida_mult * 0.10)
						m.take_damage(maxi(1, dreno), pl, false, ["natureza"])
						total += float(dreno)
					if total > 0.0:
						var cura := minf(total * 0.5, pl.max_hp * 0.25)
						pl._heal(cura, Color(0.5, 1, 0.4))
						for rp in pl._allies(10.0):
							pl._ally(rp, {"k": "heal", "n": int(cura)})
						for sm in pl.summons.values():
							if is_instance_valid(sm):
								sm.heal(cura)
		if float(z.t) >= float(z.dur):
			if str(z.tipo) == "sing":
				var par := pl.get_parent()
				SpellFx.explosion(par, pos, 3.5)
				SpellFx.ring(par, pos, 3.5, z.cor, 0.7)
				SpellFx.burst(par, pos + Vector2(0, -20), 50, 200.0, 0.8, 0.09, Color(1, 1, 1), z.cor)
				pl._msg("IMPLOSÃO!", z.cor)
				for m in _perto(pos, 3.6):
					_dano(m, pw * 6.0, ["terra", "natureza"])
			zonas.erase(z)


# ------------------------------------------------------------ desenho
func _draw() -> void:
	if not is_instance_valid(pl):
		return
	# prismas
	if prismas_t > 0.0:
		var a := minf(1.0, prismas_t / 2.0)
		for i in 12:
			var p := _pos_prisma(i)
			var c := Color.from_hsv(float(i) / 12.0, 0.45, 1.0, 0.95 * a)
			draw_circle(p, 9.0, Color(c, 0.25 * a))
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(6, 0), p + Vector2(0, 9), p + Vector2(-6, 0)]), c)
			draw_polyline(PackedVector2Array([p + Vector2(0, -9), p + Vector2(6, 0), p + Vector2(0, 9), p + Vector2(-6, 0), p + Vector2(0, -9)]), Color(1, 1, 1, 0.8 * a), 1.2)
	# carga do colapso
	if not colapso.is_empty():
		var t: float = float(colapso.t)
		var c2: Color = colapso.s.color
		var r := 6.0 + t * 3.5
		var o := pl.global_position + Vector2(0, -90 - t * 1.5)
		draw_circle(o, r * 1.6, Color(c2, 0.18))
		draw_circle(o, r, Color(c2.lightened(0.3), 0.85))
		draw_circle(o, r * 0.5, Color(1, 1, 1, 0.9))
		SpellArt.ellipse(self, pl.global_position, (3.0 + 0.9 * clampf(t, 0.5, 10.0)) * 64.0, Color(c2, 0.35), false, 2.0)
	for z in zonas:
		var pos: Vector2 = z.pos
		var rx := float(z.raio) * 64.0
		var k := float(z.t) / float(z.dur)
		var cz: Color = z.cor
		var al := minf(1.0, float(z.t) * 4.0) * (1.0 - maxf(0.0, k - 0.9) / 0.1)
		match str(z.tipo):
			"silencio":
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.12 * al))
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.6 * al), false, 3.0)
				SpellArt.ellipse(self, pos, rx * (0.4 + 0.15 * sin(_t * 3.0)), Color(1, 1, 1, 0.2 * al), false, 2.0)
			"caos":
				for q in 6:
					var ang := _t * 2.0 + TAU * q / 6.0
					var cc := Color.from_hsv(fmod(_t * 0.5 + q / 6.0, 1.0), 0.8, 1.0, 0.8 * al)
					draw_circle(pos + Vector2(cos(ang), sin(ang) * 0.5) * rx * 0.6 + Vector2(0, -50), 14.0, cc)
				draw_circle(pos + Vector2(0, -50), rx * 0.3, Color(0.1, 0.0, 0.2, 0.7 * al))
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.4 * al), false, 3.0)
			"sing":
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.12 * al), false, 2.0)
				var pulso := 1.0 + 0.2 * sin(_t * 9.0)
				draw_circle(pos + Vector2(0, -40), 26.0 * pulso, Color(cz, 0.3 * al))
				draw_circle(pos + Vector2(0, -40), 17.0 * pulso, Color(0.02, 0.0, 0.06, al))
				for q in 8:
					var ang2 := -_t * 5.0 + TAU * q / 8.0
					draw_circle(pos + Vector2(0, -40) + Vector2(cos(ang2), sin(ang2) * 0.6) * (36.0 + 6.0 * sin(_t * 4.0 + q)), 3.0, Color(cz.lightened(0.4), 0.8 * al))
			"genese":
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.1 * al))
				SpellArt.ellipse(self, pos, rx, Color(cz, 0.5 * al), false, 2.5)
	for m in marcas:
		if is_instance_valid(m) and m.has_meta("ruina"):
			var d: Dictionary = m.get_meta("ruina")
			var p2: Vector2 = m.global_position + Vector2(0, -90)
			var f := clampf(float(d.t) / 8.0, 0.0, 1.0)
			draw_arc(p2, 14.0, -PI * 0.5, -PI * 0.5 + TAU * f, 24, Color(1, 0.35, 0.1, 0.95), 3.0, true)
			draw_circle(p2, 5.0 + 3.0 * (1.0 - f), Color(1, 0.6, 0.2, 0.9))
			draw_string(ThemeDB.fallback_font, p2 + Vector2(-20, -16), str(int(d.acc)), HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(1, 0.8, 0.5))
	for e in elos:
		if is_instance_valid(e.m):
			var a2: Vector2 = pl.global_position + Vector2(0, -50)
			var b2: Vector2 = e.m.global_position + Vector2(0, -40)
			var cl: Color = e.cor
			draw_line(a2, b2, Color(cl, 0.35), 7.0, true)
			draw_line(a2, b2, Color(cl.lightened(0.4), 0.9), 2.0, true)
			var fl := fmod(_t * 1.6, 1.0)
			draw_circle(b2.lerp(a2, fl), 4.0, Color(1, 0.6, 0.8, 0.9))
	for es in essencias:
		var ep: Vector2 = es.pos
		var br := 0.6 + 0.4 * sin(_t * 8.0)
		draw_circle(ep, 9.0, Color(0.55, 0.25, 0.75, 0.3 * br))
		draw_circle(ep, 4.5, Color(0.8, 0.6, 1.0, 0.95))
	if pl.acel_t > 0.0:
		SpellArt.ellipse(self, pl.global_position, 50.0 + 6.0 * sin(_t * 12.0), Color(1, 0.9, 0.4, 0.5), false, 3.0)
	if pl.eco_t > 0.0:
		SpellArt.ellipse(self, pl.global_position, 38.0 + 4.0 * sin(_t * 5.0), Color(0.6, 0.85, 1.0, 0.45), false, 2.0)
