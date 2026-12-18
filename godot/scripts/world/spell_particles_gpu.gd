class_name SpellParticlesGPU
extends RefCounted
## Partículas GPU para efeitos de magia.
## Usado para melhorias (upgrade_fx) e efeitos que precisam de performance.
## Alternativa mais eficiente a CPUParticles2D.

const SpellArt := preload("res://scripts/world/spell_art.gd")
const Settings := preload("res://scripts/game/settings.gd")
const SpellFx := preload("res://scripts/world/spell_fx.gd")

static var _radial_tex: Texture2D

## Cria uma textura radial compartilhada (mismo que LightKit.radial())
static func _get_radial_texture() -> Texture2D:
	if _radial_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.35, Color(0.55, 0.55, 0.55, 0.55))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 256
		t.height = 256
		_radial_tex = t
	return _radial_tex


## Cria partículas GPU para faíscas (melhoria 3)
## Mais eficiente que CPUParticles2D para muitas partículas simultâneas
static func sparks(parent: Node, pos: Vector2, amount: int, speed: float, life: float, 
		col_start: Color, col_end: Color, gravity: float = -160.0) -> GPUParticles2D:
	
	if not SpellArt.cabe_emissor():
		return null
	
	var p := GPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	# Configurações básicas
	p.amount = maxi(2, int(amount * (1.0 + 0.25 * SpellArt.boost) * (0.6 if SpellArt.MOBILE else 1.0)))
	if Settings.modo60():
		p.amount = maxi(1, p.amount / 2)
	
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.9
	p.texture = _get_radial_texture()
	p.position = pos
	p.z_index = 5
	
	# Material de processamento
	var mat := GPUParticlesProcessMaterial.new()
	mat.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.direction = Vector3(0, -1, 0)  # Emitem para cima
	mat.spread = 180.0  # Espalham em todas direções
	mat.initial_velocity_min = speed * 0.5
	mat.initial_velocity_max = speed
	mat.gravity = Vector3(0, gravity, 0)  # Gravidade (negativo = subindo)
	mat.scale_min = 0.03
	mat.scale_max = 0.07
	
	# Gradiente de cor
	var grad := Gradient.new()
	grad.set_color(0, col_start)
	grad.set_color(1, col_end)
	mat.color = grad
	
	p.process_material = mat
	
	parent.add_child(p)
	p.emitting = true
	
	# Limpa depois do tempo
	p.get_tree().create_timer(life + 0.5).timeout.connect(func(): p.queue_free())
	
	return p


## Cria uma GPU particle burst para ondas de choque (melhoria 5)
static func shockwave(parent: Node, pos: Vector2, radius: float, life: float, col: Color) -> GPUParticles2D:
	if not SpellArt.cabe_emissor():
		return null
	
	var p := GPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	p.amount = 15
	p.lifetime = life
	p.one_shot = true
	p.texture = _get_radial_texture()
	p.position = pos
	p.z_index = 5
	
	var mat := GPUParticlesProcessMaterial.new()
	mat.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_POINT
	mat.direction = Vector3(0, 0, 0)
	mat.spread = 0
	mat.initial_velocity_min = radius * 5
	mat.initial_velocity_max = radius * 10
	mat.scale_min = radius * 0.1
	mat.scale_max = radius * 0.3
	
	# Cor branca com alpha decrescente
	var grad := Gradient.new()
	grad.set_color(0, Color(col, 1.0))
	grad.set_color(1, Color(col, 0.0))
	mat.color = grad
	
	p.process_material = mat
	
	parent.add_child(p)
	p.emitting = true
	
	p.get_tree().create_timer(life + 0.5).timeout.connect(func(): p.queue_free())
	
	return p


## Cria partículas 2D simples para anéis (melhoria 1-2)
## Usa CPU para animação circular mais precisa
static func ring_particles(parent: Node, pos: Vector2, amount: int, radius: float, 
		col: Color, life: float) -> CPUParticles2D:
	
	if not SpellArt.cabe_emissor():
		return null
	
	var p := CPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.8
	p.texture = _get_radial_texture()
	p.position = pos
	p.z_index = 5
	
	p.material = SpellFx._add_mat()
	p.direction = Vector2.UP
	p.spread = 360.0  # Todos os sentidos (animação circular no script)
	p.gravity = Vector2(0, 0)  # Sem gravidade para anéis
	p.initial_velocity_min = radius * 2
	p.initial_velocity_max = radius * 4
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.1
	
	# Cor sólida
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col, 0.0))
	p.color_ramp = grad
	
	parent.add_child(p)
	p.emitting = true
	
	p.get_tree().create_timer(life + 0.5).timeout.connect(func(): p.queue_free())
	
	return p


## Cria um emissor GPU global compartilhado para faíscas em combo
## Reutiliza o mesmo nó para várias chamadas (performance máximo)
class_name SparkField
extends Node2D
var _material: GPUParticlesProcessMaterial
var _texture: Texture2D

func _init():
	_texture = SpellParticlesGPU._get_radial_texture()
	_material = GPUParticlesProcessMaterial.new()
	_material.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_RECTANGLE
	_material.spread = 180.0
	_material.gravity = Vector3(0, -160.0)
	
	var p := GPUParticles2D.new()
	p.texture = _texture
	p.process_material = _material
	p.amount = 50
	p.lifetime = 1.0
	p.one_shot = true
	p.z_index = 5
	add_child(p)
	_emitter = p

static var _emitter: GPUParticles2D

func _ready():
	if _emitter == null:
		_emitter = GPUParticles2D.new()
		_emitter.texture = SpellParticlesGPU._get_radial_texture()
		_emitter.process_material = GPUParticlesProcessMaterial.new()
		_emitter.process_material.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_SPHERE
		_emitter.process_material.gravity = Vector3(0, -160.0)
		_emitter.amount = 100
		_emitter.lifetime = 1.0
		_emitter.one_shot = true
		_emitter.z_index = 5
		add_child(_emitter)

func emit(pos: Vector2, col: Color, amount: int = 30, speed: float = 90.0):
	global_position = pos
	_emitter.process_material.color = Gradient.new()
	_emitter.process_material.color.set_color(0, col.lightened(0.5))
	_emitter.process_material.color.set_color(1, col)
	_emitter.amount = amount
	_emitter.emitting = true