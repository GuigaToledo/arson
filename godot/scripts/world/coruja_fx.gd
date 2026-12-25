extends RefCounted
## Efeitos da coruja do Druida: penas brancas que caem balançando (renderizadas em 3D: ferramentas/sprites3d/druida_coruja.py, grupo
## "pena"), poeira clara no chão, luar que desce com ela e a partida. Só desenho; quem voa é world/coruja_voadora.gd.
## Sem class_name: use preload.

const PENAS := "res://assets/vf/magia/druida_penas.webp"      # 8 giros x 4 tipos, 128 px
const PO := preload("res://shaders/coruja_po.gdshader")
const LUAR := preload("res://shaders/coruja_luar.gdshader")
const CORPO := preload("res://shaders/coruja_corpo.gdshader")
const Q := 128.0

static var _mats := {}
static var _branco: Texture2D


static func _mat(sh: Shader) -> ShaderMaterial:
	if not _mats.has(sh):
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[sh] = m
	return _mats[sh]


static func material_corpo() -> ShaderMaterial:
	return _mat(CORPO)


static func _tx() -> Texture2D:
	if _branco == null:
		var i := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		i.fill(Color.WHITE)
		_branco = ImageTexture.create_from_image(i)
	return _branco


## Um montão de recortes desenhados de uma vez: [lugar no mundo, meio tamanho, giro, cor, recorte].
class Folha:
	extends Node2D
	var tex: Texture2D
	var itens: Array = []
	var _tinha := false

	func fechar() -> void:
		if _tinha or not itens.is_empty():
			queue_redraw()
		_tinha = not itens.is_empty()

	func _draw() -> void:
		for i: Array in itens:
			draw_set_transform((i[0] as Vector2) - global_position, i[2])
			draw_texture_rect_region(tex, Rect2(-i[1], (i[1] as Vector2) * 2.0), i[4], i[3])


## Penas, poeira e luar. Vive enquanto tiver o que mostrar; `acabar` a deixa terminar sozinha.
class Cena:
	extends Node2D
	var dono: Node2D               # segue o dono para ficar na profundidade dele; null = parada
	var t := 0.0
	var _fim := false
	var _penas: Array = []
	var _pos: Array = []
	var _luz := []                 # luar: [lugar, instante, duração, força]
	var _camada := {}              # "tras", "frente", "po", "luar"
	var _aos_poucos := []          # penas que ainda vão nascer: [instante, quantas, altura, raio, vindo de cima]

	func _nova(nome: String, tex: Texture2D, mat: Material, z: int, dy: float) -> void:
		var f := Folha.new()
		f.tex = tex
		f.material = mat
		f.z_index = z
		f.position.y = dy
		add_child(f)
		_camada[nome] = f

	func montar(penas: Texture2D, branco: Texture2D, po: Material, luar: Material, corpo: Material) -> void:
		y_sort_enabled = true
		_nova("luar", branco, luar, 0, -3.0)
		_nova("po", branco, po, -1, 0.0)
		_nova("tras", penas, corpo, 0, -2.0)
		_nova("frente", penas, corpo, 0, 3.0)

	func acabar() -> void:
		_fim = true
		dono = null

	## Solta n penas em volta de quem voa, à altura z (px).
	func soltar(n: int, z: float, raio: float, puxa := 0.0) -> void:
		for i in n:
			if _penas.size() >= 60:
				return
			var a := randf() * TAU
			var r := raio * (0.35 + 0.65 * randf())
			var c := Vector2(cos(a), sin(a) * 0.5)
			_penas.append({"p": global_position + c * r, "z": z + randf_range(-14.0, 26.0), "v": c * randf_range(18.0, 60.0) + Vector2(-c.y, c.x * 0.5) * puxa, "vz": randf_range(-6.0, 34.0),
				"n": t, "s": randf() * 50.0, "l": [0, 1, 2, 2, 3, 3][randi() % 6], "k": randf_range(0.15, 0.27), "chao": -1.0, "f": randf() < 0.5, "vida": randf_range(2.6, 4.2)})

	func poeira(onde: Vector2, n: int, raio: float, a: float, forte := 1.0) -> void:
		for i in n:
			if _pos.size() >= 70:
				return
			var g := TAU * (i + randf()) / n
			_pos.append({"p": onde + Vector2(cos(g), sin(g) * 0.5) * raio * (0.25 + 0.3 * randf()), "v": Vector2(cos(g), sin(g) * 0.5) * raio * randf_range(1.6, 3.0), "n": t, "s": randf(), "a": a * randf_range(0.6, 1.0), "k": randf_range(15.0, 28.0) * forte, "d": randf_range(0.7, 1.2)})

	## Uma batida das asas perto do chão: varre poeira clara e às vezes solta uma pena.
	func bateu(z: float, no_chao: bool) -> void:
		if no_chao:
			poeira(global_position, 7, 62.0, 0.34)
		if randf() < 0.45:
			soltar(1, z, 90.0)

	## Ela desce do alto: luar, redemoinho de penas e o sopro no chão.
	func chegada(_lado: float) -> void:
		_luz.append([global_position, t, 1.7, 1.0])
		for i in 9:
			_aos_poucos.append([t + 0.05 + 0.075 * i, 3, 330.0 - 34.0 * i, 128.0 - 7.0 * i, 190.0])
		_aos_poucos.append([t + 0.46, 0, 0.0, 0.0, 0.0])

	func _process(d: float) -> void:
		t += d
		if dono != null and is_instance_valid(dono):
			global_position = dono.global_position
		for e: Array in _aos_poucos.duplicate():
			if t < float(e[0]):
				continue
			_aos_poucos.erase(e)
			if int(e[1]) > 0:
				soltar(e[1], e[2], e[3], e[4])
			else:
				poeira(global_position, 16, 95.0, 0.55, 1.3)
		for f: Folha in _camada.values():
			f.itens.clear()
		for i in range(_penas.size() - 1, -1, -1):
			_pena(_penas[i], d)
			if float(_penas[i].n) + float(_penas[i].vida) < t:
				_penas.remove_at(i)
		for i in range(_pos.size() - 1, -1, -1):
			var p: Dictionary = _pos[i]
			var u: float = (t - float(p.n)) / float(p.d)
			if u >= 1.0:
				_pos.remove_at(i)
				continue
			p.v = (p.v as Vector2) * exp(-d * 3.2)
			p.p = (p.p as Vector2) + (p.v as Vector2) * d
			var r: float = float(p.k) * (0.7 + 1.5 * sqrt(u))
			_camada.po.itens.append([(p.p as Vector2) + Vector2(0, -7.0 - 12.0 * u), Vector2(r, r * 0.62), 0.0, Color(float(p.a) * smoothstep(0.0, 0.12, u) * pow(1.0 - u, 1.4), p.s, u, 1.0), Rect2(0, 0, 4, 4)])
		for i in range(_luz.size() - 1, -1, -1):
			var l: Array = _luz[i]
			var u: float = (t - float(l[1])) / float(l[2])
			if u >= 1.0:
				_luz.remove_at(i)
				continue
			_camada.luar.itens.append([(l[0] as Vector2) + Vector2(0, -205), Vector2(150, 235), 0.0, Color(float(l[3]) * smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.42, 1.0, u)), u, 0.0, 1.0), Rect2(0, 0, 4, 4)])
		for f: Folha in _camada.values():
			f.fechar()
		if _fim and _penas.is_empty() and _pos.is_empty() and _luz.is_empty() and _aos_poucos.is_empty():
			queue_free()

	## A pena cai de lado para o outro, virando no ar, e descansa no chão antes de sumir.
	func _pena(p: Dictionary, d: float) -> void:
		var u: float = t - float(p.n)
		var s: float = p.s
		var gira := u * 2.3 + s
		var bal := sin(gira)
		if float(p.chao) < 0.0:
			p.v = (p.v as Vector2) * exp(-d * 1.5)
			p.vz = lerpf(p.vz, -46.0 - 22.0 * absf(bal), 1.0 - exp(-d * 2.6))
			p.p = (p.p as Vector2) + ((p.v as Vector2) + Vector2(44.0 * cos(gira), 6.0 * bal)) * d
			p.z = float(p.z) + float(p.vz) * d
			if float(p.z) <= 0.0:
				p.z = 0.0
				p.chao = u
				p.g = 0.5 * bal + s
				p.q = 3 if int(s * 10.0) % 2 == 0 else 4
				p.vida = minf(float(p.vida), u + 1.1)
		var pousada := float(p.chao) >= 0.0
		var some := minf(1.0, u / 0.15) * clampf((float(p.vida) - u) / 0.55, 0.0, 1.0)
		var col: int = p.q if pousada else posmod(int(s * 7.0 + u * (3.2 + fposmod(s, 1.6))), 8)
		var g: float = p.g if pousada else 0.55 * bal + s
		var m := Vector2.ONE * Q * 0.5 * float(p.k)
		if pousada:
			m.y *= 0.62
		var f: Folha = _camada.frente if p.f else _camada.tras
		f.itens.append([(p.p as Vector2) - Vector2(0, p.z), m, g if not pousada else 0.0, Color(1.0, 1.0, 1.0, some * 0.95), Rect2(col * Q, int(p.l) * Q, Q, Q)])


static func _cena(pai: Node, onde: Vector2, dono: Node2D) -> Cena:
	var c := Cena.new()
	c.dono = dono
	c.position = onde
	pai.add_child(c)
	c.montar(load(PENAS), _tx(), _mat(PO), _mat(LUAR), material_corpo())
	return c


static func voo(pai: Node, dono: Node2D) -> Cena:
	return _cena(pai, dono.global_position, dono)


## A coruja sozinha, subindo para o escuro. `de` é o desenho que ela tinha na hora de largar a pessoa.
class Partida:
	extends Sprite2D
	const DURA := 1.15
	var de := Vector2.ZERO
	var linha := 0
	var lado := 1.0
	var _t := 0.0
	var _q := 0.0

	func _process(d: float) -> void:
		_t += d
		_q += d * 14.0
		if _t >= DURA:
			queue_free()
			return
		var u := _t / DURA
		var k := u * u * (1.6 - 0.6 * u)
		frame = linha * 8 + int(_q) % 8
		offset = Vector2(-168, -121) + (Vector2(-lado * 210.0 * sin(u * 1.5), -470.0 * k) + de) / scale.x
		var e := smoothstep(0.15, 0.85, u)
		modulate = Color(lerpf(1.0, 0.16, e), lerpf(1.0, 0.21, e), lerpf(1.0, 0.36, e), 1.0 - smoothstep(0.62, 1.0, u))


static func partida(pai: Node, dono: Node2D, corpo: Sprite2D, alto: float, lado: float) -> void:
	var s := Partida.new()
	s.texture = corpo.texture
	s.material = corpo.material
	s.hframes = 8
	s.vframes = 8
	s.centered = false
	s.scale = corpo.scale
	s.linha = corpo.frame / 8
	s._q = float(corpo.frame % 8)
	s.de = corpo.position - Vector2(0, alto)
	s.lado = lado
	s.position = dono.global_position
	s.modulate.a = corpo.modulate.a
	s.z_index = 5 if dono.z_index >= 5 else 1
	pai.add_child(s)
	var c := _cena(pai, dono.global_position, null)
	c.soltar(12, alto + 20.0, 80.0, 60.0)
	c._aos_poucos = [[0.22, 4, alto + 110.0, 70.0, 80.0], [0.48, 4, alto + 220.0, 60.0, 80.0]]
	c.poeira(dono.global_position, 14, 85.0, 0.5, 1.2)
	c.acabar()
