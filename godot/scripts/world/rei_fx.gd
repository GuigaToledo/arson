extends RefCounted
## Efeitos do Rei do Abismo no visual aprovado (prompts/previa-rei-abismo-isometrico.html). Só desenho: as regras ficam em
## game/rei_abismo.gd, que recebe os avisos (`marco`) nos instantes certos.
## As cenas são escritas nas medidas da prévia (1 unidade = U pixels, y para cima) e refeitas a cada quadro.
## Sem class_name: use preload.

const Cova := preload("res://scripts/world/cova_fx.gd")
const Alma := preload("res://scripts/world/ceifador_fx.gd")
const CORPO := preload("res://shaders/rei_corpo.gdshader")
const POSSUIDO := preload("res://shaders/rei_possuido.gdshader")
const PECA := preload("res://shaders/rei_peca.gdshader")
const PECA_NECRO := preload("res://shaders/necro_peca.gdshader")
const PECA_NECRO3 := preload("res://shaders/necro_peca3.gdshader")
const PECA_NECRO2 := preload("res://shaders/necro_peca2.gdshader")
const PECA_MAGO := preload("res://shaders/mago_peca.gdshader")
const CHAO := preload("res://shaders/rei_chao.gdshader")
const RASTRO := preload("res://shaders/rei_rastro.gdshader")
const FITA := preload("res://shaders/rei_fita.gdshader")
const U := 234.0


class Aju:
	static var _mats := {}
	static var _fita: ShaderMaterial

	static func peca(modo: int) -> ShaderMaterial:
		if not _mats.has(modo):
			var m := ShaderMaterial.new()
			m.shader = PECA_MAGO if modo >= 40 else PECA_NECRO3 if modo >= 32 else PECA_NECRO2 if modo >= 27 else (PECA_NECRO if modo >= 22 else PECA)
			m.set_shader_parameter("modo", float(modo))
			_mats[modo] = m
		return _mats[modo]

	static func fita() -> ShaderMaterial:
		if _fita == null:
			_fita = ShaderMaterial.new()
			_fita.shader = FITA
		return _fita

	static func h(a: float, b := 0.0) -> float:
		return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)

	static func lim(x: float, a: float, b: float) -> float:
		return clampf((x - a) / (b - a), 0.0, 1.0)

	static func sv(x: float) -> float:
		return x * x * (3.0 - 2.0 * x)

	## Placa no chão com o sombreador do portal (0), da poça (1) ou do talho (2).
	static func placa(pai: Node, modo: float, meia: float, z := -3) -> Cova.Chao:
		var c := Cova.Chao.new()
		c.area = Rect2(-meia * U, -meia * U * 0.5, meia * U * 2.0, meia * U)
		var m := ShaderMaterial.new()
		m.shader = CHAO
		m.set_shader_parameter("modo", modo)
		m.set_shader_parameter("un", U)
		c.material = m
		c.z_index = z
		pai.add_child(c)
		return c


## Retângulos do mesmo modo e da mesma faixa de profundidade, num desenho só.
class Camada:
	extends Node2D
	var itens: Array = []
	var maos: Array = []
	var _tinha := false

	func fechar() -> void:
		if _tinha or not itens.is_empty() or not maos.is_empty():
			queue_redraw()
		_tinha = not itens.is_empty() or not maos.is_empty()

	func _draw() -> void:
		var tx := Cova.Aj._textura()
		for i in itens:
			draw_set_transform(i[0] - position, i[2])
			draw_texture_rect(tx, Rect2(-i[1], i[1] * 2.0), false, i[3])
		draw_set_transform(Vector2.ZERO)
		for i in maos:
			draw_texture_rect_region(Cova.MAOS, Rect2(i[0] - position, i[1]), i[2], i[3])


## Base das cenas. Quem herda escreve em `quadro()` com poe(), luz(), fio() e mao().
class Cena:
	extends Node2D
	signal marco(nome: String)
	const FAIXA := 26.0            # altura de cada faixa de profundidade, em pixels
	var t := 0.0
	var dur := 1.0
	var forca := 1.0               # cai a zero quando a cena é cortada no meio
	var ordena := true             # falso: tudo numa camada só, junto de quem a carrega
	var vive := Callable()         # deixou de valer (o Rei caiu): a cena se apaga
	var _camadas := {}
	var _fios: Array = []
	var _fio_n := 0
	var _marcos := {}

	func _ready() -> void:
		y_sort_enabled = ordena
		montar()
		_passo()

	func montar() -> void:
		pass

	func quadro() -> void:
		pass

	func _process(delta: float) -> void:
		t += delta
		if vive.is_valid() and not vive.call():
			forca = maxf(0.0, forca - delta * 3.0)
			if forca <= 0.0:
				queue_free()
				return
		if dur > 0.0 and t > dur:
			queue_free()
			return
		_passo()

	func _passo() -> void:
		for c in _camadas.values():
			c.itens.clear()
			c.maos.clear()
		_fio_n = 0
		quadro()
		for c in _camadas.values():
			c.fechar()
		for i in range(_fio_n, _fios.size()):
			_fios[i].visible = false

	func uma_vez(nome: String, quando: float) -> void:
		if t >= quando and not _marcos.has(nome) and forca >= 1.0:
			_marcos[nome] = true
			marco.emit(nome)

	func _camada(modo: int, z: float) -> Camada:
		var f := roundi(-z * U / FAIXA) if ordena else 0
		if z <= -8.0:
			f = 9999                                  # por cima de tudo
		elif z >= 8.0:
			f = -9999                                 # no chão
		var ch := modo * 100000 + f
		if not _camadas.has(ch):
			var c := Camada.new()
			if modo > 0:
				c.material = Aju.peca(modo)
			if f == 9999:
				c.z_index = 5
			elif f == -9999:
				c.z_index = -2
			else:
				c.position.y = f * FAIXA if ordena else 0.0
			add_child(c)
			_camadas[ch] = c
		return _camadas[ch]

	## z = altura na tela que decide quem fica na frente (como na prévia); TOPO e PISO saem da ordem.
	func poe(modo: int, z: float, x: float, y: float, w: float, h_: float, a: float, s := 0.0, b := 0.0, luz_ := 0.0, giro := 0.0) -> void:
		a *= forca
		if a <= 0.004:
			return
		_camada(modo, z).itens.append([Vector2(x, -y) * U, Vector2(w, h_) * U, -giro, Color(a, clampf(b, 0.0, 1.0), fposmod(s, 32.0) / 32.0, clampf(luz_ * 0.25 + 0.5, 0.0, 1.0))])

	## Luz no chão. tam negativo = violeta.
	func luz(x: float, y: float, tam: float, f: float) -> void:
		var r := absf(tam) * 1.3
		poe(20, 9.0, x, y, r, r * 0.5, f, 0.0, 0.0, signf(tam))

	func clarao(x: float, y: float, r: float, a: float, z: float, s := 1.0, violeta := false) -> void:
		poe(10, z, x, y, r, r, a, s, 0.0, -1.0 if violeta else 1.0)

	func onda(x: float, y: float, u: float, r: float, luz_ := 1.0, d := 0.95) -> void:
		if u >= 0.0 and u <= d:
			var w := u / d
			poe(6, 9.0, x, y, r, r * 0.5, 1.05 * (1.0 - w), 0.0, 1.0 - pow(1.0 - w, 2.2), luz_)

	func fumo(x: float, y: float, n: int, r: float, s: float, a: float, luz_ := 0.5) -> void:
		for j in n:
			var k := t * 0.45 + Aju.h(j, s)
			var w := fposmod(k, 1.0)
			var c := floorf(k)
			var dy := (Aju.h(j, s + 1.0) - 0.5) * r
			poe(3, y + dy, x + (Aju.h(j, c + s) - 0.5) * r * 1.7, y + dy + 0.03 + 0.20 * w, 0.045 + 0.075 * w, 0.036 + 0.060 * w, a * sin(w * PI), j * 2.3 + s, w * 0.6, luz_ * (1.0 - w))

	func brasas(x: float, y: float, n: int, r: float, s: float, a: float, alto := 0.5) -> void:
		for j in n:
			var k := t * (0.35 + 0.45 * Aju.h(j, s)) + Aju.h(j, s + 3.0)
			var w := fposmod(k, 1.0)
			var c := floorf(k)
			poe(11, y - 0.02, x + (Aju.h(j, c + s) - 0.5) * 2.0 * r + 0.03 * sin(w * 7.0 + j), y + (Aju.h(j, c + s + 5.0) - 0.5) * r + alto * w, 0.0085 * (1.0 - 0.6 * w), 0.006, a * (1.0 - w), j, 0.0, 0.0, 1.2 + 0.7 * sin(j + w * 4.0))

	func pedras(x: float, y: float, u: float, n: int, f: float, s: float) -> void:
		if u < 0.0 or u > 1.5:
			return
		for i in n:
			var an := Aju.h(i, s) * TAU
			var v := (0.22 + 0.36 * Aju.h(i, s + 1.0)) * f
			var px := x + cos(an) * v * u
			var py := y + sin(an) * v * 0.5 * u
			var z := (0.55 + 0.65 * Aju.h(i, s + 2.0)) * f * u - 1.35 * u * u
			var tm := 0.009 + 0.020 * Aju.h(i, s + 3.0)
			if z < 0.0 and u > 0.2:
				poe(4, py, px, py + tm * 0.4, tm, tm * 0.8, 1.0 - Aju.lim(u, 0.9, 1.5), i * 3.7, 0.0, 0.35 * (1.0 - Aju.lim(u, 0.2, 1.0)), i)
			else:
				poe(4, py, px, py + maxf(0.0, z), tm, tm, 1.0, i * 3.7, 0.0, 1.0 - Aju.lim(u, 0.0, 1.0), i + u * 6.0 * (Aju.h(i, s + 4.0) - 0.5))

	func negras(x: float, y: float, k: float, a: float, s: float, n := 5) -> void:
		for i in n:
			poe(16, y + (Aju.h(i, s + 1.0) - 0.62) * 0.02, x + (Aju.h(i, s) - 0.5) * 0.15 * k, y + 0.055 * k + 0.02 * Aju.h(i, s + 2.0), 0.072 * k, 0.110 * k * (0.7 + 0.6 * Aju.h(i, s + 4.0)), a, s * 7.0 + i * 3.0)

	func gotas(x: float, y: float, n: int, r: float, s: float, a: float, cai := 0.25) -> void:
		for j in n:
			var k := t * (0.6 + 0.5 * Aju.h(j, s)) + Aju.h(j, s + 3.0)
			var w := fposmod(k, 1.0)
			var c := floorf(k)
			var q := (0.35 + 0.6 * Aju.h(j, c)) * 0.026
			poe(18, y - 0.02, x + (Aju.h(j, c + s) - 0.5) * 2.0 * r, y + (Aju.h(j, c + s + 5.0) - 0.5) * r - cai * w * w, q, q * (1.0 + w * 0.5), a * (1.0 - w * w), j * 2.7 + c)

	## Mão de osso que sai do chão, segura e volta.
	func mao(x: float, y: float, u: float, dura: float, i: float, km: float, tinta := Color.WHITE) -> void:
		var f := u / 0.55 * 7.0 if u < 0.55 else (7.5 + 1.4 * sin(t * 7.0 + i) if u < dura else 9.0 + (u - dura) / 0.4 * 4.0)
		if u < 0.0 or f > 12.9 or forca < 0.5:
			return
		var e := km * U
		_camada(0, y - 0.004).maos.append([Vector2(x, -y) * U - Vector2(128, 196) * e, Vector2(256, 256) * e, Rect2(roundi(f) * 256, floori(Aju.h(i, 4.0) * 8.0) * 256, 256, 256), tinta])
		if u < 0.6:
			poe(3, y - 0.006, x, y + 0.02, 0.05 + 0.07 * u, 0.035 + 0.05 * u, 0.6 * (1.0 - u / 0.6), i, u)

	## Fio trançado de A até B (unidades da prévia). q = quanto já saiu; cor 0 = sangue, 1 = sombra.
	func fio(a: Vector2, b: Vector2, arco: float, larg: float, cor: float, s: float, q: float, al: float, frente := true) -> void:
		al *= forca
		if q <= 0.0 or al <= 0.0 or q > 2.1:
			return
		if _fio_n >= _fios.size():
			var n := FaixaCor.new()
			n.material = Aju.fita()
			add_child(n)
			_fios.append(n)
		var fx: FaixaCor = _fios[_fio_n]
		_fio_n += 1
		fx.visible = true
		fx.z_index = 4 if frente else -1
		var d := b - a
		var nl := Vector2(-d.y, d.x) / maxf(d.length(), 0.001)
		var p := PackedVector2Array()
		for i in 21:
			var u := i / 20.0
			var e := sin(u * PI)
			p.append(a + d * u + nl * (0.020 * sin(u * 9.0 - t * 6.0 + s) * e + arco * 0.35 * e) + Vector2(0, absf(arco) * e))
		var v := PackedVector2Array()
		var uv := PackedVector2Array()
		var cs := PackedColorArray()
		var c := Color(al, cor, fposmod(s, 32.0) / 32.0, q / 2.5)
		for i in 21:
			var dd := p[mini(20, i + 1)] - p[maxi(0, i - 1)]
			var lado := Vector2(-dd.y, dd.x) / maxf(dd.length(), 0.0001) * larg
			for k in 2:
				var pt := p[i] + lado * (1.0 - 2.0 * k)
				v.append(Vector2(pt.x, -pt.y) * U)
				uv.append(Vector2(i / 20.0, k))
				cs.append(c)
		fx.refazer(v, uv, cs)


class FaixaCor:
	extends MeshInstance2D

	func _init() -> void:
		mesh = ArrayMesh.new()

	func refazer(pts: PackedVector2Array, uvs: PackedVector2Array, cores: PackedColorArray) -> void:
		var am := mesh as ArrayMesh
		am.clear_surfaces()
		var v := []
		v.resize(Mesh.ARRAY_MAX)
		v[Mesh.ARRAY_VERTEX] = pts
		v[Mesh.ARRAY_TEX_UV] = uvs
		v[Mesh.ARRAY_COLOR] = cores
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, v, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)


const TOPO := -9.0
const PISO := 9.0


## Fogo ao longo da espada. O Rei diz onde estão a base e a ponta (pixels a partir do pé).
class Lamina:
	extends Cena
	var base := Vector2.ZERO
	var ponta := Vector2(0, -50)
	var fogo := 1.0

	func _init() -> void:
		ordena = false
		dur = 0.0

	func quadro() -> void:
		if fogo <= 0.01:
			return
		var b := Vector2(base.x, -base.y) / U
		var e := Vector2(ponta.x, -ponta.y) / U
		for i in 15:
			var u := (i + 0.5) / 15.0
			var k := fogo * (0.8 + 0.35 * Aju.h(i, floorf(t * 11.0))) * (1.0 - 0.45 * u) * (0.75 + 0.4 * Aju.h(i, 5.0))
			var p := b.lerp(e, u)
			poe(5, 0.0, p.x + 0.004 * sin(t * 9.0 + i), p.y + 0.034 * k, 0.050 * k, 0.050 * k, 0.55, i * 3.1)
		for i in 4:
			var p := b.lerp(e, (i + 0.5) / 4.0)
			clarao(p.x, p.y, 0.075 * fogo, 0.30 * fogo, 0.0, i)
		for i in 9:
			var k := t * (0.55 + 0.3 * Aju.h(i, 2.0)) + Aju.h(i, 9.0)
			var w := fposmod(k, 1.0)
			var p := b.lerp(e, Aju.h(i, floorf(k)))
			poe(11, 0.0, p.x + 0.03 * sin(w * 5.0 + i), p.y + 0.13 * w, 0.0055 * (1.0 - w * 0.6), 0.0045, fogo * (1.0 - w) * 0.9, i, 0.0, 0.0, 1.4)


## Chegada: rachaduras, poço de sangue, coluna de luz. O Rei sobe de joelhos em brasa, esfria e abre as asas.
class Chegada:
	extends Cena
	const R0 := 0.34
	const T0 := 1.55               # começa a subir
	const NO_CHAO := 2.90          # chegou à altura do chão
	const ABRE := 3.0              # levanta e abre as asas (1,25 s)
	const PULSO := 3.75
	var raio := 0.0
	var _chao: Cova.Chao

	func montar() -> void:
		dur = 6.9
		_chao = Aju.placa(self, 0.0, 0.78)

	func quadro() -> void:
		var u := t
		var ab := Aju.sv(Aju.lim(u, 0.45, 1.45)) * (1.0 - Aju.sv(Aju.lim(u, 4.6, 5.7)))
		var br := Aju.lim(u, 0.05, 0.5) * (1.0 - Aju.lim(u, 4.8, 6.6)) * forca
		var co := Aju.sv(Aju.lim(u, 0.9, 1.8)) * (1.0 - Aju.sv(Aju.lim(u, 3.4, 4.3)))
		raio = R0 * ab
		var m := _chao.material as ShaderMaterial
		m.set_shader_parameter("raio", raio)
		m.set_shader_parameter("forca", br)
		m.set_shader_parameter("racha", Aju.sv(Aju.lim(u, 0.0, 1.2)) * (1.0 - Aju.lim(u, 6.2, 6.9)) * forca)
		luz(0, 0, 1.25, 1.05 * br * (0.35 + 0.65 * ab) * (1.0 + 0.10 * sin(t * 19.0) + 0.06 * sin(t * 31.0)))
		if co > 0.0:
			poe(12, 0.05, 0, 0.55, R0 * 1.02, 0.56, 0.62 * co, 2.0)
			poe(12, -0.12, 0, 0.31, R0 * 0.95, 0.40, 0.30 * co, 7.0)
		if ab > 0.2:
			var a := ab * (1.0 - Aju.lim(u, 3.6, 4.6) * 0.6)
			for i in 18:
				var g := i / 18.0 * TAU + 0.2 * Aju.h(i, 6.0)
				var k := 0.75 + 0.7 * Aju.h(i, 3.0)
				var y := sin(g) * raio * 0.465
				poe(5, y, cos(g) * raio * 0.93, y + 0.075 * k, 0.080 * k, 0.098 * k, (0.85 if sin(g) > 0.0 else 0.55) * a, i * 2.7)
			fumo(0, 0, 9, R0 * 1.2, 3.0, 0.50 * ab, 0.9)
			brasas(0, 0, 26, R0 * 0.9, 5.0, ab, 0.75)
		var p := u - PULSO
		onda(0, 0, p, 1.15, 1.0, 1.0)
		onda(0, 0, p - 0.10, 1.3, 0.15, 1.2)
		pedras(0, 0, p, 22, 1.0, 3.0)
		if p > 0.0 and p < 0.5:
			clarao(0, 0.25, 0.30 + 0.7 * p, 1.0 - p / 0.5, 0.06, 3.0)
		uma_vez("sobe", T0)
		uma_vez("chao", NO_CHAO)
		uma_vez("abre", ABRE)
		uma_vez("pulso", PULSO)
		uma_vez("fim", ABRE + 1.25)


## Talho em brasa que cada golpe deixa no chão.
class Talho:
	extends Cena
	var ang := 0.0
	var _chao: Cova.Chao

	func montar() -> void:
		dur = 2.4
		_chao = Aju.placa(self, 2.0, 0.55)
		(_chao.material as ShaderMaterial).set_shader_parameter("angulo", ang)

	func quadro() -> void:
		(_chao.material as ShaderMaterial).set_shader_parameter("forca", (1.0 - Aju.lim(t, 0.5, 2.4)) * forca)


## Meia-lua de fogo: segue em frente e deixa o chão queimando. `frente` = onde ela está agora (pixels, no mundo).
class MeiaLua:
	extends Cena
	const VOO := 1.45
	var ang := 0.0                 # direção na tela, 0 = direita, crescendo para cima
	var alc := 2.2                 # unidades da prévia
	var frente := Vector2.ZERO
	var _v := Vector2.ZERO

	func montar() -> void:
		dur = 3.2
		_v = Vector2(cos(ang), sin(ang) * 0.5)

	func onde(w: float) -> float:
		return alc * (1.0 - pow(1.0 - clampf(w / VOO, 0.0, 1.0), 1.25)) * 0.92

	func quadro() -> void:
		var s := onde(t) / (alc * 0.92)
		var c := _v * onde(t)
		var r := (0.40 + 0.10 * s) * (1.0 + 0.35 * s)
		frente = global_position + Vector2(c.x + _v.x * r * 0.8, -(c.y + _v.y * r * 0.8)) * U
		if t < VOO:
			var al := Aju.lim(t, 0.0, 0.05) * (1.0 - Aju.lim(t, VOO - 0.35, VOO))
			poe(13, c.y - 0.12, c.x, c.y + 0.035, r, r * 0.5, al, fposmod(ang, TAU))
			luz(c.x + _v.x * r * 0.8, c.y + _v.y * r * 0.8, 0.75, al)
			for j in 9:
				var b := (j / 8.0 - 0.5) * 1.7 + ang
				var y := c.y + sin(b) * r * 0.43 + 0.02
				poe(5, y - 0.03, c.x + cos(b) * r * 0.86, y + 0.045, 0.075, 0.062 * (0.7 + 0.6 * Aju.h(j, 1.0)), al * 0.7, j * 3.0)
		for j in 22:
			var k := (j + 0.5) / 22.0
			var z := t - VOO * (1.0 - pow(1.0 - k, 0.8))
			if z > 0.0 and z < 1.5:
				var d := 0.36 + (alc - 0.15) * k
				var y := _v.y * d + (Aju.h(j, 3.0) - 0.5) * 0.13 * _v.x
				poe(5, y, _v.x * d + (Aju.h(j) - 0.5) * 0.20 * -_v.y, y + 0.045, 0.062, 0.068 * (0.7 + 0.6 * Aju.h(j, 5.0)), 0.8 * Aju.lim(z, 0.0, 0.1) * (1.0 - Aju.lim(z, 0.5, 1.5)), j * 3.0)
		var g := Aju.lim(t, 0.0, VOO)
		luz(_v.x * (0.4 + (alc - 1.0) * g), _v.y * (0.4 + (alc - 1.0) * g), 0.7, 0.5 * (1.0 - Aju.lim(t, 1.3, 2.4)))


## Rugido: ondas de ar quente saindo da boca, poeira e pedras. boca em unidades da prévia.
class Rugido:
	extends Cena
	var boca := Vector2(0, 0.4)

	func montar() -> void:
		dur = 1.9

	func quadro() -> void:
		var a := Aju.lim(t, 0.0, 0.14) * (1.0 - Aju.lim(t, 0.82, 1.12))
		poe(8, TOPO, boca.x, boca.y, 0.66, 0.52, 0.85 * a, 4.0, fposmod(t * 0.95, 1.0))
		for k in [0.0, 0.42]:
			onda(0, 0, t - 0.05 - k, 1.05, 1.0, 0.9)
		clarao(boca.x, boca.y, 0.055, 0.85 * a, TOPO, 2.0)
		luz(0, 0, 1.2, 0.75 * a)
		pedras(0, 0, t - 0.05, 9, 0.55, 31.0)


## Sombra de medo em volta de quem foge.
class Medo:
	extends Cena
	var quem: Node2D
	var alto := 0.23

	func montar() -> void:
		dur = 2.4

	func quadro() -> void:
		if not is_instance_valid(quem) or quem.dead:
			queue_free()
			return
		global_position = quem.global_position
		var m := Aju.lim(t, 0.0, 0.25) * (1.0 - Aju.lim(t, 1.9, 2.4))
		for j in 3:
			var w := fposmod(t * 1.1 + j / 3.0, 1.0)
			poe(14, -0.02, (Aju.h(j, 2.0) - 0.5) * 0.07, alto + 0.09 * w, 0.026 + 0.02 * w, 0.032 + 0.02 * w, 0.8 * m * sin(w * PI), j * 3.0)


## Magia negra: a poça se espalha, mãos seguram quem está nela e a sombra explode (marco "explode").
class MagiaNegra:
	extends Cena
	const ABRE := 0.95
	const EXPLODE := 2.35
	const RAIO := 0.92
	var espada := Vector2.ZERO     # onde a ponta entrou, em unidades
	var presas: Array = []         # [nó, instante em que foi presa, tamanho]
	var _chao: Cova.Chao

	func montar() -> void:
		dur = 3.7
		_chao = Aju.placa(self, 1.0, 1.55)

	func quadro() -> void:
		var ab := Aju.sv(Aju.lim(t, 0.0, ABRE))
		var fim := Aju.lim(t, EXPLODE + 0.5, EXPLODE + 1.3)
		var fo := Aju.lim(t, 0.0, 0.15) * (1.0 - fim)
		var r := RAIO * ab
		var pul := 0.75 + 0.25 * sin(t * 7.0)
		var z := t - EXPLODE
		var m := _chao.material as ShaderMaterial
		m.set_shader_parameter("raio", r * (1.0 - 0.25 * fim))
		m.set_shader_parameter("forca", fo * (pul + (1.1 * exp(-z * 4.0) if z > 0.0 else 0.0)) * forca)
		luz(0, 0, -1.3, 0.8 * fo * pul)
		if t < 0.35:
			clarao(espada.x, espada.y + 0.02, 0.32, 1.0 - t / 0.35, -0.14, 1.0, true)
		pedras(0, 0, t, 14, 0.8, 9.0)
		onda(0, 0, t, 1.05, -1.0, 0.8)
		if ab > 0.1:
			for i in 20:
				var g := i / 20.0 * TAU + 0.3 * Aju.h(i, 6.0)
				var rr := r * (0.80 + 0.16 * Aju.h(i, 2.0))
				var k := 0.7 + 0.7 * Aju.h(i, 3.0)
				var y := sin(g) * rr * 0.5
				poe(16, y, cos(g) * rr, y + 0.06 * k, 0.085 * k, 0.105 * k, 0.9 * fo * ab, i * 2.7)
		for i in presas.size():
			var e: Array = presas[i]
			if is_instance_valid(e[0]):
				var d: Vector2 = (e[0].global_position - global_position) / U
				e[3] = Vector2(d.x, -d.y)
			var p: Vector2 = e[3]
			var gr: float = e[2]
			var n := 5 if gr > 1.3 else 4
			var pr: float = e[1]
			for j in n:
				var g := float(j) / n * TAU + i
				mao(p.x + cos(g) * 0.095 * gr, p.y + sin(g) * 0.045 * gr - 0.004, t - pr - 0.07 * j, EXPLODE - pr + 0.25, i * 7 + j, 0.00098 * minf(gr, 1.6), Color(0.80, 0.70, 0.95))
			if t > pr and t < EXPLODE:
				negras(p.x, p.y, 0.75 * gr, 0.75 * Aju.lim(t, pr, pr + 0.3), i * 3.0, 3)
			var w := z - 0.03 * i
			if w > 0.0 and w < 1.1:
				var sobe := Aju.sv(Aju.lim(w, 0.0, 0.16))
				for j in 7:
					poe(16, p.y - 0.01 - 0.002 * j, p.x + (j - 3) * 0.032 * gr, p.y + 0.30 * sobe, 0.13 * gr, 0.34 * (0.8 + 0.3 * Aju.h(j, i)) * sobe, 1.0 - Aju.lim(w, 0.45, 1.1), j * 5.0 + i)
				clarao(p.x, p.y + 0.14, 0.15 + 0.3 * w, 1.0 - Aju.lim(w, 0.0, 0.3), p.y - 0.031, i, true)
		for i in 9:
			var g := i * 0.7 + 0.2
			var rr := RAIO * (0.45 + 0.4 * Aju.h(i, 1.0))
			mao(cos(g) * rr, sin(g) * rr * 0.5, t - 0.6 - 0.1 * i, EXPLODE - 0.3 - 0.1 * i, i + 40.0, 0.00092, Color(0.80, 0.70, 0.95))
		onda(0, 0, z, 1.35, -1.0, 0.9)
		if z > 0.0 and z < 0.4:
			luz(0, 0, -1.5, 1.3 * (1.0 - z / 0.4))
		uma_vez("explode", EXPLODE)


## Sangue arrancado de quem está perto: corre até a mão, vira esfera e fecha as feridas (marco "fecha").
class Sangue:
	extends Cena
	const INI := 0.95
	const FECHA := 3.1
	var vitimas: Array = []        # [nó, altura do corpo em unidades, última posição]
	var mao_dele := Callable()     # posição da mão em pixels, no mundo

	func montar() -> void:
		dur = FECHA + 2.0

	func quadro() -> void:
		var mp: Vector2 = (mao_dele.call() - global_position) / U
		mp.y = -mp.y
		for i in vitimas.size():
			var e: Array = vitimas[i]
			if is_instance_valid(e[0]) and not e[0].dead:
				var d: Vector2 = (e[0].global_position - global_position) / U
				e[2] = Vector2(d.x, -d.y)
			var p: Vector2 = e[2]
			var th := FECHA - 0.45 + 0.12 * i
			var v := t - INI - 0.12 * i
			if v > 0.0 and t < FECHA + 0.7:
				var q := Aju.lim(v, 0.0, 0.6) + 1.05 * Aju.lim(t, th - 0.1, FECHA + 0.35)
				for j in 3:
					fio(p + Vector2((j - 1) * 0.045, (0.09 + 0.05 * j) * e[1]), mp, (j - 1) * 0.07 + 0.10, 0.044 - 0.006 * j, 0.0, i * 3 + j * 1.7, q - 0.07 * j, 1.0)
				var a := Aju.lim(v, 0.0, 0.3) * (1.0 - Aju.lim(t, th, th + 0.5))
				gotas(p.x, p.y + 0.18 * e[1], 6, 0.08, i * 4.0, a, 0.10)
				luz(p.x, p.y, 0.35, 0.35 * a)
		var o := Aju.lim(t, INI + 0.4, FECHA - 0.3) * (1.0 - Aju.lim(t, FECHA - 0.05, FECHA + 0.12))
		if o > 0.0:
			var k := 0.045 + 0.060 * o
			clarao(mp.x, mp.y + 0.02, 0.20 + 0.12 * o, 0.65 * o, TOPO)
			poe(18, TOPO, mp.x, mp.y + 0.02, k, k, 1.0, 1.0)
			luz(0, 0, 0.8, 0.7 * o)
			for j in 5:
				var g := t * 4.0 + j * 1.26
				poe(18, TOPO, mp.x + cos(g) * k * 1.25, mp.y + 0.02 + sin(g) * k * 0.56, 0.016, 0.016, 1.0, j * 4.0)
		var w := t - FECHA
		if w > 0.0 and w < 1.9:
			var a := Aju.lim(w, 0.0, 0.12) * (1.0 - Aju.lim(w, 1.2, 1.9))
			for j in 6:
				var g := j * 1.05 + w * 5.2
				var al := 0.05 + 0.50 * fposmod(j / 6.0 + w * 0.55, 1.0)
				var r := 0.20 * (1.0 - 0.35 * al)
				var frente := sin(g + 0.75) < 0.0
				fio(Vector2(cos(g) * r, al + sin(g) * r * 0.4), Vector2(cos(g + 1.5) * r, al + 0.09 + sin(g + 1.5) * r * 0.4), -0.03 if frente else 0.03, 0.030, 0.0, j * 2.1, 1.02, a, frente)
			brasas(0, 0.05, 16, 0.18, 4.0, a, 0.55)
			luz(0, 0, 0.9, a)
			if w < 0.3:
				clarao(0, 0.30, 0.30, 1.0 - w / 0.3, TOPO)
			onda(0, 0, w, 0.6, 1.0, 0.7)
		uma_vez("seca", FECHA - 0.45)
		uma_vez("fecha", FECHA)


## Posse: fios de sangue e sombra tomam o corpo do chefe caído e ele se levanta (marco "nasceu").
class Posse:
	extends Cena
	const PRONTO := 3.52
	var item: EquipmentItem
	var dir := "S"
	var esc := 1.0
	var mao_dele := Callable()
	var _corpo: AnimatedSprite2D
	var _chao: Cova.Chao
	var _k := 1.0                  # tamanho do corpo em relação ao da prévia
	var _solto := false

	func montar() -> void:
		dur = 4.6
		_k = clampf(float(item.get_meta("topo", 90.0)) * esc / 112.0, 0.7, 2.2)
		_chao = Aju.placa(self, 1.0, 0.75 * _k)
		_corpo = AnimatedSprite2D.new()
		_corpo.sprite_frames = item.sprite_frames
		_corpo.offset = item.anchor
		_corpo.scale = Vector2.ONE * item.sprite_scale * esc
		var m := ShaderMaterial.new()
		m.shader = POSSUIDO
		_corpo.material = m
		_corpo.animation = "death_" + dir
		add_child(_corpo)

	func quadro() -> void:
		var le := Aju.sv(Aju.lim(t, 2.2, 3.5))
		var fim := t >= PRONTO
		_corpo.visible = not _solto
		if not _solto:
			var n := _corpo.sprite_frames.get_frame_count("death_" + dir)
			if le >= 1.0:
				_corpo.animation = "idle_" + dir
				_corpo.frame = int(t * 6.0) % _corpo.sprite_frames.get_frame_count(_corpo.animation)
			else:
				_corpo.frame = roundi((n - 1) * (1.0 - le))
			_corpo.position.x = sin(t * 67.0) * 1.2 * (1.0 - Aju.lim(t, 3.4, 3.5)) * Aju.lim(t, 0.9, 1.1)
			_corpo.offset = item.anchor - Vector2(0, 0.05 * sin(le * PI) * U) / _corpo.scale.y
			Cova.Aj.recorte(_corpo)
			(_corpo.material as ShaderMaterial).set_shader_parameter("tomado", Aju.lim(t, 1.1, 3.2))
			_corpo.modulate.a = forca
		if t > 0.7 and t < 4.2:
			var mp: Vector2 = (mao_dele.call() - global_position) / U
			mp.y = -mp.y
			var q := Aju.lim(t, 0.75, 1.35) + Aju.lim(t, 3.15, 4.05)
			for i in 7:
				fio(mp, Vector2((Aju.h(i, 3.0) - 0.5) * lerpf(0.34, 0.20, le), lerpf(0.07, 0.34, le) + (Aju.h(i, 5.0) - 0.5) * lerpf(0.08, 0.34, le)) * _k, (0.05 + 0.13 * Aju.h(i, 8.0)) * (1.0 if i % 2 == 1 else -1.0), 0.040 + 0.022 * Aju.h(i, 2.0), 1.0 if i % 3 == 1 else 0.0, i * 2.3 + 1.0, q - 0.12 * Aju.h(i, 6.0), 1.0)
			var o := Aju.lim(t, 0.6, 1.1) * (1.0 - Aju.lim(t, 3.5, 3.9))
			clarao(mp.x, mp.y, 0.15, 0.8 * o, TOPO)
			poe(18, TOPO, mp.x, mp.y, 0.060 * o, 0.060 * o, o, 3.0)
			var e := Aju.lim(t, 1.2, 1.7) * (1.0 - Aju.lim(t, 3.5, 4.1))
			negras(0, 0.02, 1.7 * _k, e * 0.9, 4.0, 9)
			luz(0, 0, 0.8, 0.8 * e)
			gotas(0, 0.16 * _k, 8, 0.16 * _k, 6.0, e, 0.15)
			for i in 5:
				mao(cos(i * 1.26 + 0.4) * 0.21 * _k, sin(i * 1.26 + 0.4) * 0.10 * _k, t - 1.1 - 0.12 * i, 1.5, i + 3.0, 0.00105)
			var m := _chao.material as ShaderMaterial
			m.set_shader_parameter("raio", 0.36 * e * _k)
			m.set_shader_parameter("forca", e * forca)
		else:
			(_chao.material as ShaderMaterial).set_shader_parameter("raio", 0.0)
		var pu := t - PRONTO
		onda(0, 0, pu, 0.75, 1.0, 0.8)
		if pu > 0.0 and pu < 0.4:
			clarao(0, 0.28 * _k, 0.34, 1.0 - pu / 0.4, -0.06)
			luz(0, 0, 1.3, 1.1 * (1.0 - pu / 0.4))
		if fim:
			uma_vez("nasceu", PRONTO)
			_solto = true
