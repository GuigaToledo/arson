extends Summon
## Colosso da Fusão Profana (Necromancer): todas as invocações viram um corpo só, com a vida e a força somadas, e a marretada dos
## dois punhos fere em área. Enquanto ele vive elas ficam guardadas, fora do mundo; quando acaba ou cai, voltam curadas em volta
## dele. Quem cria é game/necro_prim.gd. Sem class_name: quem usa faz preload ou load.

const Fx2 := preload("res://scripts/world/necro_prim2_fx.gd")
const CORPO := "res://assets/summons/colosso/sprites.json"
const COR := Color(0.70, 0.30, 1.0)
const GOLPE := 0.95
const HIT := 0.58                  # os punhos batem no chão
const ALCANCE := 3.2               # quadrados em volta dos punhos
const GOLPE_X := 0.65               # da força somada, em cada marretada
const NASCE := 1.25

var membros: Array = []
var reforco := 1.0
var dura := 25.0
var _soma := 0.0
var _idade := 0.0
var _acabou := false


static func criar(dono, lista: Array, up: int, tempo: float) -> Summon:
	if not FileAccess.file_exists(CORPO):
		return null
	var c = load("res://scripts/game/colosso.gd").new()
	c.owner_p = dono
	c.els = [dono.elem_a()]
	c.display_name = "Colosso Profano"
	c.color = COR
	c.body_path = CORPO
	c.quieto = true
	c.perto = 2.3
	c.membros = lista
	c.reforco = 1.0 + 0.06 * up
	c.dura = tempo
	return c


static func forca_de(a) -> float:
	return float(a.power()) if is_instance_valid(a) and a.has_method("power") else 0.0


func _recalc() -> void:
	var antes := max_hp
	_soma = 0.0
	var vida := 0.0
	for a in membros:
		if is_instance_valid(a):
			_soma += forca_de(a)
			vida += float(a.max_hp)
	max_hp = maxf(500.0, vida)
	if antes > 0.0 and antes != max_hp:
		hp = hp * max_hp / antes


func power() -> float:
	return _soma * reforco


func efeitos() -> Array:
	return []


func _ready() -> void:
	for a in membros:
		_guardar(a)
	super()
	visual.scale = Vector2.ONE * 0.5
	visual.modulate.a = 0.0
	if _aura != null:
		_aura.queue_free()
		_aura = null
	visual.corpo_extra = visual.body_item
	visual.ritmo_extra = {"golpe": 6.0 / GOLPE}
	visual.ritmo_corpo = {"idle": 1.0, "walk": 7.0}
	_ocupada = NASCE + 0.35
	var tw := create_tween()
	tw.tween_interval(NASCE * 0.8)
	tw.tween_property(visual, "modulate:a", 1.0, 0.22)
	tw.parallel().tween_property(visual, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _guardar(a) -> void:
	if not is_instance_valid(a):
		return
	a.set_meta("fundida", true)
	a.visible = false
	a.process_mode = Node.PROCESS_MODE_DISABLED
	a.remove_from_group("summons")


## Devolve as invocações, curadas e em volta de onde ele estava.
func _soltar() -> void:
	var l := membros
	membros = []
	for i in l.size():
		var a = l[i]
		if not is_instance_valid(a) or not a.has_meta("fundida"):
			continue
		a.remove_meta("fundida")
		a.process_mode = Node.PROCESS_MODE_INHERIT
		a.visible = true
		if a.dead or not a.is_inside_tree():
			continue
		a.add_to_group("summons")
		a.hp = a.max_hp
		var onde := global_position + Vector2.from_angle(TAU * i / l.size()) * Vector2(120, 60) if is_inside_tree() else Vector2(a.global_position)
		a.global_position = onde if not Actor.walkable.is_valid() or Actor.walkable.call(onde) else (global_position if is_inside_tree() else onde)


func _exit_tree() -> void:
	_soltar()
	super()


## Acabou o tempo (ou o dono): o corpo desaba em ossos.
func desfazer() -> void:
	if _acabou:
		return
	_acabou = true
	dead = true
	Fx2.desaba(get_parent(), global_position)
	_soltar()
	var tw := create_tween()
	tw.tween_property(visual, "modulate:a", 0.0, 0.25)
	tw.tween_callback(queue_free)


func _die() -> void:
	desfazer()


func _physics_process(delta: float) -> void:
	super(delta)
	if puppet or _acabou:
		return
	_idade += delta
	if not is_instance_valid(owner_p) or owner_p.dead or owner_p.get_parent() != get_parent() or _idade >= dura:
		desfazer()
		return
	if _idade > NASCE + 0.6:           # o peito respira
		visual.scale = Vector2(1.0, 1.0 + 0.012 * sin(_idade * 3.0))


## Marretada com os dois punhos: fere todos em volta de onde eles batem.
func _strike() -> void:
	var r := NecroEstados.ritmo(self)
	_atk_cd = GOLPE + 0.15
	_ocupada = GOLPE
	visual.ritmo_extra["golpe"] = 6.0 / GOLPE * r
	var alvo := foe
	play_action("golpe", GOLPE)
	await get_tree().create_timer(HIT / r).timeout
	if dead or not is_inside_tree():
		return
	var v := Iso.dir_vector(facing).normalized() * 95.0
	if _ok(alvo):
		v = (alvo.global_position - global_position).limit_length(110.0)
	var c := global_position + v
	Fx2.marretada(get_parent(), c)
	for m in _monsters():
		if _ok(m) and Rules.gdist(c, m.global_position) <= ALCANCE + maxf(0.0, float(m.info.get("scale", 1.0)) - 1.0) * 0.35:
			m.take_damage(Rules.roll(power() * GOLPE_X, float(m.info.def)), self)
