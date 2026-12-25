extends Node2D
## Efeitos da bolsa das costas, pelo nível dela: 100 = runas e costuras brilham; 200 = solta partículas; 300 = respira e tem peças
## flutuando em volta; 400 = aura; 500 = deixa rastro. Só desliga quando a qualidade gráfica está baixa. Filho da camada da bolsa
## (equip_layer.gd), então fica atrás do corpo quando o personagem está de frente. Sem class_name: quem usa faz preload.

const FOLHA := "res://assets/classe/bolsas_fx.webp"      # 4 peças por classe, células de 96
const LINHA := {"necromancer": 0, "arcanista": 1, "druida": 2}
## A partir de que nível de qualidade (1 a 10) entram o brilho e o resto.
const SO_BRILHO := 3
const TUDO := 5

var nivel := 0
var linha := 0
var cor := Color.WHITE
var centro := Vector2(0, -50)
var _brilho: Sprite2D
var _aura: Sprite2D
var _atras := Node2D.new()
var _frente := Node2D.new()
var _pecas_a := Node2D.new()      # as peças vão em nós próprios: com a luz somada elas ficavam brancas
var _pecas_f := Node2D.new()
var _bolsa: AnimatedSprite2D
var _escala := Vector2.ONE
var _t := randf() * 9.0
var _d := 0.0
var _rastro: Array = []      # [lugar no mundo, idade, sorteio]
static var _tex: Texture2D
static var _soma: CanvasItemMaterial
static var _fixo: CanvasItemMaterial


## A bolsa deste nível tem efeito?
static func tem(n: int) -> bool:
	return n >= 100


func definir(n: int, voc: String, c: Color, bolsa: AnimatedSprite2D) -> void:
	nivel = n
	linha = int(LINHA.get(voc, 0))
	cor = c
	_bolsa = bolsa
	_escala = bolsa.scale
	if _tex == null:
		_tex = load(FOLHA)
		_soma = CanvasItemMaterial.new()
		_soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_fixo = CanvasItemMaterial.new()
		_fixo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if nivel >= 400:
		_aura = Sprite2D.new()
		_aura.texture = LightKit.radial()
		_aura.scale = Vector2(0.20, 0.23) * (1.15 if nivel >= 500 else 1.0)
		var ma := ShaderMaterial.new()
		ma.shader = load("res://shaders/bolsa_aura.gdshader")
		ma.set_shader_parameter("cor", cor)
		ma.set_shader_parameter("miolo", cor.lightened(0.5))
		_aura.material = ma
	_brilho = Sprite2D.new()
	_brilho.centered = true
	_brilho.offset = bolsa.offset
	var mb := ShaderMaterial.new()
	mb.shader = load("res://shaders/bolsa_brilho.gdshader")
	mb.set_shader_parameter("cor", cor)
	mb.set_shader_parameter("forca", 0.9 if nivel < 300 else 1.25)
	_brilho.material = mb
	_atras.draw.connect(func(): _desenha(_atras, false))
	_frente.draw.connect(func(): _desenha(_frente, true))
	_pecas_a.draw.connect(func(): _voltas(_pecas_a, false))
	_pecas_f.draw.connect(func(): _voltas(_pecas_f, true))
	for x in [_atras, _frente]:
		x.material = _soma
	for x in [_pecas_a, _pecas_f]:
		x.material = _fixo
	_atras.add_child(_pecas_a)
	_frente.add_child(_pecas_f)


## Filhos na ordem certa: aura e metade de trás, a bolsa, o brilho e a metade da frente.
func montar(camada: Node2D) -> void:
	camada.add_child(self)
	add_child(_brilho)
	add_child(_frente)
	camada.add_child(_atras)
	camada.move_child(_atras, 0)
	if _aura != null:
		camada.add_child(_aura)
		camada.move_child(_aura, 0)


func soltar() -> void:
	for x in [_atras, _aura]:
		if x != null and is_instance_valid(x):
			x.queue_free()
	queue_free()


## A pose mudou: acompanha o quadro da bolsa.
func pose(visivel: bool) -> void:
	var q: int = Settings.level_now
	visible = visivel and q >= SO_BRILHO
	var tudo := visivel and q >= TUDO
	_atras.visible = tudo
	_frente.visible = tudo
	if _aura != null:
		_aura.visible = tudo
	if not visible or _bolsa.sprite_frames == null:
		return
	var tex: Texture2D = _bolsa.sprite_frames.get_frame_texture(_bolsa.animation, _bolsa.frame)
	_brilho.texture = tex
	var at := tex as AtlasTexture
	if at != null and at.region.size.x > 4.0:
		var meio := (at.margin.position + at.region.size * 0.5 - at.get_size() * 0.5 + _bolsa.offset) * _escala
		centro = meio if centro.distance_to(meio) > 24.0 else centro.lerp(meio, 0.35)
	var k := 1.0 + (0.028 * sin(_t * 2.1) if nivel >= 300 and tudo else 0.0)
	_bolsa.scale = _escala * k
	_bolsa.position = centro * (1.0 - k)
	_brilho.scale = _bolsa.scale
	_brilho.position = _bolsa.position
	if _aura != null:
		_aura.position = centro


func _process(delta: float) -> void:
	_t += delta
	_d -= delta
	if _d > 0.0 or nivel < 200 or not _atras.is_visible_in_tree():
		return
	_d = 0.05
	if nivel >= 500:
		for r in _rastro:
			r[1] += 0.05
		while not _rastro.is_empty() and _rastro[0][1] > 1.1:
			_rastro.pop_front()
		var aqui := to_global(centro)
		if _rastro.is_empty() or aqui.distance_to(_rastro[-1][0]) > 7.0 * global_scale.x:
			_rastro.append([aqui, 0.0, randf()])
			if _rastro.size() > 26:
				_rastro.pop_front()
	_atras.queue_redraw()
	_frente.queue_redraw()
	_pecas_a.queue_redraw()
	_pecas_f.queue_redraw()


func _peca(n: Node2D, qual: int, p: Vector2, lado: float, giro: float, tom: Color) -> void:
	n.draw_set_transform(p, giro, Vector2.ONE)
	n.draw_texture_rect_region(_tex, Rect2(-lado * 0.5, -lado * 0.5, lado, lado), Rect2(96 * qual, 96 * linha, 96, 96), tom)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenha(n: Node2D, frente: bool) -> void:
	var macio := LightKit.radial()
	# rastro (500): fagulhas e peças que ficam para trás e somem
	if not frente and nivel >= 500:
		for i in _rastro.size():
			var r: Array = _rastro[i]
			var v: float = 1.0 - r[1] / 1.1
			var p: Vector2 = to_local(r[0]) + Vector2(sin(r[2] * 40.0) * 6.0, -r[1] * 9.0 + cos(r[2] * 31.0) * 7.0)
			var s: float = 9.0 * v + 2.0
			n.draw_texture_rect(macio, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(cor, 0.6 * v))
	# partículas (200): pontos de luz que sobem da bolsa
	if frente:
		var q := 5 + int(float(nivel - 200) / 60.0)
		for i in q:
			var o := fmod(_t * (0.30 + 0.05 * (i % 4)) + i * 0.618, 1.0)
			var p := centro + Vector2(sin(i * 2.4 + _t * 1.3) * (6.0 + 5.0 * o), 8.0 - o * 30.0)
			var s := (2.6 + 1.6 * (i % 3)) * (1.0 - 0.5 * o)
			var a := sin(o * PI)
			n.draw_texture_rect(macio, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(cor.lightened(0.25 * (i % 2)), a * 0.95))


## Peças vivas (300): giram em volta, metade por trás e metade pela frente. No 500 também ficam pelo rastro.
func _voltas(n: Node2D, frente: bool) -> void:
	if not frente and nivel >= 500:
		for i in range(0, _rastro.size(), 3):
			var r: Array = _rastro[i]
			var v: float = 1.0 - r[1] / 1.1
			_peca(n, int(r[2] * 3.99), to_local(r[0]) + Vector2(sin(r[2] * 40.0) * 6.0, -r[1] * 9.0 + cos(r[2] * 31.0) * 7.0), 8.0, r[2] * TAU + r[1] * 2.0, Color(1, 1, 1, 0.9 * v))
	if nivel >= 300:
		var m := 3 if nivel < 400 else (4 if nivel < 500 else 5)
		for i in m:
			var a := _t * 0.95 + i * TAU / m
			if (sin(a) > 0.0) != frente:
				continue
			var p := centro + Vector2(cos(a) * 19.0, sin(a) * 6.0 + sin(_t * 1.9 + i * 2.0) * 3.0 - 2.0)
			_peca(n, i % 4, p, 10.5 + 1.5 * sin(a), sin(_t * 1.4 + i) * 0.35, Color.WHITE)
