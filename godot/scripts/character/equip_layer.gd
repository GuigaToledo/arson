class_name EquipLayer
extends Node2D
## Uma camada visual do personagem (corpo-base ou um slot de equipamento).
## Com SpriteFrames no item, toca o sprite certo para direção/animação;
## sem SpriteFrames, usa a arte provisória.

var slot := -1  ## -1 = corpo-base
var item: EquipmentItem
var body_colors: Dictionary = {}
var _pose: Dictionary = {}
var _sprite: AnimatedSprite2D
var _light: PointLight2D
## Item vestido num corpo renderizado: camada 3D do estilo do item (parte principal pintada com a
## cor do item e detalhe com a cor de destaque), tocando o mesmo quadro do corpo.
var _lay: EquipmentItem
var _lay_spr: AnimatedSprite2D
var _lay_ac: EquipmentItem
var _lay_ac_spr: AnimatedSprite2D
const Classe := preload("res://scripts/equipment/item_classe.gd")
const BolsaFx := preload("res://scripts/character/bolsa_fx.gd")
var _fx: Node2D      # efeitos da bolsa das costas
## Folha em uso (as dos conjuntos por classe chegam depois: conferir() troca quando chegam).
var _veio := ""
## Armadura toda do mesmo conjunto: 1 = a folha única está chegando (usa as peças do nível 1), 2 = ela já desenha esta peça.
var inteiro := 0


## Personagens ficam na máscara de luz 2: só as luzes grandes (aura do herói, lampiões, fogueira)
## os iluminam. As luzes pequenas (portas, cajados, efeitos) iluminam só o chão (mais leve).
func _enter_tree() -> void:
	light_mask = 2


func set_item(it: EquipmentItem) -> void:
	item = it
	if _sprite:
		_sprite.queue_free()
		_sprite = null
	if _light:
		_light.queue_free()
		_light = null
	for sp in [_lay_spr, _lay_ac_spr]:
		if sp:
			sp.queue_free()
	if _fx != null:
		_fx.soltar()
		_fx = null
	_lay_spr = null
	_lay_ac_spr = null
	_lay = null
	_lay_ac = null
	_veio = ""
	if item and item.sprite_frames and slot != CharacterVisual.CAPE_FRONT:
		_sprite = AnimatedSprite2D.new()
		_sprite.sprite_frames = item.sprite_frames
		if item.sprite_frames.has_meta("claro"):
			var q: Vector2 = item.sprite_frames.get_meta("claro")
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/bicho_claro.gdshader")
			m.set_shader_parameter("base", q.x)
			m.set_shader_parameter("luz", q.y)
			_sprite.material = m
		_sprite.centered = true
		_sprite.offset = item.anchor
		_sprite.scale = Vector2.ONE * item.sprite_scale
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # o corpo tem pontos de sobra: de longe não serrilha
		add_child(_sprite)
	if slot == -1 and item and item.sprite_frames:
		body_colors["sprite_body"] = true
	if slot >= 0 and slot != CharacterVisual.CAPE_FRONT and item and inteiro < 2 and body_colors.get("sprite_body", false):
		var dono := get_parent() as CharacterVisual
		var c := camada(item, dono != null and dono.com_escudo(), inteiro == 1, dono != null and dono.retrato)
		if not c.is_empty():
			_veio = str(c[0])
			_lay = Actor.sprite_body(c[0])
			_lay_ac = Actor.sprite_body(c[0], "_ac")
			_lay_spr = _layer_sprite(_lay, c[1])
			_lay_ac_spr = _layer_sprite(_lay_ac, c[2])
			var p: Array = Classe.partes(String(item.id)) if slot == EquipSlot.Slot.BACKPACK else []
			if _lay_spr != null and not p.is_empty() and BolsaFx.tem(p[0]):
				var f: Dictionary = Classe.ficha_da_faixa(p[0], p[1])
				var luz := Color(str(f.brilho))
				_fx = BolsaFx.new()
				_fx.definir(p[0], p[1], luz if luz.get_luminance() > 0.02 else Color(str(f.detalhe)).lightened(0.3), _lay_spr)
				_fx.montar(self)
	if item and item.glow > 0.0 and slot != CharacterVisual.CAPE_FRONT:
		_light = LightKit.make(item.placeholder_accent, item.glow, 0.35, false, 0.15)
		add_child(_light)
	visible = slot == -1 or item != null
	queue_redraw()


const CORPO_ESCUDO := "res://assets/personagens/base_escudo/sprites.json"


## O item da mão secundária é um escudo mímico (e não um livro com modelo próprio)?
static func eh_escudo(it: EquipmentItem) -> bool:
	return it != null and String(it.placeholder_style) == "mimic" and not it.has_meta("modelo")


## Uma folha de conjunto chegou: refaz a camada se for a dela.
func conferir() -> void:
	if item == null or slot < 0 or slot == CharacterVisual.CAPE_FRONT or inteiro > 1 or not String(item.id).begins_with("classe."):
		return
	var dono := get_parent() as CharacterVisual
	var c := camada(item, dono != null and dono.com_escudo(), inteiro == 1, dono != null and dono.retrato)
	if not c.is_empty() and str(c[0]) != _veio:
		set_item(item)


## Altura do quadro na medida comum (256 px de folha), para os retratos.
static func altura(sf: SpriteFrames) -> float:
	return float(sf.get_meta("altura")) if sf.has_meta("altura") else (sf.get_frame_texture("idle_S", 0) as Texture2D).get_size().y


static func _tint(c: Color, ref: float) -> Color:
	return Color(c.r / ref, c.g / ref, c.b / ref, 1.0)


## Camada renderizada de um item: [arquivo, cor da parte principal, cor do detalhe]. Itens com
## modelo próprio (pasta com o nome do item) têm as cores no desenho; os outros usam o desenho
## do estilo, tingido com as cores do item. Vazio se não houver camada.
static func camada(it: EquipmentItem, com_escudo := false, sem_classe := false, retrato := false) -> Array:
	var da_classe := Classe.folha(it, com_escudo, sem_classe, retrato)
	if da_classe != "":
		return [da_classe, Color.WHITE, Color.WHITE]
	if it.has_meta("modelo"):
		# arma de nível alto: usa o desenho 3D de outro item, com um leve tom
		var emprestado := "res://assets/equip/%s/sprites.json" % str(it.get_meta("modelo"))
		if FileAccess.file_exists(emprestado):
			return [emprestado, it.get_meta("tom"), it.get_meta("tom")]
	var proprio := "res://assets/equip/%s/sprites.json" % String(it.id).get_slice("~", 0).get_slice("#", 0)
	if FileAccess.file_exists(proprio):
		return [proprio, Color.WHITE, Color.WHITE]
	var estilo := "res://assets/equip/%s/sprites.json" % String(it.placeholder_style)
	if not FileAccess.file_exists(estilo):
		return []
	return [estilo, _tint(it.placeholder_color, 0.8), _tint(it.placeholder_accent, 0.85)]


func _layer_sprite(it: EquipmentItem, col: Color) -> AnimatedSprite2D:
	if it == null:
		return null
	var sp := AnimatedSprite2D.new()
	sp.sprite_frames = it.sprite_frames
	sp.centered = true
	sp.offset = it.anchor
	sp.scale = Vector2.ONE * it.sprite_scale
	sp.modulate = col
	add_child(sp)
	return sp


func _play(sp: AnimatedSprite2D, it: EquipmentItem, anim: String, dir: String, frame: int) -> void:
	if sp == null or it == null:
		return
	var r := it.resolve(anim, dir)
	var nm: String = r.name
	if nm != "" and sp.sprite_frames.has_animation(nm):
		sp.visible = true
		if sp.animation != nm:
			sp.animation = nm
		sp.flip_h = r.flip
		sp.frame = frame % maxi(1, sp.sprite_frames.get_frame_count(nm))
	else:
		sp.visible = false


func update_pose(dir: String, anim: String, frame: int, pose: Dictionary) -> void:
	_pose = pose
	var sobe := Vector2.ZERO
	if anim == "ride" and item != null and not item.supports("ride"):      # usa a pose sentada, na altura de quem monta
		anim = "sit"
		sobe = CharacterVisual.MONTAR_SOBE
	_play(_lay_spr, _lay, anim, dir, frame)
	_play(_lay_ac_spr, _lay_ac, anim, dir, frame)
	if _fx != null:
		_fx.pose(_lay_spr.visible and anim != "death")
	if _sprite:
		var r := item.resolve(anim, dir)
		var anim_name: String = r.name
		if anim_name != "" and _sprite.sprite_frames.has_animation(anim_name):
			_sprite.visible = true
			if _sprite.animation != anim_name:
				_sprite.animation = anim_name
			_sprite.flip_h = r.flip
			_sprite.frame = frame % maxi(1, _sprite.sprite_frames.get_frame_count(anim_name))
		else:
			_sprite.visible = false
		position = item.dir_offsets.get(dir, Vector2.ZERO) + sobe
	elif slot == -1 or not body_colors.get("sprite_body", false):
		# anel e amuleto no corpo em sprites não têm folha: redesenhar toda pose não pinta nada
		queue_redraw()
	if _light:
		_light.position = PlaceholderPainter.glow_point(item, pose)
		_light.energy = item.glow * (1.8 if pose.get("casting", false) and slot == EquipSlot.Slot.MAIN_HAND else 1.0)
		_light.base_energy = _light.energy


func _draw() -> void:
	var t0 := Prof.t()
	_draw_inner()
	Prof.add("desenho_personagens", t0)


func _draw_inner() -> void:
	if _sprite and slot == -1:
		if body_colors.get("sem_sombra", false):
			return  # voando: a sombra fica no chão, desenhada à parte
		# corpo renderizado: sombra no chão (o desenho por código fazia a dele)
		var sb: Vector2 = item.get_meta("sombra", Vector2(16, 6.5)) if item else Vector2(16, 6.5)
		PlaceholderPainter.ellipse(self, Vector2(2, 0), sb.x, sb.y, Color(0, 0, 0, 0.45))
		return
	if _sprite or _pose.is_empty():
		return
	if slot == -1:
		var v := get_parent() as CharacterVisual
		if v != null and v.so_corpo:
			return      # morador ou monstro com folha própria: o boneco provisório nunca aparece
		PlaceholderPainter.draw_body(self, _pose, body_colors)
	elif item and not body_colors.get("sprite_body", false):
		if slot == CharacterVisual.CAPE_FRONT:
			if item.placeholder_style == &"wolfcape":
				PlaceholderPainter.draw_wolfcape_front(self, _pose, item)
		else:
			PlaceholderPainter.draw_item(self, _pose, item)
