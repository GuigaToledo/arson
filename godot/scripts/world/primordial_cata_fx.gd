extends RefCounted
## Cataclismo Primordial no visual aprovado (prompts/previa-cataclismo-isometrico.html): Céu Partido. O céu de
## vidro racha, abre um rasgo para um cosmo com os dois elementos da classe em guerra, chovem lanças de vidro e
## tudo vira um impacto só. Só desenho: o dano é do prim_ctl. Tudo fica preso ao lugar do lançamento.
## Os shaders cata_* usam o tempo da cena inteira (T0, TF e X abaixo). Sem class_name: use preload.

const Fx := preload("res://scripts/world/fogo_fx.gd")
const Granizo := preload("res://scripts/world/granizo_fx.gd")
const COSMO := preload("res://shaders/cata_cosmo.gdshader")
const CHAO := preload("res://shaders/cata_chao.gdshader")
const CACOS := preload("res://shaders/cata_cacos.gdshader")
const AR := preload("res://shaders/cata_ar.gdshader")
const VOA := preload("res://shaders/cata_voa.gdshader")
const BATE := preload("res://shaders/cata_bate.gdshader")
const BUM := preload("res://shaders/cata_bum.gdshader")
const TELA := preload("res://shaders/cata_tela.gdshader")
const TEX_RAIZ := preload("res://assets/vf/magia/floresta_raiz.png")
const U := 330.0             # pixels por unidade (Fx.U)
const COMECO := 0.35         # a cena entra com o raio já saindo do cajado
const T0 := 1.3              # primeira onda; as outras vêm a cada 1,5 s
const TF := 7.3              # a esfera bate no chão: silêncio
const X := 7.68              # mega explosão
const FIM := 11.9
const VOO := 0.46            # queda de cada lança
const LIMITES := [0.30, 0.52, 0.75, 0.97]    # até onde o rasgo abre em cada onda
const CEU := 0.87            # altura do rasgo acima dos pés, em unidades
const CORES := [[Vector3(1.0, 0.34, 0.05), Vector3(0.42, 0.56, 1.0)], [Vector3(0.28, 0.78, 1.0), Vector3(0.50, 0.95, 0.20)],
	[Vector3(1.0, 0.07, 0.06), Vector3(0.58, 0.24, 1.0)]]

static var _malha_ceu: ArrayMesh
static var _dados_ceu: ImageTexture


## Retângulo com shader; o tempo quem dá é o Palco.
class Folha:
	extends Node2D
	var area := Rect2()

	func _draw() -> void:
		draw_rect(area, Color.WHITE)


## Dono da cena: conta o tempo, repassa para os materiais e solta o que nasce no caminho.
class Palco:
	extends Node2D
	var t := COMECO
	var mats: Array = []
	var fila: Array = []     # [quando, função], em ordem

	func _process(delta: float) -> void:
		t += delta
		while not fila.is_empty() and float(fila[0][0]) <= t:
			(fila.pop_front()[1] as Callable).call()
		if t >= FIM:
			queue_free()
			return
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("t", t)


static func _tex(nome: String) -> Texture2D:
	return load("res://assets/vf/magia/primcata_%s.webp" % nome)


# ------------------------------------------------------------ malhas
## Malha 2D de n vértices soltos; o que cada um é (12 números) vai numa textura.
static func _malha(v: PackedFloat32Array) -> Array:
	var n := v.size() / 12
	var linhas := ceili(n / 256.0)
	v.resize(linhas * 256 * 12)
	var img := Image.create_from_data(768, linhas, false, Image.FORMAT_RGBAF, v.to_byte_array())
	var pts := PackedVector2Array()
	pts.resize(n)
	for i in n:      # posição qualquer, só para a malha não ser vazia
		pts[i] = Vector2(i % 2, (i / 2) % 2)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return [m, ImageTexture.create_from_image(img)]


## Os cacos do céu (data/cata_cacos.json, dos de fora para os de dentro): cada polígono vira uma placa grossa.
static func _ceu() -> void:
	if _malha_ceu != null:
		return
	var v := PackedFloat32Array()
	for c in JSON.parse_string(FileAccess.get_file_as_string("res://data/cata_cacos.json")):
		var q: Array[Vector2] = []
		for i in c.p.size() / 2:
			q.append(Vector2(c.p[i * 2], c.p[i * 2 + 1]))
		var area := 0.0
		var o := Vector2.ZERO
		for i in q.size():
			var k := q[i].cross(q[(i + 1) % q.size()])
			area += k
			o += (q[i] + q[(i + 1) % q.size()]) * k
		o /= 3.0 * area
		var esp: float = 0.011 + 0.012 * float(c.r)
		var pecas := [[], [], []]      # lados primeiro, depois as costas e a frente
		for i in q.size():
			var a := q[i]
			var b := q[(i + 1) % q.size()]
			var nn := Vector2(b.y - a.y, a.x - b.x).normalized()
			var h := absf((o - a).dot(nn))
			for e in [[a, esp], [b, esp], [b, -esp], [a, esp], [b, -esp], [a, -esp]]:
				pecas[0].append([e[0], e[1], 2.0, float(c.v[i]), nn])      # hora em que o vizinho cai
			for f in [[1, -esp, 1.0], [2, esp, 0.0]]:
				for e in [[o, h], [a, 0.0], [b, 0.0]]:
					pecas[f[0]].append([e[0], f[1], f[2], e[1], Vector2.ZERO])
		for p in pecas:
			for e in p:
				v.append_array([e[0].x, e[0].y, e[1], e[2], o.x, o.y, e[3], c.r, e[4].x, e[4].y, c.tr, c.ab])
	var r := _malha(v)
	_malha_ceu = r[0]
	_dados_ceu = r[1]


## Pontas de vidro das lanças: duas pirâmides de seis lados coladas.
static func _pontas(lancas: Array) -> Array:
	var v := PackedFloat32Array()
	for l in lancas:
		var s: float = l.s + 200.0 * l.lado
		for i in 6:
			var a := Vector3(cos((i - 0.5) * 1.0472) * 0.021, 0.0, sin((i - 0.5) * 1.0472) * 0.021)
			var b := Vector3(cos((i + 0.5) * 1.0472) * 0.021, 0.0, sin((i + 0.5) * 1.0472) * 0.021)
			for e in [[Vector3(0, -0.085, 0), 1.0], [a, 0.0], [b, 0.0], [Vector3(0, 0.060, 0), 11.0], [a, 10.0], [b, 10.0]]:
				v.append_array([e[0].x, e[0].y, e[0].z, 10.0 + i, l.b.x, l.b.y, e[1], s, l.o.x, l.o.y, l.sai, VOO])
	return _malha(v)


# ------------------------------------------------------------ peças
static func _mat(p: Palco, sh: Shader, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("t", p.t)
	m.set_shader_parameter("u", U)
	for k in p.get_meta("base"):
		m.set_shader_parameter(k, p.get_meta("base")[k])
	for k in par:
		m.set_shader_parameter(k, par[k])
	p.mats.append(m)
	return m


static func _folha(p: Palco, sh: Shader, area: Rect2, z: int, par := {}, pos := Vector2.ZERO) -> Folha:
	var f := Folha.new()
	f.area = area
	f.z_index = z
	f.position = pos
	f.material = _mat(p, sh, par)
	p.add_child(f)
	return f


static func _vidro(p: Palco, malha: ArrayMesh, dados: Texture2D, modo: float, z: int) -> MeshInstance2D:
	var n := MeshInstance2D.new()
	n.mesh = malha
	n.z_index = z
	n.material = _mat(p, CACOS, {"dados": dados, "u_modo": modo})
	p.add_child(n)
	# a malha de verdade só existe no shader: sem isto ela sumiria assim que a origem saísse da tela
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-1400, -1300, 2800, 2300))
	return n


static func _tira(p: Palco, n: Node2D) -> void:
	p.mats.erase(n.material)
	n.queue_free()


# ------------------------------------------------------------ a cena
## 0 Arcanista, 1 Druida, 2 Necromancer.
static func numero(vocacao: String, els: Array) -> int:
	if vocacao == "necromancer":
		return 2
	return 1 if vocacao == "druida" or (vocacao == "" and els.any(func(e): return e in ["agua", "gelo", "natureza", "terra"])) else 0


## Começa a cena em `pos` (pés do mago). Devolve {palco, lancas}; cada lança tem `imp` (hora do impacto no tempo
## da cena), `pos` (no mundo) e `lado` (0 ou 1: qual dos dois elementos em guerra).
static func ceu_partido(pai: Node, pos: Vector2, classe: int, raio_tiles: float) -> Dictionary:
	_ceu()
	var p := Palco.new()
	p.position = pos
	var tela := SubViewport.new()
	tela.size = Vector2i(640, 400)
	tela.disable_3d = true
	tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	p.add_child(tela)
	p.set_meta("base", {"u_cl": float(classe), "KA": CORES[classe][0], "KB": CORES[classe][1]})
	var fundo := ColorRect.new()
	fundo.size = Vector2(640, 400)
	fundo.material = _mat(p, COSMO, {})
	tela.add_child(fundo)
	p.get_meta("base")["cosmo"] = tela.get_texture()
	p.get_meta("base")["expl"] = _tex("explosao")

	var lancas := []
	for m in 36:
		var sai := T0 + 0.12 + m * 0.15
		var k: float = LIMITES[mini(3, int((sai - T0) / 1.5))]
		var lado := m % 2
		var no := Iso.to_screen(Vector2.from_angle(randf() * TAU) * randf_range(1.0, raio_tiles))
		lancas.append({"sai": sai, "imp": sai + VOO, "lado": lado, "s": randf_range(0.05, 0.95), "pos": pos + no,
			"b": Vector2(no.x / U, -no.y / U - 0.40),
			"o": Vector2((1.0 if lado == 1 else -1.0) * randf_range(0.12, 0.87) * k, CEU - 0.40 + randf_range(-0.25, 0.25) * k)})

	var chao := raio_tiles * Fx.TILE_RX * 1.3
	_folha(p, CHAO, Fx._quad(chao, chao * 0.52), -3, {"rachas": _tex("rachas")})
	_vidro(p, _malha_ceu, _dados_ceu, 0.0, 7)
	_vidro(p, _malha_ceu, _dados_ceu, 1.0, 8)
	var ar := _folha(p, AR, Rect2(-1.75 * U, -1.75 * U, 3.5 * U, 2.05 * U), 9)
	var pontas := _pontas(lancas)
	var vid := _vidro(p, pontas[0], pontas[1], 3.0, 11)
	_vidro(p, _malha_ceu, _dados_ceu, 2.0, 13)
	var copia := BackBufferCopy.new()
	copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	copia.z_index = 14
	p.add_child(copia)
	_folha(p, TELA, Fx._quad(2600, 1600), 14)

	for l in lancas:
		p.fila.append([l.sai, _voa.bind(p, l, classe)])
		p.fila.append([l.imp, _bate.bind(p, l, classe)])
	for k in 4:
		p.fila.append([T0 + 1.5 * k, func(): SpellArt.shake(p, 6.0 + k, 0.45)])
	p.fila.append([TF, func():
		_tira(p, ar)
		_tira(p, vid)])
	p.fila.append([X, func():
		SpellArt.shake(p, 20.0, 1.3)
		SpellFx.flash(pai, pos + Vector2(0, -60), Color(1.0, 0.95, 0.9), 3.0, 4.0, 0.9)
		_folha(p, BUM, Rect2(-2.0 * U, -2.1 * U, 4.0 * U, 2.9 * U), 12)])
	p.fila.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	pai.add_child(p)
	return {"palco": p, "lancas": lancas}


static func _voa(p: Palco, l: Dictionary, classe: int) -> void:
	var de := Vector2(l.o.x, -(l.o.y + 0.40)) * U
	var ate := Vector2(l.b.x, -(l.b.y + 0.40)) * U
	var area := Rect2(de, Vector2.ZERO).expand(ate).grow(70.0)
	var f := _folha(p, VOA, area, 10, {"u_o": l.o + Vector2(0, 0.40), "u_b": l.b + Vector2(0, 0.40), "u_ini": l.sai, "u_e": float(classe * 2 + l.lado), "u_s": l.s * 30.0})
	p.fila.append([l.imp, func(): _tira(p, f)])
	p.fila.sort_custom(func(a, b): return float(a[0]) < float(b[0]))


static func _bate(p: Palco, l: Dictionary, classe: int) -> void:
	var e: int = classe * 2 + l.lado
	var no: Vector2 = l.pos - p.position
	var f := _folha(p, BATE, Rect2(-0.62 * U, -1.05 * U, 1.24 * U, 1.35 * U), 5, {"raiz": TEX_RAIZ, "u_ini": l.imp, "u_e": float(e), "u_s": l.s * 30.0}, no)
	if e == 2:
		Granizo.broto(p.get_parent(), l.pos, randf_range(52.0, 74.0), 1.35)
	p.fila.append([l.imp + 1.36, func(): _tira(p, f)])
	p.fila.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
