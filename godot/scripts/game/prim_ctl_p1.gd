## Parte 1 de 2 de prim_ctl.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends Node2D

## Controle das Magias Primordiais do Mago Primordial (data em game/primordiais.gd). Fica como filho do
## jogador (criado na primeira magia) e cuida do que dura no tempo: prismas, zonas, marcas,
## vínculos, o voo e a carga do Colapso. Desenha no mundo (top_level). Sem class_name.

const FogoFx := preload("res://scripts/world/primordial_fogo_fx.gd")
const AguaFx := preload("res://scripts/world/primordial_agua_fx.gd")
const VentoFx := preload("res://scripts/world/primordial_vento_fx.gd")
const NaturezaFx := preload("res://scripts/world/primordial_natureza_fx.gd")
const LuzFx := preload("res://scripts/world/primordial_luz_fx.gd")
const CataFx := preload("res://scripts/world/primordial_cata_fx.gd")
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const DIZIMO_DUR := 10.0   # segundos até o coração explodir com o alvo vivo
const CATA_RAIO := 10.0      # quadrados
## Cataclismo: os dois lados da guerra no céu, por classe (Arcanista, Druida).
const CATA_LADOS := [[["fogo", "lava"], ["vento", "raio"]], [["agua", "gelo"], ["natureza", "terra"]]]
var pl: Player
var _t := 0.0
var _redesenho := 0.0
var prismas_t := 0.0
## Hora (ms) em que saiu cada leva recente dos cristais: é o que faz eles acenderem.
var levas: Array = []
var _abre_prismas := false   # a própria Refração não se repete
var dominio_t := 0.0
## Zonas: {tipo, pos (tela), raio (tiles), t, dur, ...}
var zonas: Array = []
var marcas: Array = []
var elos: Array = []
var colapso := {}
var cata := {}
## Lança Solar: canal de 5 s e depois chão em chamas {t, tick, pw, s, fim}.
var solar := {}
var essencias: Array = []
var ascensoes: Array = []
var _voo_y := 0.0
var _base_y := -44.0             # altura da montaria: a nuvem, o dragão esqueleto ou a coruja
var _mask_antes := 1
var _telhado := preload("res://scripts/game/voo_telhado.gd").new()


## Barreira de uma coluna da Lei da Matéria: bloqueia o caminho por 10 s (o desenho é do NaturezaFx.colunas).
class Pilar:
	extends StaticBody2D
	var _t := 0.0

	func _ready() -> void:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 13.0
		cs.shape = c
		add_child(cs)

	func _process(d: float) -> void:
		_t += d
		if _t >= 10.0:
			queue_free()


func _ready() -> void:
	top_level = true
	z_index = 4
	add_to_group("prim_morte")


func _pos_prisma(i: int) -> Vector2:
	var a := _t * 0.9 + TAU * float(i) / 12.0
	return pl.global_position + Vector2(cos(a) * 66.0, sin(a) * 33.0 - 52.0 + LuzFx._alto(pl))


# ------------------------------------------------------------ desenho
func _draw() -> void:
	if not is_instance_valid(pl):
		return
	for m in marcas:
		if is_instance_valid(m) and m.has_meta("ruina"):
			var d: Dictionary = m.get_meta("ruina")
			var p2: Vector2 = m.global_position + Vector2(0, -90)
			draw_string(ThemeDB.fallback_font, p2 + Vector2(-20, -16), str(int(d.acc)), HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(1, 0.8, 0.5))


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


## Distância (em tiles) de um ponto ao segmento a->b.
static func _dist_linha(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var den := ab.length_squared()
	if den < 0.001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / den, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Lança Solar: 5 s de feixe que atravessa os inimigos; o chão fica em chamas por mais 5 s.
func _lanca(aim: Vector2, pw: float, s: Dictionary) -> bool:
	var fim: Vector2 = _aqui(aim, 10.0)
	solar = {"t": 5.0, "tick": 0.0, "pw": pw, "s": s, "fim": fim}
	FogoFx.lanca(pl.get_parent(), pl, fim, 5.0)
	pl._msg("Lança Solar!", s.color)
	return true


## Renascimento Primordial: revive aliados caídos, cura o grupo, limpa debuffs e dá 3 s de imunidade.
func _renasc(pw: float, s: Dictionary) -> bool:
	var cura := int(maxf(pw, pl.max_hp * 0.30))
	pl.debuffs.clear()
	pl.immortal_t = maxf(pl.immortal_t, 3.0)
	pl._heal(float(cura), s.color)
	for sm in pl.summons.values():
		if is_instance_valid(sm):
			sm.heal(cura)
	# a fênix cura quem está de pé na hora; os caídos se levantam quando a pena toca neles
	var penas := []
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if int(rp.get("caido")) > 0:
			penas.append(rp)
		else:
			pl._ally(rp, {"k": "renasc", "n": cura})
			if _g(pl.global_position, rp.global_position) < 12.0:
				LuzFx.protegido(pl.get_parent(), rp, 3.0)
	var ctl := self
	LuzFx.protegido(pl.get_parent(), pl, 3.0)
	LuzFx.fenix(pl.get_parent(), pl, penas, func(rp: Node2D):
		if is_instance_valid(ctl) and is_instance_valid(ctl.pl):
			ctl.pl._ally(rp, {"k": "renasc", "n": cura}))
	pl._msg("Renascimento Primordial! +%d" % cura, s.color)
	return true


## Cataclismo Primordial, Céu Partido: quatro ondas, 36 lanças dos elementos da classe e um golpe final.
## A cena inteira fica presa ao lugar onde foi lançada.
func _cata(pw: float, s: Dictionary) -> bool:
	var base: Array = Array(Spellbook.elements_of(pl.classe))
	var n := CataFx.numero(str(pl.vocacao), base)
	var cena := CataFx.ceu_partido(pl.get_parent(), pl.global_position, n, CATA_RAIO)
	cata = {"t": CataFx.COMECO, "ondas": 0, "pw": pw, "pos": pl.global_position, "palco": cena.palco,
		"lancas": cena.lancas, "lados": CATA_LADOS[mini(n, 1)], "cor": s.color}
	CombatText.add(pl.global_position + Vector2(0, -150), "Cataclismo!", s.color, true)
	return true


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
	var saiu := pl.global_position
	pl.global_position = dest
	AguaFx.fenda(pl.get_parent(), pl, saiu, dest)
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
	pl.shield_prim = true      # veste a armadura do Guardião Ancestral (guardiao_fx.gd)
	pl._msg("Escudo Primordial (%d)" % int(pl.shield_hp), pl.shield_col)
	return true


func pousar() -> void:
	if not pl.voando:
		return
	pl.voando = false
	if Nuvem.de(pl) != null:
		Nuvem.de(pl).dispensar()
	pl.collision_mask = _mask_antes
	# pousou num lugar que não se anda (água, parede) ou em cima de um telhado: procura o chão
	# mais perto, sem atravessar para dentro (ou para fora) de uma casa
	if Actor.walkable.is_valid() and (pl.no_alto or not Actor.walkable.call(pl.global_position)):
		var achou := false
		for r in range(16, 900, 16):
			for a in 16:
				var p := pl.global_position + Vector2.from_angle(TAU * a / 16.0) * float(r)
				if Actor.walkable.call(p) and _telhado.pode_pousar(p):
					pl.global_position = p
					achou = true
					break
			if achou:
				break
	_telhado.terminar(pl)
	pl._msg("Pousou", Color(0.75, 0.9, 1.0))


func _voar() -> bool:
	if pl.voando:
		pousar()
		return false
	pl.MontariaDe.descer(pl, false)
	pl.voando = true
	_telhado.comecar(pl)
	_mask_antes = pl.collision_mask
	pl.collision_mask = 0
	pl._msg("Voando! (10 de mana por segundo)", Color(0.75, 0.9, 1.0))
	Nuvem.chamar(pl)
	return true


func _morte(pw: float, s: Dictionary) -> bool:
	dominio_t = 12.0
	var par := pl.get_parent()
	LuzFx.eclipse(par, pl, 12.0, 9.0)
	for m in _perto(pl.global_position, 9.0):
		m.impor("fraco", 12.0)
		# o dano e a sombra vêm com a onda
		get_tree().create_timer(LuzFx.eclipse_chega(_g(pl.global_position, m.global_position), 9.0)).timeout.connect(func():
			if is_instance_valid(m) and not m.dead and is_instance_valid(pl):
				LuzFx.eclipse_alvo(m.get_parent(), m, func() -> bool: return m.fraco_t > 0.0)
				_dano(m, pw * 0.5, ["luz"]))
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
	FogoFx.ruina(pl.get_parent(), m)
	return true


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
	FogoFx.ascensao(pl.get_parent(), alvo)
	pl._msg("%s ascendeu!" % alvo.display_name, alvo.color)
	return true


func _zona(tipo: String, pos: Vector2, raio: float, dur: float, pw: float, s: Dictionary) -> bool:
	var z := {"tipo": tipo, "pos": pos, "raio": raio, "t": 0.0, "dur": dur, "pw": pw, "cor": s.color, "tick": 0.0, "passos": {}, "seed": randi()}
	zonas.append(z)
	var par := pl.get_parent()
	if tipo == "ruptura":
		FogoFx.ruptura(par, pos, raio, dur)
	elif tipo == "lanca":
		FogoFx.brasa_solar(par, pos, raio, dur)
	elif tipo == "caos":
		VentoFx.caos(par, pl, pos, raio, z)
	elif tipo == "sing":
		NaturezaFx.singularidade(par, pos, dur, raio)
	elif tipo == "silencio":
		LuzFx.silencio(par, pos, raio, dur)
	elif tipo == "genese":
		z["amigos"] = []
		NaturezaFx.genese(par, pos, raio, dur, func() -> Array: return z.amigos)
	else:
		SpellFx.ring(par, pos, raio, s.color, 0.6)
	return true


func _materia(pw: float) -> bool:
	var par := pl.get_parent()
	var dir := Iso.dir_vector(pl.facing).normalized()
	var g0 := Iso.to_grid(pl.global_position)
	var gd := (Iso.to_grid(pl.global_position + dir * 100.0) - g0).normalized()
	var lado := gd.orthogonal()
	var pes := []
	for i in range(-3, 4):
		var gp := g0 + gd * 3.2 + lado * (float(i) * 1.15)
		var p := Iso.to_screen(gp)
		if Actor.walkable.is_valid() and not Actor.walkable.call(p):
			continue
		var pil: Node2D = Pilar.new()
		pil.position = p
		par.add_child(pil)
		pes.append([i + 3, p])
		for m in _perto(p, 1.5):
			_dano(m, pw * 1.3, ["terra"])
			m.impor("atordoar", 1.2)
	NaturezaFx.colunas(par, pes, 10.0)
	return not pes.is_empty()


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
	# as ondas se fecham sobre os dois; quando cobrem os corpos, eles trocam de lugar
	AguaFx.transposicao(pl.get_parent(), pl, alvo)
	get_tree().create_timer(AguaFx.TROCA).timeout.connect(_trocar.bind(alvo, pw))
	return true


func _trocar(alvo, pw: float) -> void:   # sem tipo: o alvo pode ter sumido no meio
	if not is_instance_valid(pl) or pl.dead or not is_instance_valid(alvo) or alvo.dead:
		return
	var par := pl.get_parent()
	var a := pl.global_position
	var b: Vector2 = alvo.global_position
	pl.global_position = b
	if alvo is Monster:
		alvo.impor("mover", 0.0, 0.0, a)
	else:
		alvo.global_position = a
	pl.reset_physics_interpolation()
	alvo.reset_physics_interpolation()
	pl.camera.reset_smoothing()
	AguaFx.troca_feita(par, a, b, 3.5)
	get_tree().create_timer(AguaFx.ONDA - AguaFx.TROCA).timeout.connect(func():
		if not is_instance_valid(pl):
			return
		for m in _perto(b, 3.5):
			if not is_same(m, alvo):
				_dano(m, pw * 2.2, ["agua", "gelo"])
				if not m.dead and m.impor("congelar", 1.0):
					AguaFx._congelar(par, m, 1.0))


func _dizimo(aim: Vector2, s: Dictionary) -> bool:
	var m := _alvo_unico(aim, 9.0)
	if m == null:
		pl._msg("Nenhum alvo ao alcance")
		return false
	for e in elos:
		if e.m == m:
			return false
	var elo := {"m": m, "acc": 0.0, "tick": 0.0, "t": 0.0, "dur": DIZIMO_DUR, "fim": 0, "cor": s.color}
	elos.append(elo)
	pl.foe = m
	AguaFx.dizimo(pl.get_parent(), pl, m, elo)
	return true


# ------------------------------------------------------------ lançar
func lancar(id: String, s: Dictionary, aim: Vector2, pw: float) -> bool:
	match id.get_slice(":", 1):
		"fenda": return _fenda()
		"escudo": return _escudo(pw)
		"voar", "dragao", "coruja": return _voar()
		"refracao":
			prismas_t = 30.0
			_abre_prismas = true
			if not LuzFx.cristais_vivos(self):
				LuzFx.cristais(pl.get_parent(), pl, self)
			return true
		"morte": return _morte(pw, s)
		"silencio": return _zona("silencio", _aqui(aim, 7.0), 5.0, 12.0, pw, s)
		"ruina": return _ruina(aim, pw)
		"ruptura": return _zona("ruptura", _aqui(aim, 8.0), 4.0, 10.0, pw, s)
		"ascensao": return _ascensao()
		"cata": return _cata(pw, s)
		"colapso":
			colapso = {"t": 0.0, "pw": pw, "auto": pl.auto_cast, "s": s, "raio": 3.0}
			VentoFx.colapso(pl.get_parent(), pl, colapso)
			return true
		"caos": return _zona("caos", _aqui(aim, 8.0), 3.5, 6.0, pw, s)
		"aceleracao":
			pl.acel_t = 20.0
			VentoFx.aceleracao(pl.get_parent(), pl)
			return true
		"singularidade": return _zona("sing", _aqui(aim, 8.0), 7.0, 6.0, pw, s)
		"materia": return _materia(pw)
		"genese": return _zona("genese", _aqui(aim, 8.0), 4.0, 5.0, pw, s)
		"eco":
			pl.eco_t = 30.0
			AguaFx.eco(pl.get_parent(), pl)
			return true
		"transposicao": return _transposicao(aim, pw, s)
		"dizimo": return _dizimo(aim, s)
		"lanca": return _lanca(aim, pw, s)
		"renasc": return _renasc(pw, s)
	return false
