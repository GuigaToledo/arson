class_name WaveFx
extends RefCounted
## Efeitos de onda de choque usando GPU particles para performance máxima

const LightKit := preload("res://scripts/world/light_kit.gd")
const SpellArt := preload("res://scripts/world/spell_art.gd")


## Cria uma onda de choque radial com partículas GPU
static func shockwave(parent: Node, pos: Vector2, radius: float, col: Color, life: float = 0.6) -> GPUParticles2D:
	if not SpellArt.cabe_emissor():
		return null
	
	var p := GPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	p.amount = 10
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.texture = LightKit.radial()
	p.position = pos
	p.z_index = 5
	
	# Material de processamento GPU
	var mat := GPUParticlesProcessMaterial.new()
	mat.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.direction = Vector3(0, 0, 0)  # Emitem em todas direções
	mat.spread = 0
	mat.gravity = Vector3(0, 0, 0)  # Sem gravidade
	mat.initial_velocity_min = radius * 2
	mat.initial_velocity_max = radius * 6
	mat.scale_min = radius * 0.15
	mat.scale_max = radius * 0.4
	
	# Gradiente: branco -> cor (fade out)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1))
	grad.set_color(1, Color(col, 0.0))
	mat.color = grad
	
	p.process_material = mat
	
	parent.add_child(p)
	p.emitting = true
	
	p.get_tree().create_timer(life + 0.3).timeout.connect(func(): 
		if is_instance_valid(p):
			p.queue_free()
	)
	
	return p


## Cria um clarão branco rápido (flash) usando GPU
static func flash(parent: Node, pos: Vector2, col: Color, radius: float, size: float, alpha: float = 1.0) -> GPUParticles2D:
	if not SpellArt.cabe_emissor():
		return null
	
	var p := GPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	p.amount = 1
	p.lifetime = 0.1
	p.one_shot = true
	p.explosiveness = 1.0
	p.texture = LightKit.radial()
	p.position = pos
	p.z_index = 7
	
	var mat := GPUParticlesProcessMaterial.new()
	mat.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_POINT
	mat.direction = Vector3(0, 0, 0)
	mat.spread = 0
	mat.gravity = Vector3(0, 0, 0)
	mat.initial_velocity_min = 0
	mat.initial_velocity_max = 0
	mat.scale_min = radius
	mat.scale_max = radius
	
	var grad := Gradient.new()
	grad.set_color(0, Color(col, alpha))
	grad.set_color(1, Color(col, 0.0))
	mat.color = grad
	
	p.process_material = mat
	
	parent.add_child(p)
	p.emitting = true
	
	p.get_tree().create_timer(0.2).timeout.connect(func(): 
		if is_instance_valid(p):
			p.queue_free()
	)
	
	return p


## Cria partículas de runas (para melhoria 4 - rune no chão)
static func rune_particles(parent: Node, pos: Vector2, col: Color, amount: int = 12, life: float = 0.8) -> GPUParticles2D:
	if not SpellArt.cabe_emissor():
		return null
	
	var p := GPUParticles2D.new()
	SpellArt.contar_emissor(p)
	
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.texture = LightKit.radial()
	p.position = pos
	p.z_index = 6
	
	# Material de processamento GPU
	var mat := GPUParticlesProcessMaterial.new()
	mat.emission_shape = GPUParticlesProcessMaterial.EMISSION_SHAPE_SPHERE
	mat.direction = Vector3(0, -1, 0)  # Emitem para cima
	mat.spread = 180.0  # Espalham em todas direções
	mat.initial_velocity_min = 30.0
	mat.initial_velocity_max = 60.0
	mat.gravity = Vector3(0, -120.0, 0)  # Gravidade ascendente
	mat.scale_min = 0.05
	mat.scale_max = 0.15
	
	# Gradiente: cor principal -> transparente
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col, 0.0))
	mat.color = grad
	
	p.process_material = mat
	
	parent.add_child(p)
	p.emitting = true
	
	p.get_tree().create_timer(life + 0.5).timeout.connect(func(): 
		if is_instance_valid(p):
			p.queue_free()
	)
	
	return p