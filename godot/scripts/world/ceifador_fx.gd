extends RefCounted
## Efeitos do Ceifador no visual aprovado (prompts/previa-ceifador-isometrico.html): lanterna, corte da foice,
## alma arrancada, almas soltas e a sombra que nasce delas. Só desenho: as regras ficam em game/ceifador.gd.
## Sem class_name: use preload.

const Cova := preload("res://scripts/world/cova_fx.gd")
const CORPO := preload("res://shaders/ceifador_corpo.gdshader")
const RASTRO := preload("res://shaders/ceifador_rastro.gdshader")
const FITA := preload("res://shaders/ceifador_fita.gdshader")
const LUZ := preload("res://shaders/ceifador_luz.gdshader")
const ALMA := preload("res://shaders/ceifador_alma.gdshader")
const CAVEIRA := preload("res://assets/vf/magia/ceifador_alma.webp")     # 8 direções
const U := 234.0          # pixels por unidade da prévia


static func _mat(sh: Shader, par := {}) -> ShaderMaterial:
	return Aju.mat(sh, par)


## Ajudantes numa classe só: as classes deste arquivo não enxergam as funções soltas dele.
class Aju:
	static func mat(sh: Shader, par := {}) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = sh
		for k in par:
			m.set_shader_parameter(k, par[k])
		return m


	static func quadrado(pai: Node, sh: Shader, meia: Vector2, par := {}) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = Cova.Aj._textura()
		s.scale = meia
		s.material = mat(sh, par)
		pai.add_child(s)
		return s


	static func bez(p: Array, x: float) -> Vector2:
		return (p[0] as Vector2).bezier_interpolate(p[1], p[2], p[3], clampf(x, 0.0, 1.0))


	static func lim(x: float, a: float, b: float) -> float:
		return clampf((x - a) / (b - a), 0.0, 1.0)


	## Clarão que abre e some.
	static func clarao(pai: Node, onde: Vector2, meia: float, f: float, dur: float, z := 0) -> void:
		var s := quadrado(pai, LUZ, Vector2(meia, meia), {"modo": 0.0, "forca": f, "sem": randf() * 20.0})
		s.position = onde
		s.z_index = z
		var tw := s.create_tween()
		tw.tween_method(func(x: float):
			s.scale = Vector2.ONE * meia * (1.0 + 1.2 * x)
			(s.material as ShaderMaterial).set_shader_parameter("forca", f * (1.0 - x)), 0.0, 1.0, dur)
		tw.tween_callback(s.queue_free)


## Tira de malha refeita a cada quadro (cauda da alma, meia-lua do corte). Pontos em pares: lado 0, lado 1.
class Faixa:
	extends MeshInstance2D

	func _init() -> void:
		mesh = ArrayMesh.new()

	func refazer(pts: PackedVector2Array, uvs: PackedVector2Array) -> void:
		var am := mesh as ArrayMesh
		am.clear_surfaces()
		if pts.size() < 4:
			return
		var v := []
		v.resize(Mesh.ARRAY_MAX)
		v[Mesh.ARRAY_VERTEX] = pts
		v[Mesh.ARRAY_TEX_UV] = uvs
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, v, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)


## Lanterna na mão do Ceifador: chama e clarão que crescem com as almas. `cheio` de 0 a 1.
class Lanterna:
	extends Node2D
	var cheio := 0.0
	var _v := 0.0
	var _t := 0.0
	var _chamas: Array = []
	var _halo: Sprite2D

	func _ready() -> void:
		for i in 3:
			_chamas.append(Aju.quadrado(self, LUZ, Vector2.ONE, {"modo": 1.0, "sem": i * 5.0 + 2.0}))
		_halo = Aju.quadrado(self, LUZ, Vector2.ONE, {"modo": 0.0})

	func _process(delta: float) -> void:
		_t += delta
		_v = lerpf(_v, cheio, minf(1.0, delta * 5.0))
		var c := _v + (0.15 * sin(_t * 15.0) if cheio >= 1.0 else 0.0)
		var g := 0.5 + 0.75 * c
		var tr := 1.0 + 0.12 * sin(_t * 17.0) + 0.08 * sin(_t * 29.0)
		for i in 3:
			var s: Sprite2D = _chamas[i]
			s.position = Vector2((i - 1) * 0.0035 * g, -0.004 - 0.012 * g) * U
			s.scale = Vector2((0.021 - 0.003 * i) * g * tr, (0.036 - 0.004 * i) * g * tr) * U
			(s.material as ShaderMaterial).set_shader_parameter("forca", 0.55 + 0.4 * c)
		_halo.scale = Vector2.ONE * (0.05 + 0.10 * c) * U
		(_halo.material as ShaderMaterial).set_shader_parameter("forca", (0.22 + 0.45 * c) * tr)


## Alma voando: caveira (ou só o brilho) com cauda que segue a curva. `alvo` faz o fim acompanhar quem anda.
class Cometa:
	extends Node2D
	signal chegou
	var p: Array = []
	var alvo := Callable()
	var dur := 1.0
	var tam := 0.05
	var com_caveira := true
	var espera := 0.0
	var sem := 0.0
	var t := 0.0
	var fita: Faixa
	var brilho: Sprite2D
	var cabeca: Sprite2D

	func _ready() -> void:
		z_index = 6
		visible = false
		fita = Faixa.new()
		fita.material = Aju.mat(FITA, {"sem": sem})
		add_child(fita)
		brilho = Aju.quadrado(self, LUZ, Vector2.ONE * tam * 1.7 * U, {"modo": 0.0, "sem": sem})
		if com_caveira:
			cabeca = Sprite2D.new()
			cabeca.texture = CAVEIRA
			cabeca.hframes = 8
			cabeca.scale = Vector2.ONE * tam * 0.68 * 2.0 * U / 128.0
			cabeca.material = Aju.mat(ALMA, {"modo": 1.0, "sem": sem})
			add_child(cabeca)

	func _process(delta: float) -> void:
		t += delta
		if t < espera:
			return
		var w := (t - espera) / dur
		if w >= 1.0:
			chegou.emit()
			queue_free()
			return
		visible = true
		if alvo.is_valid():
			p[3] = alvo.call()
		var x := lerpf(w, w * w * (3.0 - 2.0 * w), 0.6) if com_caveira else lerpf(w * w * (3.0 - 2.0 * w), w, 0.1)
		var a := Aju.lim(w, 0.0, 0.1) * (1.0 - Aju.lim(w, 0.94, 1.0))
		var pts: Array = []
		for i in 27:
			pts.append(Aju.bez(p, x - 0.34 * i / 26.0))
		var v := PackedVector2Array()
		var uv := PackedVector2Array()
		var tm := tam * U
		for i in 27:
			var m: Vector2 = pts[maxi(0, i - 1)]
			var o: Vector2 = pts[mini(26, i + 1)]
			var c: Vector2 = pts[i]
			var dd := o - m
			var tn := maxf(dd.length(), 0.001)
			var n := Vector2(-dd.y, dd.x) / tn
			var q := i / 26.0
			var dobra := absf((c - m).cross(o - c))
			var raio := tn * tn * tn / (4.0 * dobra) if dobra > 0.0001 else 9999.0      # não dobra sobre si mesma na curva fechada
			var l := minf(raio * 0.8, tm * (0.62 + 0.35 * sin(minf(1.0, q * 4.0) * 1.57)) * (1.0 - q * 0.55))
			var on := c + n * sin(q * 7.0 - t * 9.0 + sem) * tm * 0.75 * q
			v.append(on + n * l)
			v.append(on - n * l)
			uv.append(Vector2(q, 0))
			uv.append(Vector2(q, 1))
		fita.refazer(v, uv)
		(fita.material as ShaderMaterial).set_shader_parameter("forca", a)
		brilho.position = pts[0]
		(brilho.material as ShaderMaterial).set_shader_parameter("forca", a * 0.5)
		if cabeca != null:
			var vai: Vector2 = pts[0] - pts[2]
			cabeca.position = pts[0]
			cabeca.frame = posmod(roundi(Vector2(vai.x, vai.y * 2.0).angle() / (PI / 4.0)), 8)
			cabeca.rotation = sin(t * 8.0 + sem) * 0.2
			(cabeca.material as ShaderMaterial).set_shader_parameter("forca", a)


## A alma se descola do corpo do monstro e vai para a lanterna. chegou() quando entra.
static func arrancar(pai: Node, m: Node2D, lanterna: Callable, chegou: Callable) -> void:
	var pe := m.global_position
	Aju.clarao(pai, pe + Vector2(0, -0.15 * U), 0.10 * U, 0.75, 0.35, 2)
	var it: EquipmentItem = Actor.sprite_body(m.body_path) if str(m.body_path).ends_with(".json") else null
	var nome := "idle_" + str(m.facing)
	var topo := 0.24 * U
	if it != null and it.sprite_frames.has_animation(nome):
		topo = clampf(float(it.get_meta("topo", 60.0)) * m.visual.scale.x * 0.7, 30.0, 150.0)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = it.sprite_frames
		s.animation = nome
		s.offset = it.anchor
		s.scale = Vector2.ONE * it.sprite_scale * m.visual.scale.x
		s.material = Aju.mat(ALMA, {"sem": randf() * 20.0, "forca": 0.0})
		s.z_index = 2
		s.position = pe
		pai.add_child(s)
		Cova.Aj.recorte(s)
		var tw := s.create_tween()
		tw.tween_interval(0.10)
		tw.tween_method(func(w: float):
			var mt := s.material as ShaderMaterial
			mt.set_shader_parameter("solto", w * w * (3.0 - 2.0 * w))
			mt.set_shader_parameter("forca", Aju.lim(w, 0.0, 0.18) * (1.0 - Aju.lim(w, 0.71, 1.0)))
			s.position = pe + Vector2(0.012 * sin(w * 9.0), -0.03 - 0.13 * w * w * (3.0 - 2.0 * w)) * U, 0.0, 1.0, 1.0)
		tw.tween_callback(s.queue_free)
	var c := Cometa.new()
	c.com_caveira = false
	c.tam = 0.036
	c.espera = 0.75
	c.dur = 1.7                   # vai flutuando
	c.sem = randf() * 20.0
	c.alvo = lanterna
	var de := pe + Vector2(0, -topo)
	var ate: Vector2 = lanterna.call()
	c.p = [de, de + Vector2(0.05, -0.20) * U, ate + Vector2(0.14 * signf(de.x - ate.x + 0.01), -0.20) * U, ate]
	c.chegou.connect(chegou)
	pai.add_child(c)


## Uma alma sai da lanterna, dá a volta por cima e cai em `ate`. chegou() quando toca o chão.
static func soltar(pai: Node, de: Vector2, ate: Vector2, i: int, chegou: Callable) -> void:
	var c := Cometa.new()
	c.espera = i * 0.085
	c.dur = 1.13 + 0.25 * randf()
	c.sem = i * 5.0 + 1.0
	c.p = [de, de + Vector2(cos(i * 2.4) * 0.34, -0.26 - 0.14 * randf()) * U, ate + Vector2(cos(i * 2.4 + 1.9) * 0.22, -0.62 - 0.12 * randf()) * U, ate + Vector2(0, -0.02 * U)]
	c.chegou.connect(chegou)
	pai.add_child(c)


## A lanterna estoura: clarão e onda no chão.
static func estouro(pai: Node, lanterna: Vector2, pe: Vector2) -> void:
	Aju.clarao(pai, lanterna, 0.20 * U, 1.2, 0.9, 5)
	var o := Aju.quadrado(pai, Cova.ONDA, Vector2(0.55, 0.275) * U)
	o.position = pe
	o.z_index = -2
	var tw := o.create_tween()
	tw.tween_method(func(x: float): (o.material as ShaderMaterial).set_shader_parameter("anda", x), 0.0, 1.0, 0.9)
	tw.tween_callback(o.queue_free)


## A sombra sobe da poça onde a alma caiu. nasceu() quando fica de pé (hora de trocar pelo aliado).
class Brota:
	extends Node2D
	signal nasceu
	var item: EquipmentItem
	var dir := "S"
	var esc := 1.0
	var t := 0.0
	var poca: Sprite2D
	var vulto: AnimatedSprite2D
	var raio := 30.0
	var sem := 1.0
	var _foi := false

	func _ready() -> void:
		var meia := float(item.get_meta("topo", 90.0)) * esc
		raio = clampf(meia * 0.32, 24.0, 70.0)
		sem = float(randi_range(2, 20))
		poca = Aju.quadrado(self, LUZ, Vector2.ONE, {"modo": 2.0, "sem": sem})
		poca.z_index = -1
		Aju.clarao(self, Vector2(0, -6), raio * 1.3, 0.95, 0.4, 1)
		vulto = AnimatedSprite2D.new()
		vulto.sprite_frames = item.sprite_frames
		vulto.animation = "idle_" + dir
		vulto.scale = Vector2.ONE * item.sprite_scale * esc
		vulto.material = Cova.Aj.material_sombra()
		(vulto.material as ShaderMaterial).set_shader_parameter("sem", sem)
		vulto.visible = false
		add_child(vulto)

	func _process(delta: float) -> void:
		t += delta
		var po := Aju.lim(t, 0.0, 0.25) * (1.0 - Aju.lim(t, 1.5, 2.2))
		poca.scale = Vector2(raio * 1.5, raio * 0.75) * maxf(po, 0.01)
		(poca.material as ShaderMaterial).set_shader_parameter("forca", po)
		(poca.material as ShaderMaterial).set_shader_parameter("brilho", 1.2 * (1.0 - Aju.lim(t, 0.3, 1.5)))
		var sobe: float = Cova.Aj._curva([[0.0, 0.0], [0.25, 0.12], [0.55, 0.45], [0.80, 0.62], [1.15, 1.0]], t)
		vulto.visible = sobe > 0.0 and not _foi
		if vulto.visible:
			vulto.offset = item.anchor + Vector2(0, float(item.get_meta("topo", 90.0)) * esc * (1.0 - sobe)) / vulto.scale.x
			vulto.frame = int(t * 6.0) % vulto.sprite_frames.get_frame_count(vulto.animation)
			var mt := vulto.material as ShaderMaterial
			mt.set_shader_parameter("cova", Vector4(global_position.x, global_position.y, raio * 1.05, sem) if sobe < 1.0 else Vector4.ZERO)
			mt.set_shader_parameter("clarao", 0.55 * Aju.lim(t, 0.95, 1.1) * (1.0 - Aju.lim(t, 1.1, 1.7)))
			mt.set_shader_parameter("luz", 0.6 * (1.0 - Aju.lim(t, 1.0, 2.0)))
			Cova.Aj.recorte(vulto)
		if t >= 1.45 and not _foi:
			_foi = true
			vulto.visible = false
			nasceu.emit()
		if t > 2.2:
			queue_free()


static func brotar(pai: Node, onde: Vector2, json_path: String, tamanho: float, dir: String) -> Brota:
	var it := Actor.sprite_body(json_path)
	if it == null or not it.sprite_frames.has_animation("idle_" + dir):
		return null
	var b := Brota.new()
	b.item = it
	b.dir = dir
	b.esc = tamanho
	b.position = onde
	pai.add_child(b)
	return b
