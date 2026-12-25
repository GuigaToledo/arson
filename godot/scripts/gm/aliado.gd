extends Summon
## Criatura aliada (GM): um monstro do jogo lutando ao lado do jogador. Usa a mesma cabeça das
## invocações (segue o dono, ataca o que ele mira, apanha dos monstros), com o corpo, o nome e a
## força do monstro escolhido. Não ocupa vaga de invocação e existe só neste jogo.
## Regra do dono do jogo (2026-12-23): quem é dominado ou vira invocação mantém as próprias magias e poderes
## (habilidades, tiro à distância, veneno do golpe, regeneração e, nos chefes, o golpe especial e as fases).
## Sem class_name: quem usa faz preload.

const PoderesFx := preload("res://scripts/game/poderes_fx.gd")
const BossGolpes := preload("res://scripts/game/boss_golpes.gd")
const BossPhases := preload("res://scripts/game/boss_phases.gd")

var tipo := ""
var nivel := 1                    # do monstro que ele era: o Necromancer guarda os de maior nível
var vida_total := 100.0
var forca := 10.0
var tamanho := 1.0
# o que os golpes dos chefes esperam encontrar em quem os usa (boss_golpes.gd, boss_phases.gd)
var info := {}
var mtype: String:
	get:
		return tipo
var boss := false
var fase := 1
var reservas: Array = []
var cor_aviso := Color(0.62, 0.35, 1.0)
var _busy: float:
	get:
		return _ocupada
	set(v):
		_ocupada = v
var _buff_t := 0.0
var _golpe_cd := BossGolpes.PRIMEIRO
var _fase_cd := 0.0
var _recargas := {}               # posição da habilidade -> segundos que faltam
var _ver_t := 0.0


## null se o tipo não existe ou não tem desenho próprio.
static func criar(dono: Player, t: String) -> Summon:
	if not Monster.TYPES.has(t):
		return null
	var info: Dictionary = Monster.TYPES[t]
	var corpo := str(info.get("sprite", ""))
	if corpo == "" or not FileAccess.file_exists(corpo) or info.get("dummy", false):
		return null
	return _montar(load("res://scripts/gm/aliado.gd").new(), dono, t)


## bicho: os dados do monstro capturado, no nível que ele tinha; sem isso, os do tipo.
static func _montar(a, dono: Player, t: String, bicho := {}) -> Summon:
	var info: Dictionary = Monster.TYPES[t] if bicho.is_empty() else bicho
	var corpo := str(info.get("sprite", ""))
	a.tipo = t
	a.info = info.duplicate()
	a.nivel = int(info.get("nivel", 1))
	a.boss = bool(info.get("chefe", false))
	a.owner_p = dono
	a.els = [dono.elem_a()]
	a.display_name = "%s aliado" % str(info.name)
	a.color = Color(0.55, 1.0, 0.65)
	a.body_path = corpo
	a.body_colors = (info.get("colors", {}) as Dictionary).duplicate()
	a.vida_total = maxf(200.0, float(info.hp) * 2.0)
	a.forca = maxf(20.0, float(info.atk) * 4.0)
	a.tamanho = float(info.get("scale", 1.0))
	a.walk_speed = 165.0
	a.run_speed = 330.0
	return a


func _recalc() -> void:
	var antes := max_hp
	max_hp = vida_total * (1.0 + _sombrio("osso") / 100.0)
	if antes > 0.0 and antes != max_hp:
		hp = hp * max_hp / antes


func power() -> float:
	return forca * (1.0 + _sombrio("sombra") / 100.0)


func _ready() -> void:
	super()
	visual.scale = Vector2.ONE * tamanho
	info["scale"] = tamanho
	if _aura != null:
		_aura.queue_free()
		_aura = null


func _physics_process(delta: float) -> void:
	if not puppet and not dead and golpe.is_empty() and is_instance_valid(owner_p):
		_poderes(delta * NecroEstados.ritmo(self))
	super(delta)


func _poderes(delta: float) -> void:
	for k in _recargas:
		_recargas[k] -= delta
	_buff_t -= delta
	_golpe_cd -= delta
	_fase_cd -= delta
	if info.has("regen") and hp < max_hp:
		hp = minf(max_hp, hp + max_hp * float(info.regen) * delta)
	if boss:
		fase = BossPhases.fase_de(hp, max_hp)
	if _ocupada > 0.0 or not _ok(foe):
		return
	var dist := Rules.gdist(global_position, foe.global_position)
	var ve := Rules.has_sight(global_position, foe.global_position)
	if info.has("proj"):
		perto = maxf(1.3, float(info.range) * 0.85) if ve else 1.3
	if boss and _golpe_cd <= 0.0 and dist <= BossGolpes.ALCANCE and ve:
		var g := BossGolpes.golpe_de(tipo)
		_golpe_cd = float(BossGolpes.ESPERA[fase - 1])
		if not g.is_empty():
			BossGolpes.usar(self, g, foe)
			return
	if boss and fase >= 2 and _fase_cd <= 0.0 and dist <= BossGolpes.ALCANCE:
		_fase_cd = BossPhases.ESPERA_3 if fase >= 3 else BossPhases.ESPERA_2
		BossPhases.soltar(self)
		return
	_habilidade(dist, ve)


## As mesmas condições de Monster._skill, com os monstros como alvo.
func _habilidade(dist: float, ve: bool) -> void:
	var lista: Array = info.get("habilidades", [])
	for i in lista.size():
		if float(_recargas.get(i, 0.0)) > 0.0:
			continue
		var s: Dictionary = lista[i]
		var da := false
		match str(s.tipo):
			"salto":
				da = ve and dist >= 1.6 and dist <= float(s.get("alcance", 4.0))
			"onda":
				da = dist <= float(s.get("raio", 2.0))
			"disparo":
				da = ve and dist <= float(s.get("alcance", 6.0)) and dist >= 1.0
			"dreno":
				da = ve and dist <= float(s.get("alcance", 4.0))
			"cura":
				da = _quem_curar() != null
			"uivo":
				da = _buff_t <= 0.0
		if da:
			_recargas[i] = float(s.get("cd", 6.0))
			_usar(s)
			return


func _usar(s: Dictionary) -> void:
	var cor := Color.html(str(s.get("cor", "#ffd27a")))
	var alvo := foe
	var tema := PoderesFx.tema(self, s)
	facing = Iso.dir_from_vector(alvo.global_position - global_position)
	CombatText.add(global_position + Vector2(0, -96.0 * tamanho), str(s.get("nome", "")), cor)
	match str(s.tipo):
		"salto":
			play_action("attack", 0.5)
			_ocupada = 1.0
			var vai: Vector2 = alvo.global_position - global_position
			var fim: Vector2 = global_position + vai.limit_length(maxf(0.0, vai.length() - 20.0)).limit_length(190.0)
			if walkable.is_valid() and not walkable.call(fim):
				fim = global_position
			var tw := create_tween()
			tw.tween_interval(0.3)
			tw.tween_property(self, "global_position", fim, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.parallel().tween_method(func(k: float): visual.position.y = -sin(k * PI) * 46.0, 0.0, 1.0, 0.55)
			tw.tween_callback(func():
				if dead:
					return
				visual.position.y = 0.0
				SpellArt.impact(get_parent(), global_position, "terra", tamanho > 1.4)
				if boss:
					PoderesFx.BossMagia.explodir(get_parent(), global_position, 1.6, tipo)
				for m in _monstros_perto(global_position, 1.6):
					_ferir(m, float(s.get("poder", 1.5)), s))
		"onda":
			play_action("attack", 0.6)
			_ocupada = 0.55
			get_tree().create_timer(0.3).timeout.connect(func():
				if not is_instance_valid(self) or dead or not is_inside_tree():
					return
				var r := float(s.get("raio", 2.0))
				PoderesFx.estouro(self, global_position, r, tema)
				for m in _monstros_perto(global_position, r):
					_ferir(m, float(s.get("poder", 1.3)), s))
		"disparo":
			play_action("attack", 0.45)
			_ocupada = 0.35
			var pel := tema if tema != "vento" else "terra"
			SpellArt.projectile(get_parent(), global_position, alvo, pel, float(s.get("tamanho", 1.0)) > 1.5, [pel], _acertou.bind(alvo, s, tema), float(s.get("vel", 360.0)))
		"dreno":
			play_action("attack", 0.5)
			_ocupada = 0.45
			PoderesFx.dreno(self, alvo, cor)
			if boss:
				PoderesFx.BossMagia.explodir(get_parent(), alvo.global_position, 0.7, tipo)
			_ferir(alvo, float(s.get("poder", 1.0)), s)
			heal(power() * float(s.get("poder", 1.0)) * 0.7)
		"cura":
			play_action("cast", 0.6)
			_ocupada = 0.5
			var ferido = _quem_curar()
			if ferido is Player:
				ferido._heal(minf(power() * 2.0, ferido.max_hp * 0.1))
			elif ferido != null:
				ferido.heal(ferido.max_hp * float(s.get("poder", 0.25)))
			if ferido != null:
				SpellArt.light(get_parent(), "heal", ferido.global_position)
		"uivo":
			play_action("cast", 0.7)
			_ocupada = 0.6
			PoderesFx.urro(self, cor)
			if boss:
				PoderesFx.BossMagia.explodir(get_parent(), global_position, 1.2 * tamanho, tipo)
			for o in get_tree().get_nodes_in_group("summons"):
				if o.get("tipo") == tipo and not o.dead and Rules.gdist(global_position, o.global_position) <= 7.0:
					o._buff_t = float(s.get("dur", 8.0))


func _acertou(alvo, s: Dictionary, tema: String) -> void:
	if dead or alvo == null or not is_instance_valid(alvo) or not is_inside_tree():
		return
	var area := float(s.get("area", 0.0))
	if area > 0.0:
		PoderesFx.estouro(self, alvo.global_position, area, tema)
		for m in _monstros_perto(alvo.global_position, area):
			_ferir(m, float(s.get("poder", 1.2)), s)
	else:
		if tema not in ["fogo", "gelo", "raio", "agua", "terra", "natureza"]:
			PoderesFx.estouro(self, alvo.global_position, 0.6, tema)
		_ferir(alvo, float(s.get("poder", 1.2)), s)


## Companheiro mais ferido por perto (abaixo de 70%): invocações do mesmo dono ou o próprio dono.
func _quem_curar() -> Node2D:
	var melhor: Node2D = null
	var menos := 0.7
	for o in get_tree().get_nodes_in_group("summons") + [owner_p]:
		if o.dead or (o != owner_p and (not o is Summon or o.owner_p != owner_p)) or Rules.gdist(global_position, o.global_position) > 6.0:
			continue
		var v: float = float(o.hp) / maxf(1.0, float(o.max_hp))
		if v < menos:
			menos = v
			melhor = o
	return melhor


func _monstros_perto(onde: Vector2, r: float) -> Array:
	return _monsters().filter(func(m): return _ok(m) and Rules.gdist(onde, m.global_position) <= r)


## Dano e efeito de um poder do monstro num inimigo.
func _ferir(m, mult: float, s: Dictionary) -> void:
	if dead or not _ok(m):
		return
	m.take_damage(Rules.roll(power() * mult * (1.25 if _buff_t > 0.0 else 1.0), float(m.info.def)), self)
	_efeito(m, s.get("efeito", {}))


## O que o efeito faz no jogador, traduzido para o monstro (passa pela rede e respeita a recarga de controle).
const EFEITOS := {"veneno": ["natureza", false], "preso": ["natureza", true], "lento": ["gelo", false], "atordoado": ["terra", true]}


func _efeito(m, ef: Dictionary) -> void:
	if ef.is_empty() or not _ok(m) or not EFEITOS.has(str(ef.tipo)) or randf() >= float(ef.get("chance", 1.0)):
		return
	var e: Array = EFEITOS[str(ef.tipo)]
	m.apply_effect(e[0], power(), self, e[1])


## Estouro do círculo no chão (golpes dos chefes).
func _atingir_aviso(at: Vector2, r: float, s: Dictionary = {}) -> void:
	if dead or not is_inside_tree():
		return
	for m in _monstros_perto(at, r):
		_ferir(m, float(s.get("poder", 1.2)), s)


func _roar_fx(cor: Color) -> void:
	PoderesFx.urro(self, cor)


## Quem atira continua atirando. Devolve falso se ele luta corpo a corpo.
func _atirar() -> bool:
	if not info.has("proj"):
		return false
	_atk_cd = clampf(float(info.aspd), 0.9, 1.6)
	play_action("attack", 0.4)
	SpellArt.projectile(get_parent(), global_position, foe, PoderesFx.tiro(self), false, [], _ferir.bind(foe, 1.0, {"efeito": info.get("efeito_ataque", {})}), 380.0)
	return true


func _strike() -> void:
	if _atirar():
		return
	_efeito(foe, info.get("efeito_ataque", {}))
	super()
