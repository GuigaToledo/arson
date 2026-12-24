extends Node2D
## Escolher onde erguer um criadouro ou uma plantação: o desenho acompanha o cursor (verde = pode, vermelho = não pode),
## o clique ergue, o botão direito ou Esc desiste. Sem class_name: quem usa faz preload.

const Construcoes := preload("res://scripts/game/construcoes.gd")
const Sitio := preload("res://scripts/world/sitio.gd")

var pl
var ilha: Node2D
var tipo := "criadouro"
var _fantasma: Node2D
var _aviso: Label
var _motivo := ""
var _g := Vector2.ZERO


func _ready() -> void:
	add_to_group("construindo")
	z_index = 40
	_fantasma = Sitio.new()
	_fantasma.tipo = tipo
	_fantasma.meia = Construcoes.KITS[tipo].meia
	_fantasma.fantasma = true
	add_child(_fantasma)
	var camada := CanvasLayer.new()
	camada.layer = 55
	add_child(camada)
	_aviso = UiKit.label("", 15, Color(1, 0.9, 0.6), true)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.offset_top = 96
	camada.add_child(_aviso)


func apontar(g: Vector2) -> void:
	_g = (g * 2.0).round() * 0.5
	_fantasma.position = Iso.to_screen(_g)
	_motivo = Construcoes.recusa(pl, ilha, tipo, _g)
	_fantasma.modulate = Color(0.65, 1.0, 0.6, 0.72) if _motivo == "" else Color(1.0, 0.35, 0.3, 0.6)
	_aviso.text = "%s: clique para erguer aqui · botão direito cancela%s" % [str(Construcoes.KITS[tipo].nome), "" if _motivo == "" else "\n" + _motivo]


func _process(_d: float) -> void:
	if pl == null or not is_instance_valid(pl) or pl.dead:
		queue_free()
		return
	apontar(Iso.to_grid(get_global_mouse_position()))


func _input(ev: InputEvent) -> void:
	var b := ev as InputEventMouseButton
	if ev.is_action_pressed("ui_cancel") or (b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT):
		get_viewport().set_input_as_handled()
		queue_free()
	elif b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		confirmar()


func confirmar() -> bool:
	if _motivo != "":
		pl._msg(_motivo, Color(1.0, 0.7, 0.5))
		return false
	Construcoes.erguer(pl, tipo, _g)
	pl._msg("%s de pé! Toque no portão para cuidar dele." % ("Criadouro" if tipo == "criadouro" else "Plantação"), Color(0.8, 0.95, 0.8))
	pl.facing = Iso.dir_from_vector(_fantasma.global_position - pl.global_position)
	pl.play_action("forge", 1.6)
	var p := CPUParticles2D.new()
	p.texture = LightKit.radial()
	p.one_shot = true
	p.emitting = true
	p.amount = 60
	p.lifetime = 1.3
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(210, 100)
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.gravity = Vector2(0, 40)
	p.initial_velocity_min = 15.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 0.10
	p.scale_amount_max = 0.32
	p.color = Color(0.45, 0.36, 0.26, 0.5)
	p.position = _fantasma.global_position
	ilha.entities.add_child(p)
	p.finished.connect(p.queue_free)
	queue_free()
	return true
