extends Node2D
## A planta do Espinho (Natureza, magia 1): nasce à frente de quem lançou, cospe espinhos no monstro mais
## próximo por 1 minuto e, se a magia for lançada de novo, seca e morre. Cada disparo causa um terço do
## dano do Espinho antigo. `com_dano = false` é só o desenho (planta de outro jogador).

const Fx := preload("res://scripts/world/fogo_fx.gd")
const PLANTA := preload("res://shaders/natureza_planta.gdshader")
const ESPINHO := preload("res://shaders/natureza_espinho.gdshader")
const FLORES := preload("res://assets/vf/magia/natureza_flores.png")

const VIDA := 60.0          # segundos
const CADENCIA := 0.6
const DANO := 1.0 / 3.0     # fração do poder da magia em cada disparo
const PRENDE_A_CADA := 5    # o efeito de Natureza (raízes) só a cada tantos disparos

var dono: Node2D
var poder := 0.0
var alcance := 6.0
var com_dano := true

var _t := 0.0
var _espera := 0.9
var _cospe := 0.0
var _morrendo := -1.0
var _disparos := 0
var _dir := Vector2(0.9, -0.3)
var _q: Node2D


func _ready() -> void:
	_q = Fx._quadro(self, Vector2.ZERO, PLANTA, Rect2(-95, -140, 190, 185), 0.0,
		{"flores": FLORES, "semente": randf() * 30.0}, 0)


func murchar() -> void:
	if _morrendo < 0.0:
		_morrendo = 0.0


func _alvo() -> Node2D:
	var melhor: Node2D = null
	var menor := alcance + 0.5
	if dono != null and "foe" in dono:
		var f = dono.foe
		if f != null and is_instance_valid(f) and not f.dead and Rules.gdist(global_position, f.global_position) <= menor:
			return f
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead:
			continue
		var d := Rules.gdist(global_position, m.global_position)
		if d < menor:
			menor = d
			melhor = m
	return melhor


func _process(delta: float) -> void:
	_t += delta
	if _q == null or not is_instance_valid(_q):
		queue_free()
		return
	if _morrendo < 0.0 and (_t >= VIDA or dono == null or not is_instance_valid(dono) or dono.dead):
		murchar()
	_cospe = maxf(0.0, _cospe - delta * 4.0)
	var mat := _q.material as ShaderMaterial
	if _morrendo >= 0.0:
		_morrendo += delta
		mat.set_shader_parameter("seca", clampf(_morrendo / 1.2, 0.0, 1.0))
		mat.set_shader_parameter("some", 1.0 - clampf((_morrendo - 1.6) / 1.0, 0.0, 1.0))
		if _morrendo >= 2.6:
			queue_free()
	else:
		_espera -= delta
		var alvo := _alvo()
		if alvo != null:
			var v := alvo.global_position + Vector2(0, -34) - (global_position + Vector2(0, -70))
			_dir = v.normalized()
			if _espera <= 0.0:
				_espera = CADENCIA
				_cuspir(alvo)
	mat.set_shader_parameter("dir", Vector2(_dir.x, -_dir.y))
	mat.set_shader_parameter("cospe", _cospe)


func _cuspir(alvo: Node2D) -> void:
	_cospe = 1.0
	_disparos += 1
	var pai := get_parent()
	var de := global_position + Vector2(0, -70)
	var ate := alvo.global_position + Vector2(randf_range(-10.0, 10.0), -34.0 + randf_range(-16.0, 16.0))
	var dir := (ate - de).normalized()
	var voo := clampf(de.distance_to(ate) / 900.0, 0.08, 0.35)
	var q := Fx._quadro(pai, de, ESPINHO, Fx._quad(80, 80), voo, {"dir": Vector2(dir.x, -dir.y), "flores": FLORES}, 6)
	q.mover = func(t: float):
		q.position = de.lerp(ate, clampf(t / voo, 0.0, 1.0))
	var numero := _disparos
	get_tree().create_timer(voo).timeout.connect(func():
		if not is_instance_valid(pai):
			return
		preload("res://scripts/world/natureza_fx.gd").golpe(pai, ate, dir)
		if com_dano and is_instance_valid(alvo) and not alvo.dead and dono != null and is_instance_valid(dono):
			var p := poder * DANO
			alvo.take_damage(Rules.roll(p, float(alvo.info.def)), dono, false, ["natureza"])
			if numero % PRENDE_A_CADA == 0:
				alvo.apply_effect("natureza", p, dono, false))
