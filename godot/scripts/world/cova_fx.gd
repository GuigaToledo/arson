extends RefCounted
## Levantar os Mortos no visual aprovado (prompts/previa-necromancer-isometrico.html): a cova abre, mãos de osso
## agarram o corpo e puxam; depois ele volta como sombra. Só desenho: quem luta é game/morto_vivo.gd.
## Sem brilho nos olhos (pedido do dono em 2026-12-23). Sem class_name: use preload.

const COVA := preload("res://shaders/necro_cova.gdshader")
const SOMBRA := preload("res://shaders/necro_sombra.gdshader")
const NEVOA := preload("res://shaders/necro_nevoa.gdshader")
const TORRAO := preload("res://shaders/necro_torrao.gdshader")
const ONDA := preload("res://shaders/necro_onda.gdshader")
const MAOS := preload("res://assets/vf/magia/necro_maos.webp")     # 8 lados x 14 quadros
const CORPOS := "res://data/necro_corpos.json"                     # meio e tamanho do corpo caído, por direção
const U := 234.0                    # pixels por unidade da prévia
const RAIO := 0.215                 # raio da cova na prévia
const FOLGA := Vector2(26, 44)      # a mesma do shader

## Veste um desenho pronto (o corpo de um Actor) com a sombra.
static func vestir(sp: AnimatedSprite2D) -> void:
	Aj.vestir(sp)


## Ajudantes numa classe só: as classes deste arquivo não enxergam as funções soltas dele.
class Aj:
	static var _corpos: Dictionary
	static var _branco: ImageTexture


	static func _curva(v: Array, x: float) -> float:
		for i in range(1, v.size()):
			if x <= v[i][0]:
				return lerpf(v[i - 1][1], v[i][1], clampf((x - v[i - 1][0]) / (v[i][0] - v[i - 1][0]), 0.0, 1.0))
		return v[-1][1]


	static func _lim(x: float, a: float, b: float) -> float:
		return clampf((x - a) / (b - a), 0.0, 1.0)


	static func _acaso(a: float, b := 0.0) -> float:
		return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


	static func _textura() -> ImageTexture:
		if _branco == null:
			var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
			im.fill(Color.WHITE)
			_branco = ImageTexture.create_from_image(im)
		return _branco


	## Meio do corpo caído em relação ao pé [x, y] e o tamanho [larg, alt], em pixels da folha.
	static func corpo_caido(json_path: String, dir: String) -> Array:
		if _corpos.is_empty():
			_corpos = JSON.parse_string(FileAccess.get_file_as_string(CORPOS))
		var l: Array = _corpos.get(json_path.get_base_dir().get_file(), [])
		return l[Actor.SPRITE_DIRS.find(dir)] if l.size() == 8 else [0, 0, 155, 100]


	static func material_sombra(modo := 1.0) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = SOMBRA
		m.set_shader_parameter("modo", modo)
		m.set_shader_parameter("sem", randf_range(1.0, 12.0))
		return m


	## Avisa o shader em que pedaço da folha está o quadro atual (chamar sempre que o quadro muda).
	static func recorte(sp: AnimatedSprite2D) -> void:
		var m := sp.material as ShaderMaterial
		if m == null or sp.sprite_frames == null or not sp.sprite_frames.has_animation(sp.animation):
			return
		var at := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) as AtlasTexture
		if at == null or at.atlas == null:
			return
		var k: float = (0.5 if Settings.is_mobile() else 1.0) * float(sp.sprite_frames.get_meta("nit", 1.0))
		var tam := at.atlas.get_size()
		m.set_shader_parameter("reg", Vector4(at.region.position.x / tam.x, at.region.position.y / tam.y, at.region.size.x / tam.x, at.region.size.y / tam.y))
		m.set_shader_parameter("quadro", at.region.size / k)
		m.set_shader_parameter("kres", k)
		m.set_shader_parameter("rosto", at.region.size / k * Vector2(0.5, 0.15))


	## Veste um desenho pronto (o corpo de um Actor) com a sombra.
	static func vestir(sp: AnimatedSprite2D) -> void:
		if sp == null:
			return
		sp.material = material_sombra()
		var muda := func(): recorte(sp)
		sp.frame_changed.connect(muda)
		sp.animation_changed.connect(muda)
		recorte(sp)


## Retângulos soltos num desenho só: [Rect2, giro, cor com os parâmetros do shader].
class Nuvens:
	extends Node2D
	var itens: Array = []

	func _draw() -> void:
		var tx := Aj._textura()
		for i in itens:
			draw_set_transform((i[0] as Rect2).get_center(), i[1])
			draw_texture_rect(tx, Rect2(-(i[0] as Rect2).size * 0.5, (i[0] as Rect2).size), false, i[2])


class Chao:
	extends Node2D
	var area := Rect2()

	func _draw() -> void:
		draw_texture_rect(Aj._textura(), area, false)


# ------------------------------------------------------------ a cena
class Palco:
	extends Node2D
	signal nasceu                # a sombra está de pé: hora de trocar pelo aliado
	var t := 0.0
	var g := 1.0                 # chefes: tudo um pouco mais lento
	var k := 1.0                 # tamanho da cova em relação à prévia
	var n := 9
	var esc := 1.0               # tamanho do monstro
	var item: EquipmentItem
	var dir := "S"
	var meio := Vector2.ZERO
	var sem := 1.0
	var chao: Chao
	var onda: Chao
	var caido: AnimatedSprite2D
	var vulto: AnimatedSprite2D
	var maos: Array = []
	var tras: Nuvens
	var frente: Nuvens
	var terra: Nuvens
	var fim := false

	func _ready() -> void:
		y_sort_enabled = true
		chao = _chao(COVA, U * k * 1.2, -3)
		for p in [["un", U * k], ["sem", sem]]:
			(chao.material as ShaderMaterial).set_shader_parameter(p[0], p[1])
		onda = _chao(ONDA, U * k * RAIO * 2.0, -2)
		onda.visible = false
		caido = _boneco(0.0, "death")
		caido.frame = maxi(0, caido.sprite_frames.get_frame_count(caido.animation) - 1)
		Aj.recorte(caido)
		vulto = _boneco(1.0, "idle")
		vulto.visible = false
		for i in n + ceili(n * 0.6):
			var s := Sprite2D.new()
			s.texture = MAOS
			s.hframes = 14
			s.vframes = 8
			s.offset = Vector2(0, -68)
			s.visible = false
			add_child(s)
			maos.append(s)
		tras = _nuvens(NEVOA, -U * k * RAIO * 0.5 - 1.0)
		frente = _nuvens(NEVOA, U * k * RAIO * 0.5 + 2.0)
		terra = _nuvens(TORRAO, U * k * RAIO * 0.5 + 1.0)
		_quadro()

	func _chao(sh: Shader, r: float, z: int) -> Chao:
		var c := Chao.new()
		c.area = Rect2(-r, -r * 0.5, r * 2.0, r)
		c.material = ShaderMaterial.new()
		(c.material as ShaderMaterial).shader = sh
		c.z_index = z
		add_child(c)
		return c

	func _nuvens(sh: Shader, y: float) -> Nuvens:
		var c := Nuvens.new()
		c.material = ShaderMaterial.new()
		(c.material as ShaderMaterial).shader = sh
		c.position.y = y
		add_child(c)
		return c

	func _boneco(modo: float, anim: String) -> AnimatedSprite2D:
		var sp := AnimatedSprite2D.new()
		sp.sprite_frames = item.sprite_frames
		sp.offset = item.anchor
		sp.scale = Vector2.ONE * item.sprite_scale * esc
		sp.material = Aj.material_sombra(modo)
		(sp.material as ShaderMaterial).set_shader_parameter("sem", sem)
		sp.animation = "%s_%s" % [anim, dir]
		add_child(sp)
		Aj.recorte(sp)
		return sp

	func _process(delta: float) -> void:
		t += delta
		_quadro()

	func _par(sp: AnimatedSprite2D, nome: String, v: Variant) -> void:
		(sp.material as ShaderMaterial).set_shader_parameter(nome, v)

	func _quadro() -> void:
		var t1 := 1.15 * g
		var t2 := 1.95 * g
		var t3 := 2.75 * g
		var t4 := 3.5 * g
		var t5 := 4.75 * g
		var t6 := 5.6 * g
		if t > t6 + 0.4:
			queue_free()
			return
		var px := U * k                     # uma unidade da prévia, em pixels
		var ab := RAIO * Aj._curva([[-0.05, 0.0], [0.25, 0.35], [0.7, 1.0], [t3, 1.0], [t3 + 0.25, 0.62], [t4 - 0.1, 0.62], [t4 + 0.2, 1.02], [t5 + 0.15, 0.95], [t6, 0.0]], t)
		if ab < 0.03:
			ab = 0.0
		var lz := Aj._curva([[0.0, 0.0], [0.5, 0.75], [t2, 0.6], [t3, 0.35], [t4 - 0.1, 0.35], [t4 + 0.15, 1.5], [t5, 1.15], [t5 + 0.12, 1.7], [t6, 0.0]], t) * (0.8 + 0.2 * sin(t * 9.0 + sem))
		var mc := chao.material as ShaderMaterial
		mc.set_shader_parameter("raio", ab)
		mc.set_shader_parameter("luz", lz)
		var clip := Vector4(global_position.x, global_position.y, maxf(ab * px, 0.5), sem)
		var nv_t: Array = []
		var nv_f: Array = []
		var tr: Array = []
		# o corpo: caído, tremido e puxado
		caido.visible = t < t3
		if t < t3:
			var ag := Aj._lim(t, t1, t1 + 0.15)
			var des := smoothstep(t2 - 0.25, t3, t)
			caido.position = Vector2(sin(t * 47.0) * ag * (1.0 - des * 0.5) * 0.004 * px, 0)
			caido.rotation = -(sin(t * 9.0) * 0.05 * ag + des * 0.34 * (1.0 if int(sem) % 2 == 0 else -1.0))
			# desenha acima, mas ordena pelo pé: o deslocamento vai no offset
			caido.offset = item.anchor + (Vector2(0, (des * 0.30 + (0.010 + 0.004 * sin(t * 23.0)) * ag) * px) - meio) / caido.scale.x
			_par(caido, "funda", des * 0.9)
			_par(caido, "luz", lz * 0.7)
			_par(caido, "cova", clip if t > 0.35 and des > 0.02 else Vector4.ZERO)
		# mãos: primeiro agarram, depois empurram a sombra para fora
		for i in maos.size():
			_mao(i, ab, lz, t1, t2, t3, t4, nv_f, tr)
		# a sombra sobe
		if t > t4 and not fim:
			var sobe := Aj._curva([[t4, 0.0], [t4 + 0.25 * g, 0.34], [t4 + 0.55 * g, 0.42], [t4 + 0.85 * g, 0.80], [t5, 1.0]], t)
			var pe := sobe >= 1.0
			var nome := ("idle_" if pe else "walk_") + dir
			if vulto.animation != nome:
				vulto.animation = nome
			vulto.frame = int(t * (6.0 if pe else 5.0)) % vulto.sprite_frames.get_frame_count(nome)
			vulto.visible = true
			var alt := float(item.get_meta("topo", 90.0)) * esc * 1.13
			vulto.offset = item.anchor + Vector2(0, alt * (1.0 - sobe)) / vulto.scale.x
			vulto.rotation = -sin(t * 7.0) * 0.05 * (1.0 - sobe)
			_par(vulto, "cova", Vector4.ZERO if pe else clip)
			_par(vulto, "luz", lz * 0.5)
			_par(vulto, "clarao", Aj._lim(t, t5, t5 + 0.16) * (1.0 - Aj._lim(t, t5 + 0.16, t5 + 0.75)))
			Aj.recorte(vulto)
			if t > t6:
				fim = true
				vulto.visible = false
				nasceu.emit()
		onda.visible = t > t5 and t < t5 + 0.8
		if onda.visible:
			(onda.material as ShaderMaterial).set_shader_parameter("anda", (t - t5) / 0.8)
		# névoa que transborda
		if ab > 0.0:
			for i in 14:
				var v := fposmod(t * 0.55 + i / 14.0, 1.0)
				var a := Aj._acaso(i, 9.0 + sem) * TAU
				var r := ab * (0.35 + 0.75 * Aj._acaso(i, 3.0) + 0.35 * v)
				var pt := Vector2(cos(a) * r + 0.03 * v, -(sin(a) * r * 0.5 + 0.01 + 0.10 * v)) * px
				_nuvem(nv_t if sin(a) > 0.0 else nv_f, pt, Vector2(0.045 + 0.075 * v, 0.030 + 0.055 * v) * px, v * 0.5, i + sem, 0.0, 0.42 * sin(v * PI) * Aj._lim(ab, 0.03, 0.12))
		for c in [[tras, nv_t], [frente, nv_f], [terra, tr]]:
			for i in c[1]:
				i[0].position.y -= c[0].position.y
			c[0].itens = c[1]
			c[0].queue_redraw()

	func _nuvem(l: Array, p: Vector2, meia: Vector2, idade: float, s: float, poeira: float, f: float) -> void:
		l.append([Rect2(p - meia, meia * 2.0), 0.0, Color(clampf(idade, 0.0, 1.0), fposmod(s, 32.0) / 32.0, poeira, clampf(f, 0.0, 1.0))])

	func _mao(ix: int, ab: float, lz: float, t1: float, t2: float, t3: float, t4: float, nv: Array, tr: Array) -> void:
		var s: Sprite2D = maos[ix]
		var volta := ix >= n
		var i := ix - n if volta else ix
		var q := maos.size() - n if volta else n
		var v := t - (t4 - 0.30 if volta else 0.42 * g) - Aj._acaso(i, sem + 4.0) * 0.28
		s.visible = false
		if v < 0.0 or ab <= 0.0:
			return
		var f := Aj._curva([[0.0, 0.0], [0.35, 4.0], [0.75, 6.0], [1.05, 6.5], [1.3, 10.0], [1.55, 13.0]] if volta
			else [[0.0, 0.0], [0.28, 4.0], [0.55, 6.0], [t1 - 0.25, 7.0], [t1, 9.0], [t2 - 0.35, 9.4], [t3 - 0.45, 13.0]], v)
		if f > 12.9:
			return
		var a := (i + (0.5 if volta else 0.175) + (Aj._acaso(i, sem) - 0.5) * 0.5) / q * TAU
		var r := ab * (0.80 if volta else 0.74) * (0.92 + 0.16 * Aj._acaso(i, 7.0)) * U * k
		var p := Vector2(cos(a) * r, -sin(a) * r * 0.5)
		s.visible = true
		s.position = p
		s.scale = Vector2.ONE * 0.00108 * U * k * (0.86 + 0.28 * Aj._acaso(i, 2.0))
		s.frame_coords = Vector2i(clampi(roundi(f + 0.35 * sin(t * 6.0 + i * 2.0)), 0, 13), posmod(roundi(a / TAU * 8.0), 8))
		var px := U * k
		for j in 5:
			var w := v - 0.02 * j
			if w > 0.0 and w < 0.75:
				var b := Aj._acaso(i * 9 + j, sem + (3.0 if volta else 0.0))
				var sp := (0.10 + 0.16 * Aj._acaso(j, i)) * w
				var sobe := sin(b * 6.28) * sp * 0.4 + w * (0.62 + 0.4 * b) - w * w * 1.55
				if sobe > -0.05:
					var m := Vector2(0.004 + 0.007 * Aj._acaso(j, i + 2), 0.004 + 0.006 * Aj._acaso(j, i + 5)) * px
					var c := p + Vector2(cos(b * 6.28) * sp * 1.5, -sobe) * px
					tr.append([Rect2(c - m, m * 2.0), w * 9.0 * (b - 0.5), Color(fposmod(j + i * 3.0, 32.0) / 32.0, minf(lz, 1.0), 0.0, 1.0 - Aj._lim(w, 0.6, 0.75))])
		if v < 0.9:
			_nuvem(nv, p + Vector2(0, -0.02 - v * 0.05) * px, Vector2(0.035 + 0.075 * v, 0.028 + 0.05 * v) * px, v * 0.8, i + sem * 5.0, 0.8, 0.55 * (1.0 - v / 0.9))


## Começa a cena para um corpo caído. pe = pé do monstro morto, dir = para onde ele caiu.
## Devolve o Palco: `position` é onde a sombra vai ficar de pé e o sinal `nasceu` diz quando.
static func levantar(pai: Node, pe: Vector2, json_path: String, dir: String, tamanho := 1.0, chefe := false) -> Palco:
	var it := Actor.sprite_body(json_path)
	if it == null or not it.sprite_frames.has_animation("death_" + dir) or not it.sprite_frames.has_animation("walk_" + dir):
		return null
	var c := Aj.corpo_caido(json_path, dir)
	var folha := 0.551 * tamanho
	var p := Palco.new()
	p.item = it
	p.dir = dir
	p.esc = tamanho
	p.meio = Vector2(c[0], c[1]) * folha
	p.k = maxf(float(c[2]) * folha * 0.58, 30.0) / (U * RAIO)
	p.g = 1.18 if chefe else 1.0
	p.n = 13 if chefe else 9
	p.sem = float(randi_range(2, 20))
	p.position = pe + p.meio
	pai.add_child(p)
	return p
