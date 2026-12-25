extends Node
## Montaria do Necromancer: o dragão esqueleto. Ocupa o lugar da nuvem de world/nuvem_voadora.gd (mesmo nome de nó e mesmas chamadas),
## que escolhe entre os dois. O corpo tem duas folhas: a de trás inteira e a da frente com o que passa por cima de quem monta (asa,
## pescoço e chifres do lado de cá). Folhas: ferramentas/sprites3d/necro_pecas2.py (linha = direção, coluna = batida da asa).
## Sem class_name: use preload.

const Fx2 := preload("res://scripts/world/necro_prim2_fx.gd")
const TRAS := "res://assets/vf/magia/necro_dragao.webp"
const FRENTE := "res://assets/vf/magia/necro_dragaof.webp"
const SELA := Vector2(168, 126)    # no quadro de 336 x 280
const K := 0.95
const ASSENTO := 9.0               # a sela fica isto abaixo da origem de quem está sentado (px)
const ASSENTO_MONTADO := -10.0     # o mesmo na pose de montar, com uma perna de cada lado
const SENTA := 0.30
const SUBIDA := -88.0              # as garras ficam acima do chão

var dono: Actor
var ergue := false                 # jogador da rede: aqui não há prim_ctl para erguer o corpo
var _t := 0.0
var _fase := 0.0
var _dir := 0.0                    # em oitavos de volta, sentido horário a partir da direita
var _tras: Sprite2D
var _frente: Sprite2D
var _sombra: Sprite2D
var _cena: Node2D
var _antes := Vector2.ZERO
var _vel := Vector2.ZERO
var _incl := 0.0


func _ready() -> void:
	_antes = dono.global_position
	_dir = float(Iso.DIRS.find(dono.facing)) if Iso.DIRS.has(dono.facing) else 2.0
	_tras = _folha(TRAS)
	_tras.show_behind_parent = true
	dono.visual.add_child(_tras)
	_frente = _folha(FRENTE)
	dono.visual.add_child(_frente)
	_sombra = _folha(TRAS)             # a silhueta do bicho no chão
	_sombra.modulate = Color(0, 0, 0, 0.0)
	_sombra.scale = Vector2(K, K * 0.55)
	_sombra.offset = -Vector2(168, 150)
	_sombra.z_index = -1
	dono.get_parent().add_child(_sombra)
	_cena = Fx2.montaria(dono.get_parent(), dono)
	_sem_sombra(true)


static func _folha(caminho: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(caminho)
	s.hframes = 8
	s.vframes = 8
	s.centered = false
	s.offset = -SELA
	s.scale = Vector2.ONE * K
	s.modulate.a = 0.0
	return s


func _sem_sombra(liga: bool) -> void:
	dono.body_colors["sem_sombra"] = liga
	if dono.visual.layers.has(-1):
		dono.visual.layers[-1].body_colors["sem_sombra"] = liga
		dono.visual.layers[-1].queue_redraw()


func _process(d: float) -> void:
	if d <= 0.0 or not is_instance_valid(dono) or not is_instance_valid(_sombra):
		return
	_t += d
	var vis := dono.visual
	var andou := dono.global_position - _antes
	_antes = dono.global_position
	if andou.length() > 160.0:
		andou = Vector2.ZERO
	var vel_antes := _vel
	_vel = _vel.lerp(andou / d, 1.0 - exp(-d * 12.0))
	if ergue:
		vis.position.y = lerpf(vis.position.y, SUBIDA, minf(1.0, d * 8.0))
	var quer := _dir
	if _vel.length() > 25.0 and dono.anim != "cast":
		quer = _vel.angle() / TAU * 8.0
	elif Iso.DIRS.has(dono.facing):
		quer = float(Iso.DIRS.find(dono.facing))
	_dir = fposmod(_dir + (fposmod(quer - _dir + 4.0, 8.0) - 4.0) * (1.0 - exp(-d * 11.0)), 8.0)
	var lado := roundi(_dir) % 8
	vis.montado = true
	vis.sentado = lado * 2.0 if _t >= SENTA else -1.0
	var ac := (_vel.x - vel_antes.x) / d / 234.0
	_incl = lerpf(_incl, clampf(ac * 0.06, -0.14, 0.14), 1.0 - exp(-d * 6.0))
	vis.rotation = -_incl if _t >= SENTA else 0.0
	# sobe batendo forte; em movimento bate mais rápido que parado no ar
	var antes_f := _fase
	_fase += d * (15.0 if _t < 0.9 else (11.5 if _vel.length() > 40.0 else 8.5))
	var q := int(_fase) % 8
	var na := clampf((_t - 0.12) / 0.35, 0.0, 1.0)
	for s in [_tras, _frente]:
		s.frame = lado * 8 + q
		s.position = Vector2(0, ASSENTO_MONTADO if vis.cavalga() else ASSENTO)
		s.scale = Vector2.ONE * K * (0.6 + 0.4 * na)
		s.modulate.a = na
	if _frente.get_index() != vis.get_child_count() - 1:
		vis.move_child(_frente, -1)
	_sombra.frame = lado * 8 + q
	_sombra.position = dono.global_position
	_sombra.visible = vis.visible and dono.visible and not dono.no_alto
	_sombra.modulate.a = 0.42 * na
	if is_instance_valid(_cena):
		_cena.visible = vis.visible and dono.visible
		_cena.altura = -vis.position.y / 234.0
		_cena.vel = _vel / 234.0
		if int(antes_f / 8.0) != int(_fase / 8.0):
			_cena.bateu()


## O dragão desmonta em ossos e devolve o corpo ao chão.
func dispensar() -> void:
	if is_queued_for_deletion():
		return
	if dono.get_parent() != null and dono.is_inside_tree():
		Fx2.desmonta(dono.get_parent(), dono.global_position, -dono.visual.position.y / 234.0)
	if ergue:
		dono.visual.create_tween().tween_property(dono.visual, "position:y", 0.0, 0.25)
	name = "NuvemIndo"
	queue_free()


func _exit_tree() -> void:
	for n in [_tras, _frente, _sombra, _cena]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(dono) and is_instance_valid(dono.visual):
		dono.visual.sentado = -1.0
		dono.visual.montado = false
		dono.visual.rotation = 0.0
		_sem_sombra(false)
	queue_free()
