class_name PostFx
extends CanvasLayer
## Pós-processamento do mundo (fica entre o mundo e a interface) + poeira flutuando no ar.

const LightKit := preload("res://scripts/world/light_kit.gd")
const SpellFx := preload("res://scripts/world/spell_fx.gd")

## Instância da cena, usada pelas magias de estágio alto e golpes de chefe (B5).
static var inst: PostFx

var _rect: ColorRect
var _mat: ShaderMaterial
var _dust: CPUParticles2D
var player: Node2D
var map: WorldMap
var _cartao: Control
var _cartao_nome: Label
var _hex: Node2D
var _hex_forca := 0.0
var _cena_t := 0.0
var _v_dark := 0.0
var _v_ab := 0.0
var _v_luz := 0.0
var _v_flash := 0.0
var _zoom_tw: Tween
var _fog := 0.1
var _fog_goal := 0.1
var _fog_c := Vector3(0.42, 0.44, 0.48)
var _fog_cg := Vector3(0.42, 0.44, 0.48)
var _fog_t := 0.0


func _ready() -> void:
	layer = 1
	inst = self
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_rect.material = _mat
	add_child(_rect)
	_montar_cartao()
	add_to_group("qualidade")
	on_quality(Settings.legado())


func _exit_tree() -> void:
	if inst == self:
		inst = null


## Cartão com o nome da magia/golpe e a malha de hexágonos do estágio lendário (B5).
func _montar_cartao() -> void:
	_cartao = Control.new()
	_cartao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.visible = false
	_cartao.modulate.a = 0.0
	add_child(_cartao)
	var faixa := ColorRect.new()
	faixa.color = Color(0.02, 0.02, 0.06, 0.72)
	faixa.anchor_left = 0.28
	faixa.anchor_right = 0.72
	faixa.anchor_top = 0.68
	faixa.anchor_bottom = 0.68
	faixa.offset_top = -30.0
	faixa.offset_bottom = 30.0
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.add_child(faixa)
	_cartao_nome = Label.new()
	_cartao_nome.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cartao_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartao_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cartao_nome.add_theme_font_size_override("font_size", 26)
	_cartao_nome.add_theme_color_override("font_color", Color(1, 0.96, 0.8))
	_cartao_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.add_child(_cartao_nome)
	_hex = Node2D.new()
	_hex.visible = false
	_hex.modulate.a = 0.0
	_hex.draw.connect(_desenhar_hex)
	add_child(_hex)


func _desenhar_hex() -> void:
	if _hex_forca <= 0.001:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var r := 46.0
	var col := Color(0.35, 0.55, 1.0, 0.22 * _hex_forca)
	for y in range(-1, int(vp.y / (r * 1.5)) + 2):
		for x in range(-1, int(vp.x / (r * 1.732)) + 2):
			var ctr := Vector2(x * r * 1.732 + (abs(y) % 2) * r * 0.866, y * r * 1.5)
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(ctr + Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * r)
			_hex.draw_polyline(pts, col, 1.0, true)


## Cena curta de magia forte / golpe de chefe (B5): escurece, aberra, gra da cor,
## cartão com o nome e aproxima a câmera SEM tremer. Só em estágio 4+ e fora do Modo 60.
## Não altera dano, mana, recarga, nem o zoom salvo pelo jogador.
func cena(el: String, estagio: int, nome: String = "") -> void:
	if estagio < 4 or not is_inside_tree() or not _rect.visible or not Settings.cinema():
		return
	if Settings.modo60() or Settings.is_mobile():
		return
	if _cena_t > 0.0:
		return
	_cena_t = 1.6
	var c := SpellArt.cor(el)
	var col := Vector3(c.r, c.g, c.b)
	var dark := 0.55 if estagio >= 5 else 0.38
	var ab := 0.85 if estagio >= 5 else 0.55
	var luz := 1.0 if estagio >= 5 else 0.6
	var flash := 0.28 if Settings.clarao_impacto() else 0.0
	_mat.set_shader_parameter("cena_cor", col)
	_mat.set_shader_parameter("cena_dark", dark)
	_mat.set_shader_parameter("cena_aberra", ab)
	_mat.set_shader_parameter("cena_luz", luz)
	_mat.set_shader_parameter("cena_flash", flash if Settings.clarao_impacto() else 0.0)
	if nome != "":
		_cartao_nome.text = nome.to_upper()
		_cartao.visible = true
		var tc := create_tween()
		tc.tween_property(_cartao, "modulate:a", 1.0, 0.14)
		tc.tween_interval(0.85)
		tc.tween_property(_cartao, "modulate:a", 0.0, 0.35)
		tc.tween_callback(func(): _cartao.visible = false)
	if estagio >= 5:
		_hex.visible = true
		var th := create_tween()
		th.tween_property(self, "_hex_forca", 1.0, 0.2)
		th.tween_interval(0.6)
		th.tween_property(self, "_hex_forca", 0.0, 0.5)
		th.tween_callback(func(): _hex.visible = false)
	if player != null and is_instance_valid(player) and player.camera != null:
		var cam: Camera2D = player.camera
		if _zoom_tw != null and _zoom_tw.is_running():
			_zoom_tw.kill()
		var base := Settings.zoom_camera()
		_zoom_tw = cam.create_tween()
		_zoom_tw.tween_property(cam, "zoom", Vector2.ONE * (base * (1.10 if estagio >= 5 else 1.06)), 0.18)
		_zoom_tw.tween_property(cam, "zoom", Vector2.ONE * base, 0.45)


## Níveis 1-2: sem pós-processamento nem poeira (economiza uma cópia da tela inteira por quadro).
## 3: versão leve (cor, vinheta e neblina). 4+ no PC: completa (brilho e granulação).
func on_quality(lv: int) -> void:
	_rect.visible = lv >= 3 and not Settings.modo60()
	var full := lv >= 4 and not Settings.is_mobile()
	var sh: Shader = load("res://shaders/post.gdshader" if full else "res://shaders/post_leve.gdshader")
	if _mat.shader != sh:
		_mat.shader = sh
	if _dust:
		_dust.visible = lv >= 3 and not Settings.modo60()
		_dust.emitting = _dust.visible


## Poeira e brasinhas no ar, sempre em volta da câmera (fica no mundo, não na tela).
func setup_dust(world: Node2D) -> void:
	_dust = CPUParticles2D.new()
	_dust.amount = 40 if not Settings.is_mobile() else 16
	_dust.lifetime = 9.0
	_dust.preprocess = 9.0
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_dust.emission_rect_extents = Vector2(700, 400)
	_dust.direction = Vector2(1, -0.3)
	_dust.spread = 40.0
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 14.0
	_dust.gravity = Vector2(3, -2)
	_dust.scale_amount_min = 0.012
	_dust.scale_amount_max = 0.03
	_dust.texture = LightKit.radial()
	_dust.material = SpellFx._add_mat()
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.6, 0.0))
	g.add_point(0.3, Color(1, 0.85, 0.6, 0.35))
	g.add_point(0.7, Color(1, 0.8, 0.55, 0.3))
	g.set_color(g.get_point_count() - 1, Color(1, 0.8, 0.5, 0.0))
	_dust.color_ramp = g
	_dust.z_index = 50
	world.add_child(_dust)
	on_quality(Settings.legado())


## Neblina por região (Visual Factory etapa 8): olha o chão em volta do jogador.
## Cemitério = neblina densa esverdeada, floresta/selva = úmida, campo aberto = leve; à noite engrossa.
func _sample_fog() -> void:
	if map == null or not is_instance_valid(player):
		return
	var g := Iso.to_grid(player.global_position)
	var cem := 0
	var mata := 0
	var tot := 0
	for dy in range(-4, 5, 2):
		for dx in range(-4, 5, 2):
			var ch := map.at(int(g.x) + dx, int(g.y) + dy)
			tot += 1
			if ch == "g":
				cem += 1
			elif ch == "f" or ch == "j":
				mata += 1
	var fc := float(cem) / tot
	var fm := float(mata) / tot
	_fog_goal = 0.07 + fc * 0.24 + fm * 0.1 + (0.06 if DayNight.is_night_now() else 0.0)
	if Weather.inst != null:
		_fog_goal += Weather.inst.neblina * 0.3  # neblina do clima (suave, o PostFx já aproxima aos poucos)
	var base := Vector3(0.42, 0.44, 0.48)
	_fog_cg = base.lerp(Vector3(0.38, 0.45, 0.4), fc).lerp(Vector3(0.36, 0.42, 0.36), fm * 0.6)


func _process(d: float) -> void:
	_cena_t = maxf(0.0, _cena_t - d)
	if _hex != null and _hex.visible:
		_hex.queue_redraw()
	if not _rect.visible:
		return
	var full := Settings.legado() >= 4 and not Settings.is_mobile()
	_mat.set_shader_parameter("full", 1.0 if full else 0.0)
	_mat.set_shader_parameter("fog_on", 1.0 if Settings.legado() >= 3 else 0.0)
	_fog_t -= d
	if _fog_t <= 0.0:
		_fog_t = 0.5
		_sample_fog()
	_fog = lerpf(_fog, _fog_goal, minf(1.0, d * 0.6))
	_fog_c = _fog_c.lerp(_fog_cg, minf(1.0, d * 0.6))
	_mat.set_shader_parameter("fog_amount", _fog)
	_mat.set_shader_parameter("fog_col", _fog_c)
	var ct := get_viewport().get_canvas_transform()
	_mat.set_shader_parameter("cam", -ct.origin / ct.get_scale())
	if _dust and is_instance_valid(player):
		_dust.global_position = player.global_position + Vector2(0, -60)
