class_name AnimeArt
extends RefCounted
## Desenho anime das magias de elemento, portado da referência aprovada (prompts/arson-magias-previa.html,
## objeto V): projétil (magia 1) e área (magia 6) dos 8 elementos. Duas camadas: sólida (pedra, gelo,
## folhas) e brilho aditivo. Aparece já no estágio 1; o estágio (nível do elemento) aumenta tamanho e quantidade.
## Só desenha: dano e tempos continuam em spell_art_p3/p4.

const PAL := {
	"fogo": [Color8(255, 112, 28), Color8(255, 226, 130), Color8(120, 20, 6)],
	"lava": [Color8(240, 70, 16), Color8(255, 190, 80), Color8(50, 14, 8)],
	"agua": [Color8(60, 140, 255), Color8(200, 240, 255), Color8(10, 40, 120)],
	"gelo": [Color8(170, 232, 255), Color8(255, 255, 255), Color8(40, 110, 190)],
	"vento": [Color8(160, 245, 200), Color8(240, 255, 250), Color8(30, 130, 110)],
	"raio": [Color8(160, 150, 255), Color8(255, 250, 190), Color8(50, 30, 150)],
	"terra": [Color8(200, 150, 84), Color8(255, 225, 160), Color8(80, 50, 24)],
	"natureza": [Color8(100, 220, 80), Color8(230, 255, 150), Color8(20, 90, 30)],
}
## Tamanho/quantidade por estágio (1 Fraco ... 5 Lendário).
const ESCALA := [1.0, 1.0, 1.12, 1.24, 1.36, 1.5]
## Duração da área (s): o impacto de cada uma cai no tempo em que o dano é aplicado.
const DURACAO := {"fogo": 1.7, "lava": 1.45, "agua": 1.5, "gelo": 1.8, "vento": 1.9, "raio": 1.4, "terra": 1.8, "natureza": 1.7}


static func tem(el: String) -> bool:
	return PAL.has(el)


static func _rn(i: float) -> float:
	var x := sin(i * 127.1 + 311.7) * 43758.5453
	return x - floor(x)


static func _sg(ph: float, a: float, z: float) -> float:
	return clampf((ph - a) / (z - a), 0.0, 1.0)


static func _ez(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _a(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0))


# ------------------------------------------------------------ primitivas
static func _soft(n: CanvasItem, p: Vector2, r: float, c: Color, a: float) -> void:
	if r > 0.5 and a > 0.01:
		n.draw_texture_rect(LightKit.radial(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, _a(c, a))


static func _pool(n: CanvasItem, p: Vector2, r: float, c: Color, a: float) -> void:
	if r > 0.5 and a > 0.01:
		n.draw_texture_rect(LightKit.radial(), Rect2(p - Vector2(r, r * 0.5), Vector2(r * 2.0, r)), false, _a(c, a))


static func _dot(n: CanvasItem, p: Vector2, r: float, c: Color, a := 1.0) -> void:
	if a > 0.01 and r > 0.2:
		n.draw_circle(p, r, _a(c, a))


static func _ln(n: CanvasItem, p: Vector2, q: Vector2, c: Color, w: float, a: float) -> void:
	if a > 0.01:
		n.draw_line(p, q, _a(c, a), maxf(0.8, w))


static func _path(n: CanvasItem, pts: PackedVector2Array, c: Color, w: float, a: float) -> void:
	if a > 0.01 and pts.size() > 1:
		n.draw_polyline(pts, _a(c, a), maxf(0.8, w))


static func _pol(n: CanvasItem, pts: Array, c: Color, a := 1.0) -> void:
	if a > 0.01:
		SpellArt.poly(n, PackedVector2Array(pts), _a(c, a))


## Círculo de raio 1 pronto: o círculo inteiro (o caso comum) só é esticado e movido, sem 37 senos e
## cossenos por vez.
static var _volta := PackedVector2Array()
## Triângulos de uma faixa (pares esquerda/direita), prontos por tamanho.
static var _faixas := {}


static func _faixa_idx(pares: int) -> PackedInt32Array:
	var idx = _faixas.get(pares)
	if idx == null:
		var novo := PackedInt32Array()
		for i in pares - 1:
			var o := i * 2
			novo.append_array(PackedInt32Array([o, o + 2, o + 3, o, o + 3, o + 1]))
		_faixas[pares] = novo
		return novo
	return idx


static func _ell(n: CanvasItem, p: Vector2, rx: float, c: Color, w: float, a: float, a0 := 0.0, a1 := TAU) -> void:
	if a <= 0.01 or rx <= 1.0:
		return
	if a0 == 0.0 and a1 == TAU:
		if _volta.is_empty():
			for i in 37:
				_volta.append(Vector2(cos(TAU * i / 36), sin(TAU * i / 36)))
		n.draw_polyline(Transform2D(Vector2(rx, 0), Vector2(0, rx * 0.5), p) * _volta, _a(c, a), maxf(0.8, w))
		return
	var pts := PackedVector2Array()
	var passos := 36
	for i in passos + 1:
		var t := a0 + (a1 - a0) * i / passos
		pts.append(p + Vector2(cos(t) * rx, sin(t) * rx * 0.5))
	n.draw_polyline(pts, _a(c, a), maxf(0.8, w))


static func _anel(n: CanvasItem, p: Vector2, r: float, c: Color, w: float, a: float) -> void:
	_ell(n, p, r, c, w * 3.0, a * 0.25)
	_ell(n, p, r, c, w, a)
	_ell(n, p, r, Color.WHITE, w * 0.4, a * 0.8)


## Onda de choque (camada de brilho): anel que abre e some.
static func _choque(n: CanvasItem, p: Vector2, e: float, r: float, c: Color) -> void:
	if e <= 0.0 or e >= 1.0:
		return
	var q := _ez(e)
	_anel(n, p, r * q, c, 7.0 * (1.0 - e) + 1.5, 1.0 - e)
	_pool(n, p, r * q * 0.9, c, 0.25 * (1.0 - e))


static func _fita(n: CanvasItem, pts: PackedVector2Array, w0: float, w1: float, c: Color, a: float) -> void:
	if pts.size() < 2 or a <= 0.01:
		return
	# um quadrilátero por trecho (uma fita que se cruza não vira um borrão), entregue já em triângulos:
	# sem o motor recortar polígono nenhum
	var m := pts.size()
	var v := PackedVector2Array()
	v.resize(m * 2)
	for i in m:
		var d := (pts[mini(m - 1, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var nrm := Vector2(-d.y, d.x) * lerpf(w0, w1, float(i) / (m - 1))
		v[i * 2] = pts[i] + nrm
		v[i * 2 + 1] = pts[i] - nrm
	ElemArt.tris(n, v, _faixa_idx(m), _a(c, a))


static func _chama(n: CanvasItem, base: Vector2, w: float, h: float, sem: float, t: float, pal: Array, a: float) -> void:
	if h < 2.0 or a <= 0.01:
		return
	var cores := [pal[2], pal[0], pal[1]]
	for j in 3:
		var sc := 1.0 - j * 0.27
		var v := PackedVector2Array()
		v.resize(18)
		for i in 9:
			var q := i / 8.0
			var sway := sin(t * 9.0 + sem * 3.0 + q * 5.0) * w * 0.5 * q + sin(t * 15.0 + sem + q * 9.0) * w * 0.2 * q
			var meia := w * sc * pow(1.0 - q, 0.7) * (1.0 + 0.3 * sin(q * 6.0 + sem))
			var p := base + Vector2(sway, -q * h * sc)
			v[i * 2] = p + Vector2(-meia, 0)
			v[i * 2 + 1] = p + Vector2(meia, 0)
		var al := a * (0.55 if j == 0 else 0.8)
		if al > 0.01:
			# uma chamada só, já em triângulos (mesmo custo de vídeo do polígono, sem recortar)
			RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), _faixa_idx(9), v, PackedColorArray([_a(cores[j], al)]))


static func _raio(n: CanvasItem, a_: Vector2, b: Vector2, sem: int, w: float, c: Color, a: float, t: float) -> void:
	var base_i := int(t * 16.0) + sem
	var pts := PackedVector2Array([a_])
	for i in range(1, 11):
		var q := i / 11.0
		pts.append(a_.lerp(b, q) + Vector2((_rn(base_i + i) - 0.5) * 40.0 * (1.0 - absf(q - 0.5) * 0.6), (_rn(base_i + i + 60) - 0.5) * 24.0))
	pts.append(b)
	_path(n, pts, c, w * 3.5, a * 0.28)
	_path(n, pts, c, w * 1.6, a * 0.8)
	_path(n, pts, Color.WHITE, w * 0.6, a)


static func _lasca(n: CanvasItem, base: Vector2, h: float, w: float, ang: float, c: Color, a: float) -> void:
	var s := sin(ang)
	var k := cos(ang)
	var ponta := base + Vector2(s * h, -k * h)
	var l := base + Vector2(-k * w, -s * w)
	var r := base + Vector2(k * w, s * w)
	_pol(n, [ponta, l, base + Vector2(0, 1)], c.lerp(Color.WHITE, 0.35), a)
	_pol(n, [ponta, r, base + Vector2(0, 1)], c.lerp(Color8(0, 20, 60), 0.35), a)
	_path(n, PackedVector2Array([l, ponta, r]), Color.WHITE, 1.2, a * 0.8)
	_ln(n, ponta, base, Color.WHITE, 1.0, a * 0.5)


static func _detritos(n: CanvasItem, p: Vector2, e: float, qtd: int, c: Color, sp: float, t: float) -> void:
	if e <= 0.0 or e >= 1.0:
		return
	for i in qtd:
		var an := 3.5 + _rn(i + 3) * 2.5
		var v := (60.0 + _rn(i) * 210.0) * sp
		var q := p + Vector2(cos(an) * v * e * 1.5, sin(an) * v * e - 40.0 + 280.0 * e * e - _rn(i + 9) * 14.0)
		var r := (3.0 + _rn(i + 7) * 8.0) * (1.0 - e * 0.5)
		var ang := t * 7.0 + i
		_pol(n, [q + Vector2.from_angle(ang) * r, q + Vector2.from_angle(ang + 2.2) * r, q + Vector2.from_angle(ang + 4.0) * r * 1.3], c, 1.0 - e * e)


# ------------------------------------------------------------ área (magia 6)
## Desenha a área do elemento centrada em `center` (raio `rx` na tela). `fase0` começa a animação já no
## meio (usado pela Erupção, sem o meteoro caindo).
static func area(parent: Node, center: Vector2, rx: float, el: String, estagio: int, fase0 := 0.0) -> void:
	if not tem(el):
		return
	var e := clampi(estagio, 1, 5)
	var esc: float = ESCALA[e]
	var vida: float = DURACAO[el] * (1.0 - fase0)
	SpellArt.fx(parent, center, vida, func(n, k: float):
		_area(n, fase0 + (1.0 - fase0) * k, rx, esc, el, n.t, false), false, 3)
	SpellArt.fx(parent, center, vida, func(n, k: float):
		_area(n, fase0 + (1.0 - fase0) * k, rx, esc, el, n.t, true), true, 4)


static func _area(n: CanvasItem, ph: float, rx: float, esc: float, el: String, t: float, luz: bool) -> void:
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var d: Color = PAL[el][2]
	var u := rx / 200.0  # as medidas do protótipo são para um raio de 200
	var k := esc
	var r := rx * (0.95 + 0.05 * esc)
	var f := 1.0 - _sg(ph, 0.85, 1.0)
	var o := Vector2.ZERO
	match el:
		"fogo":
			if luz:
				_pool(n, o, r * 1.3, c, 0.35 * minf(1.0, ph * 6.0) * f)
			for i in roundi(14 * k):
				var s := _rn(i) * 0.5
				var q := clampf((ph * 1.5 - s) / 0.4, 0.0, 1.0)
				var x := (_rn(i + 3) - 0.5) * r * 1.9
				var y := (_rn(i + 7) - 0.5) * r * 0.9
				var alvo := Vector2(x, y)
				if q > 0.0 and q < 1.0:
					var p := Vector2(x - 70 * u * (1 - q), lerpf(y - 420.0 * u, y, q * q))
					if luz:
						var rabo := p + Vector2(-70 * u * (1 - q), -120 * u * (1 - q) - 10)
						_ln(n, rabo, p, c, 10 * u, 0.4)
						_ln(n, rabo, p, h, 3 * u, 0.9)
						_soft(n, p, 46 * u * k, h, 0.9)
					else:
						_dot(n, p, 9 * u * k, Color(1, 1, 0.92))
				elif q >= 1.0:
					var e2 := clampf((ph * 1.5 - s - 0.4) * 3.0, 0.0, 1.0)
					if luz:
						_choque(n, alvo, e2, 100 * u * k, c)
						_chama(n, alvo, 18 * u * k, (80 + _rn(i) * 90) * u * k * (1.0 - _sg(ph, 0.8, 1.0)) * (1.0 if e2 > 0.1 else e2 * 10), i, t, PAL.fogo, 0.85)
						_soft(n, alvo + Vector2(0, -20 * u), 60 * u * k, c, 0.4 * (1 - e2 * 0.6))
					else:
						_detritos(n, alvo, e2, 5, Color8(90, 40, 20), 0.5 * u, t)
		"lava":
			var hit := 0.42
			if ph < hit:
				var q := ph / hit
				var p := Vector2(lerpf(-440 * u, 0.0, q * q), lerpf(-668 * u, -20 * u, q * q))
				if luz:
					for i in range(12, 0, -1):
						_soft(n, p - Vector2(26, 34) * i * u * (1 - q * 0.3), (58 - i * 3) * u * k, h.lerp(c, i / 12.0), 0.5 * (1 - i / 14.0))
					_soft(n, p, 110 * u * k, c, 0.6)
					for i in 7:
						_ln(n, p, p + Vector2.from_angle(i * 0.9 + t) * 46 * u * k, h, 3 * u, 0.9)
				else:
					var pts: Array = []
					for i in 10:
						pts.append(p + Vector2.from_angle(i * 0.63 + t * 3) * 46 * u * k * (0.85 + _rn(i) * 0.3))
					_pol(n, pts, d)
				return
			var e2 := (ph - hit) / (1.0 - hit)
			var pr := _ez(clampf(e2 * 2.2, 0.0, 1.0))
			if luz:
				_choque(n, o, e2 * 1.3, r * 1.8, c)
				_choque(n, o, e2 * 1.1 - 0.1, r * 1.3, h)
				_pool(n, o, r * pr * 1.15, c, 0.55 * (1 - e2 * 0.5))
				for i in 14:
					var a := i * 0.449 + _rn(i)
					_ln(n, Vector2(cos(a) * 30 * u, sin(a) * 15 * u), Vector2(cos(a) * r * pr * 1.1 + _rn(i + 4) * 20, sin(a) * r * pr * 0.55), h, 2.6 * u, 0.9 * (1 - e2 * 0.4))
				for i in 6:
					var a := i * 1.05
					var p := Vector2(cos(a) * r * 0.55, sin(a) * r * 0.28)
					var alt := (120 + _rn(i) * 160) * u * k * sin(minf(1.0, e2 * 1.4) * PI * 0.9)
					_chama(n, p, 26 * u * k, alt, i, t, PAL.lava, 0.9)
					for j in 6:
						var q := fmod(e2 * 1.6 + j * 0.13, 1.0)
						_dot(n, p + Vector2(sin(j * 2.0) * 40 * q * u, -alt * 0.5 - q * 140 * u + q * q * 190 * u), 4 * u * (1 - q), h, 1 - q)
			else:
				var pts: Array = []
				for i in 28:
					var a := i * 0.2244
					var rr := r * pr * (0.85 + _rn(i) * 0.25)
					pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.5))
				_pol(n, pts, d, 0.85 * (1 - e2 * 0.3) * f)
				_detritos(n, o, e2, roundi(20 * k), Color8(70, 30, 20), k * 1.2 * u, t)
		"agua":
			var vivo := minf(1.0, ph * 5.0) * f
			if luz:
				for i in roundi(70 * k):
					var sx := (_rn(i) - 0.5) * r * 3.0
					var q := fmod(t * 2.4 + _rn(i + 3), 1.0)
					var y := -480.0 * u + q * 510.0 * u + (_rn(i + 8) - 0.5) * r * 0.5
					_ln(n, Vector2(sx - 30 * u, y - 60 * u), Vector2(sx, y), h, 1.6, 0.55 * vivo)
				for w in 4:
					_choque(n, o, clampf(ph * 1.5 - w * 0.18, 0.0, 1.0), r * (1.5 + w * 0.35), h if w % 2 else c)
				_pool(n, o, r * 1.4 * _ez(clampf(ph * 2.0, 0.0, 1.0)), c, 0.3 * f)
				for i in roundi(30 * k):
					var q := fmod(ph * 1.3 + _rn(i), 1.0)
					var a := _rn(i + 4) * TAU
					var rr := _rn(i + 9) * r * 1.3
					_dot(n, Vector2(cos(a) * rr, sin(a) * rr * 0.5 - sin(q * PI) * 120 * u * k), 4 * u * (1 - q * 0.6), h, 0.9 * f)
				for i in 3:
					var e2 := clampf(ph * 1.2 - i * 0.1, 0.0, 1.0)
					_anel(n, o, r * (0.3 + e2 * 0.9), Color.WHITE, 2.0, 0.5 * (1 - e2))
			else:
				for i in roundi(20 * k):
					var a := i * 0.2856
					var fase := fmod(ph * 1.6 + i * 0.11, 1.0)
					var rr := r * (0.6 + 0.5 * fase)
					var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5)
					var alt := (30 + _rn(i) * 60) * u * k * sin(fase * PI) * f
					if alt > 2.0:
						_fita(n, PackedVector2Array([p, p + Vector2(0, -alt * 0.5), p + Vector2(cos(a) * 14 * u, -alt)]), 7 * u * k, 1.0, h, 0.65)
		"gelo":
			var vivo := minf(1.0, ph * 5.0) * f
			if luz:
				_pool(n, o, r * 1.4, c, 0.18 * minf(1.0, ph * 4.0) * f)
				_soft(n, Vector2(0, -100 * u), r * 1.2, d, 0.3 * f)
				for i in roundi(90 * k):
					var a := t * (1.6 + _rn(i)) + i
					var rr := _rn(i + 3) * r * 1.5 * (1 - 0.2 * sin(t + i))
					var p := Vector2(cos(a) * rr, -_rn(i + 6) * 220 * u + sin(a) * rr * 0.4)
					_ln(n, p, p + Vector2(-26, -8) * u, Color8(230, 248, 255), 1.4, 0.7 * vivo)
				for i in 26:
					var q := fmod(t * 0.6 + _rn(i), 1.0)
					var p := Vector2((_rn(i + 2) - 0.5) * r * 2.4, -q * 220 * u)
					var s := (3.0 * sin(q * PI) + 0.3) * u * 2.0
					_ln(n, p - Vector2(s, 0), p + Vector2(s, 0), Color.WHITE, 1.2, 0.9 * vivo)
					_ln(n, p - Vector2(0, s), p + Vector2(0, s), Color.WHITE, 1.2, 0.9 * vivo)
				_anel(n, o, r * _ez(clampf(ph * 2.0, 0.0, 1.0)), c, 5.0, (1 - ph * 0.6) * f)
			else:
				for i in roundi(24 * k):
					var s := _rn(i) * 0.4
					var q := _ez(clampf((ph * 1.5 - s) * 2.5, 0.0, 1.0))
					var a := _rn(i + 3) * TAU
					var rr := _rn(i + 8) * r * 1.2
					var alt := (50 + _rn(i + 1) * 150) * u * k * q * (1.0 - _sg(ph, 0.9, 1.0))
					if alt > 3.0:
						_lasca(n, Vector2(cos(a) * rr, sin(a) * rr * 0.5), alt, (8 * u + alt * 0.09), (_rn(i + 5) - 0.5) * 0.5, c.darkened(0.12), f * 0.85)
		"vento":
			var vivo := minf(1.0, ph * 3.0) * f
			if luz:
				_pool(n, o, r * 1.3, c, 0.2 * vivo)
				for i in 26:
					var q := i / 25.0
					var rr := (22 * u + q * r * 0.95) * vivo
					var a := fmod(t * (7.0 - q * 3.0) + i * 0.7, TAU)
					_ell(n, Vector2(sin(t * 2.0 + q * 5.0) * 20 * q * u, -q * 380 * u * k * vivo), rr, c if i % 3 else h, (3.5 - q * 1.8), 0.6 * vivo, a, a + 4.2)
				for i in roundi(50 * k):
					var q := fmod(t * 0.55 + _rn(i), 1.0)
					var a := t * (5.0 - q * 2.0) + i
					var rr := (30 * u + q * r * 0.95) * vivo
					var p := Vector2(cos(a) * rr, -q * 360 * u * k * vivo + sin(a) * rr * 0.5)
					_ln(n, p, p + Vector2(-sin(a) * 34, cos(a) * 14) * u, Color.WHITE, 1.6, 0.7 * vivo)
				_choque(n, o, clampf(ph * 1.6, 0.0, 1.0), r * 1.5, h)
			else:
				for i in roundi(18 * k):
					var q := fmod(t * 0.5 + _rn(i), 1.0)
					var a := t * (4.0 - q) + i * 0.9
					var rr := (40 * u + q * r) * vivo
					var p := Vector2(cos(a) * rr, -q * 300 * u * vivo + sin(a) * rr * 0.5)
					var pts: Array = []
					for j in 5:
						pts.append(p + Vector2.from_angle(j * 1.26 + t * 3.0) * (4 + _rn(i) * 7) * u * 1.4)
					_pol(n, pts, Color8(110, 100, 80), 0.9 * vivo)
		"raio":
			var vivo := minf(1.0, ph * 4.0) * (1.0 - _sg(ph, 0.88, 1.0))
			if not luz:
				_soft(n, Vector2(0, -150 * u), r * 2.0, Color8(8, 6, 28), 0.55 * vivo)
				for i in 8:
					_soft(n, Vector2((_rn(i) - 0.5) * r * 2.6, -480 * u + _rn(i + 4) * 60 * u), (150 + _rn(i + 6) * 90) * u, Color(0.16 + _rn(i) * 0.15, 0.12, 0.43), 0.65 * vivo)
				return
			for i in roundi(9 * k):
				if sin(t * 12.0 + i * 4.0) <= -0.35 or vivo <= 0.05:
					continue
				var p := Vector2((_rn(i + 11) - 0.5) * r * 2.1, (_rn(i + 12) - 0.5) * r * 0.9)
				_raio(n, Vector2(p.x + (_rn(i) - 0.5) * 60 * u, -470 * u), p, i * 17, 2.8 * k, c, vivo, t)
				_soft(n, p, 80 * u * k, h, 0.8 * vivo)
				var q := fmod(t * 3.0 + i, 1.0)
				_anel(n, p, (70 * k + q * 60) * u, c, 3.0 * u, 0.7 * (1 - q) * vivo)
			for i in 40:
				var q := fmod(t * 0.9 + _rn(i), 1.0)
				var a := _rn(i + 3) * TAU
				var rr := _rn(i + 8) * r * 1.4
				var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5)
				_ln(n, p, p + Vector2((_rn(i + 5) - 0.5) * 40, -q * 60) * u, h, 1.6, (1 - q) * vivo)
			_pool(n, o, r * 1.3, c, 0.25 * vivo)
		"terra":
			var fim := 1.0 - _sg(ph, 0.88, 1.0)
			var e2 := clampf(ph * 2.4, 0.0, 1.0)
			if luz:
				_pool(n, o, r * 1.3, Color8(200, 120, 50), 0.3 * fim)
				for i in 16:
					var a := i * 0.3927 + _rn(i) * 0.2
					var comp := r * 1.5 * _ez(e2)
					var pts := PackedVector2Array([o])
					for j in range(1, 8):
						pts.append(Vector2(cos(a) * comp * j / 7.0 + (_rn(i * 9 + j) - 0.5) * 18 * u, sin(a) * comp * j / 7.0 * 0.5 + (_rn(i * 9 + j + 3) - 0.5) * 8 * u))
					_path(n, pts, Color8(255, 150, 60), 7 * u, 0.35 * fim)
					_path(n, pts, Color8(255, 230, 160), 2 * u, 0.95 * fim)
				_choque(n, o, clampf(ph * 1.5, 0.0, 1.0), r * 1.7, Color8(210, 180, 130))
				_choque(n, o, clampf(ph * 1.5 - 0.15, 0.0, 1.0), r * 1.2, h)
			else:
				for i in roundi(13 * k):
					var s := _rn(i) * 0.4
					var q := _ez(clampf((ph * 1.6 - s) * 2.4, 0.0, 1.0))
					var a := _rn(i + 3) * TAU
					var rr := _rn(i + 8) * r * 1.1
					var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5)
					var alt := (70 + _rn(i + 1) * 150) * u * k * q * fim
					if alt > 3.0:
						var v := 26 * u * k
						_pol(n, [p + Vector2(-v, 0), p + Vector2(-v * 0.7, -alt * 0.85), p + Vector2(-v * 0.23, -alt), p + Vector2(v * 0.4, -alt * 0.9), p + Vector2(v * 1.08, 0)], c.lerp(d, 0.4))
						_pol(n, [p + Vector2(v * 0.4, -alt * 0.9), p + Vector2(v * 1.08, 0), p + Vector2(v * 0.23, 0)], d, 0.7)
						_path(n, PackedVector2Array([p + Vector2(-v, 0), p + Vector2(-v * 0.7, -alt * 0.85), p + Vector2(-v * 0.23, -alt), p + Vector2(v * 0.4, -alt * 0.9), p + Vector2(v * 1.08, 0)]), h, 1.3, 0.6)
				_detritos(n, o, clampf(ph * 1.4, 0.0, 1.0), roundi(22 * k), Color8(110, 80, 50), k * 1.3 * u, t)
		"natureza":
			var fim := 1.0 - _sg(ph, 0.88, 1.0)
			if luz:
				_pool(n, o, r * 1.3, c, 0.28 * minf(1.0, ph * 4.0) * fim)
				for i in roundi(32 * k):
					var q := fmod(ph * 1.4 + _rn(i), 1.0)
					var p := Vector2((_rn(i + 4) - 0.5) * r * 2.4, -590 * u + q * (590 + _rn(i + 9) * 60) * u)
					_ln(n, p + Vector2(-8, -30) * u, p, h, 2.4 * u, 0.9 * minf(1.0, ph * 5.0) * fim)
				_choque(n, o, clampf(ph * 1.6, 0.0, 1.0), r * 1.5, c)
			else:
				for i in roundi(14 * k):
					var s := _rn(i) * 0.35
					var q := _ez(clampf((ph * 1.6 - s) * 2.4, 0.0, 1.0))
					var a := _rn(i + 3) * TAU
					var rr := _rn(i + 8) * r * 1.1
					var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5)
					var alt := (80 + _rn(i + 1) * 140) * u * k * q * fim
					if alt < 3.0:
						continue
					var pts := PackedVector2Array()
					for j in 11:
						var w := j / 10.0
						pts.append(p + Vector2(sin(w * 5.0 + i) * 26 * u * w * (1 - w * 0.3) + sin(t * 3.0 + i) * 5 * u * w, -w * alt))
					_fita(n, pts, 9 * u * k, 1.2, Color8(40, 130, 40), 0.95)
					for j in range(2, 10, 2):
						var p0 := pts[j]
						var sd := 1.0 if j % 4 else -1.0
						_pol(n, [p0, p0 + Vector2(sd * 20, -6) * u, p0 + Vector2(0, -10) * u], h, 0.95)
				for i in 26:
					var q := fmod(t * 0.5 + _rn(i), 1.0)
					var a := t * 3.0 + i
					var p := Vector2(cos(a) * r * q * 1.2, -q * 200 * u + sin(a) * 40 * u)
					_pol(n, [p, p + Vector2(9, -4) * u, p + Vector2(3, 8) * u], c if i % 3 else Color8(255, 170, 220), 1 - q)


# ------------------------------------------------------------ projétil (magia 1)
## Desenha o projétil com a ponta em `p` (coordenadas do nó) indo na direção `dir`. `s` = tamanho.
static func projetil(n: CanvasItem, p: Vector2, dir: Vector2, s: float, t: float, el: String, luz: bool) -> void:
	if not tem(el):
		return
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var d: Color = PAL[el][2]
	var k := minf(s, 1.35) * 1.15  # a mistura (s grande) não vira um clarão branco
	var nr := Vector2(-dir.y, dir.x)
	var ang := dir.angle()
	match el:
		"fogo":
			if luz:
				for i in range(14, 0, -1):
					var q := i / 14.0
					_soft(n, p - dir * q * 85 * k + nr * sin(t * 9 + q * 7) * 6 * k, (36 - q * 30) * k, h.lerp(c, q), 0.6 * (1 - q))
				_soft(n, p, 60 * k, c, 0.55)
				_soft(n, p, 34 * k, h, 0.95)
				_dot(n, p, 11 * k, Color(1, 1, 0.94))
				for i in 14:
					var q := fmod(t * 1.7 + _rn(i), 1.0)
					_dot(n, p - dir * q * 95 * k + nr * ((_rn(i + 4) - 0.5) * 50 * k * q), 3 * k * (1 - q), h, 1 - q)
		"lava":
			if luz:
				for i in range(10, 0, -1):
					var q := i / 10.0
					_soft(n, p - dir * q * 60 * k + Vector2(0, q * q * 40 * k), (30 - q * 22) * k, h.lerp(c, q), 0.6 * (1 - q))
				_soft(n, p, 55 * k, c, 0.55)
				for i in 6:
					var a := i * 1.05 + t * 5.0
					_ln(n, p, p + Vector2.from_angle(a) * 18 * k, h, 2.4 * k, 0.9)
				for i in 10:
					var q := fmod(t * 1.3 + _rn(i), 1.0)
					_dot(n, p - dir * q * 45 * k + Vector2(0, q * q * 110 * k), 3.5 * k * (1 - q), h, 1 - q)
			else:
				var pts: Array = []
				for i in 9:
					pts.append(p + Vector2.from_angle(i * 0.7 + t * 5.0) * 18 * k * (0.8 + _rn(i) * 0.4))
				_pol(n, pts, d)
		"agua":
			for lado in [0, 1]:
				var pts := PackedVector2Array()
				for i in 18:
					var q := i / 17.0
					pts.append(p - dir * q * 120 * k + nr * sin(q * 9.0 - t * 14.0 + lado * PI) * 22 * k * (1 - q * 0.6))
				if not luz:
					_fita(n, pts, 11 * k, 1.0, c if lado else h, 0.75)
			if luz:
				_soft(n, p, 40 * k, c, 0.32)
				_dot(n, p, 9 * k, Color8(230, 250, 255))
				for i in 18:
					var q := fmod(t * 1.8 + _rn(i), 1.0)
					_dot(n, p - dir * q * 90 * k + nr * ((_rn(i + 3) - 0.5) * 60 * k * q), 3 * k * (1 - q), h, 1 - q)
		"gelo":
			if luz:
				for i in range(12, 0, -1):
					var q := i / 12.0
					_soft(n, p - dir * q * 90 * k, (40 - q * 34) * k, h.lerp(c, q), 0.35 * (1 - q))
				_soft(n, p, 55 * k, c, 0.5)
				for i in 12:
					var q := fmod(t * 1.4 + _rn(i), 1.0)
					var sp := p - dir * q * 110 * k + nr * ((_rn(i + 5) - 0.5) * 50 * q * k)
					_ln(n, sp - Vector2(4, 0), sp + Vector2(4, 0), Color.WHITE, 1.3, 1 - q)
					_ln(n, sp - Vector2(0, 4), sp + Vector2(0, 4), Color.WHITE, 1.3, 1 - q)
			else:
				var tip := p + dir * 48 * k
				var cauda := p - dir * 40 * k
				_pol(n, [tip, p + nr * 11 * k, cauda, p - nr * 11 * k], c.lerp(Color.WHITE, 0.3))
				_pol(n, [tip, p - nr * 11 * k, p - dir * 7 * k], Color.WHITE, 0.9)
				_pol(n, [p + nr * 11 * k, cauda, p - dir * 7 * k], d, 0.7)
		"vento":
			if luz:
				for b in 3:
					var centro := p - dir * b * 12 * k + nr * (b - 1) * 14 * k
					var pts := PackedVector2Array()
					for i in 13:
						var q := i / 12.0
						var a := q * 2.4 - 1.2 + ang + (b - 1) * 0.5
						pts.append(centro + Vector2.from_angle(a) * 32 * k)
					_fita(n, pts, 1.0, 7 * k, c, 0.8)
					_path(n, pts, Color.WHITE, 1.4, 0.8)
				for i in 8:
					var q := i / 8.0
					var base := p - dir * q * 70 * k + nr * sin(t * 12.0 + i) * 8 * k
					_ln(n, base, base - dir * 26 * k, h, 2.0, 0.55 * (1 - q))
				_soft(n, p, 48 * k, c, 0.4)
		"raio":
			if luz:
				var a0 := p - dir * 110 * k
				var meio := p - dir * 55 * k
				_raio(n, a0, meio, 3, 2.4 * k, c, 0.9, t)
				_raio(n, meio, p, 11, 2.8 * k, c, 1.0, t)
				for q in [a0, meio, p]:
					_soft(n, q, 34 * k, c, 0.7)
					_dot(n, q, 4 * k, Color.WHITE)
				_soft(n, p, 62 * k, h, 0.35)
		"terra":
			if luz:
				for i in range(8, 0, -1):
					var q := i / 8.0
					_soft(n, p - dir * q * 55 * k + Vector2(0, q * 12 * k), (30 - q * 20) * k, Color8(200, 170, 120), 0.4 * (1 - q))
				_soft(n, p, 44 * k, h, 0.3)
			else:
				for j in 3:
					var a := t * 6.0 + j * 2.1
					var s2 := (15.0 - j * 4.0) * k
					var o := Vector2(cos(a) * 16 * k, sin(a) * 12 * k) if j else Vector2.ZERO
					var pts: Array = []
					for i in 8:
						pts.append(p + o + Vector2.from_angle(i * 0.785 + a) * s2 * (0.8 + _rn(i + j) * 0.4))
					_pol(n, pts, c.lerp(d, j * 0.3))
		"natureza":
			if luz:
				for i in range(12, 0, -1):
					var q := i / 12.0
					_soft(n, p - dir * q * 90 * k + nr * sin(q * 9.0 + t * 4.0) * 9 * k, (20 - q * 16) * k, c, 0.4 * (1 - q))
				_soft(n, p, 40 * k, h, 0.4)
			else:
				var tip := p + dir * 54 * k
				var cauda := p - dir * 36 * k
				_pol(n, [tip, p - nr * 6 * k, cauda, p + nr * 6 * k], c)
				for i in 5:
					var base := p + dir * (i * 10.0 - 26.0) * k
					for lado in [-1.0, 1.0]:
						_pol(n, [base + nr * lado * 4 * k, base + dir * 5 * k + nr * lado * 13 * k, base + dir * 8 * k + nr * lado * 4 * k], h)
				for i in 8:
					var q := fmod(t * 1.2 + _rn(i), 1.0)
					var sp := p - dir * q * 80 * k + nr * sin(i + q * 5.0) * 14 * k
					_pol(n, [sp, sp + Vector2(7, -3) * k, sp + Vector2(3, 6) * k], h, 1 - q)


# ------------------------------------------------------------ escudo (magia 3): cúpula isométrica
## Cúpula em volta do mago, com hexágonos, meridianos, anel no chão e partículas do elemento.
## `n` é um nó aditivo centrado nos pés do personagem; chamado a cada quadro.
static func escudo(n: CanvasItem, el: String, t: float) -> void:
	if not tem(el):
		return
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var rx := 40.0
	var alt := 92.0
	var pulso := 1.0 + 0.025 * sin(t * 3.0)
	rx *= pulso
	alt *= pulso
	# casca: preenchimento fraco no meio e mais forte na borda
	var casca := PackedVector2Array()
	for i in 25:
		var a := PI + PI * i / 24.0
		casca.append(Vector2(cos(a) * rx, sin(a) * alt))
	for i in 13:
		var a := PI * i / 12.0
		casca.append(Vector2(cos(a) * rx, sin(a) * rx * 0.5))
	SpellArt.poly(n, casca, _a(c, 0.13))
	_path(n, casca, c, 2.0, 0.75)
	# paralelos e meridianos
	for i in range(1, 4):
		var q := i / 4.0
		_ell(n, Vector2(0, -q * alt * 0.92), rx * sqrt(1.0 - q * q), h, 1.0, 0.28)
	for i in 6:
		var th := i * PI / 3.0 + t * 0.6
		var pts := PackedVector2Array()
		for j in 10:
			var f := j / 9.0 * PI * 0.5
			pts.append(Vector2(cos(th) * cos(f) * rx, -sin(f) * alt + sin(th) * cos(f) * rx * 0.5))
		_path(n, pts, c, 1.0, 0.3)
	# hexágonos da casca, piscando em ondas
	for i in 14:
		var th := i * 2.399 + t * 0.35
		var f := 0.15 + _rn(i) * 0.95
		var p := Vector2(cos(th) * cos(f) * rx, -sin(f) * alt + sin(th) * cos(f) * rx * 0.3)
		var brilho := 0.15 + 0.55 * maxf(0.0, sin(t * 2.2 - f * 5.0 + i))
		var hx := PackedVector2Array()
		for k in 7:
			hx.append(p + Vector2.from_angle(k * PI / 3.0) * Vector2(6.0, 5.0))
		_path(n, hx, h, 1.0, brilho)
	_anel(n, Vector2.ZERO, rx * 1.12, c, 2.5, 0.8)
	_pool(n, Vector2.ZERO, rx * 1.5, c, 0.22)
	# partículas do elemento em órbita
	for i in 16:
		var th := t * (1.0 + _rn(i)) * (1.0 if i % 2 else -1.0) + i
		var rr := rx * (0.95 + 0.15 * _rn(i + 3))
		var p := Vector2(cos(th) * rr, -absf(sin(th * 1.3 + i)) * alt * 0.8 + sin(th) * rr * 0.3)
		match el:
			"fogo", "lava":
				_soft(n, p, 7.0, h if i % 3 == 0 else c, 0.85)
			"agua":
				_dot(n, p, 2.2, h, 0.85)
			"gelo":
				_lasca(n, p, 10.0, 3.0, sin(th), c, 0.85)
			"vento":
				_ln(n, p, p + Vector2(10.0 * cos(th + 1.6), 4.0), h, 1.4, 0.8)
			"raio":
				if i % 3 == 0:
					_raio(n, p, p + Vector2.from_angle(th) * 16.0, i, 1.0, c, 0.9, t)
			"terra":
				var pts: Array = []
				for k in 5:
					pts.append(p + Vector2.from_angle(k * 1.26 + th) * (2.5 + _rn(i) * 3.0))
				_pol(n, pts, c, 0.95)
			"natureza":
				_pol(n, [p, p + Vector2(7, -3), p + Vector2(2, 6)], c, 0.95)


# ------------------------------------------------------------ Luz
static func _estrela(n: CanvasItem, p: Vector2, r: float, c: Color, a: float) -> void:
	if a > 0.01 and r > 0.5:
		_ln(n, p - Vector2(r, 0), p + Vector2(r, 0), c, 1.4, a)
		_ln(n, p - Vector2(0, r), p + Vector2(0, r), c, 1.4, a)
		_dot(n, p, r * 0.3, Color.WHITE, a)


static func _runa(n: CanvasItem, r: float, c: Color, a: float, t: float) -> void:
	_pool(n, Vector2.ZERO, r * 1.25, c, a * 0.35)
	_ell(n, Vector2.ZERO, r, c, 2.0, a)
	_ell(n, Vector2.ZERO, r * 0.86, c, 1.0, a * 0.7)
	_ell(n, Vector2.ZERO, r * 0.5, c, 1.4, a)
	for i in 12:
		var an := i * TAU / 12.0 + t * 0.7
		var p := Vector2(cos(an) * r * 0.93, sin(an) * r * 0.465)
		_ln(n, p + Vector2(-3, -2), p + Vector2(3, 2), c, 1.4, a * 0.9)
	for k in 2:
		var pts := PackedVector2Array()
		for i in 4:
			var an := i * TAU / 3.0 + t * 0.5 * (1.0 if k == 0 else -1.0) + k * PI / 3.0
			pts.append(Vector2(cos(an) * r * 0.86, sin(an) * r * 0.43))
		_path(n, pts, c, 1.0, a * 0.6)


## Efeitos de Luz: "heal" (Cura Maior), "ring" (Círculo Sagrado), "bless" (Bênção) e "brave" (Aura de Bravura).
static func luz(parent: Node, pos: Vector2, tipo: String, raio_area: float) -> void:
	var vida := 1.6 if tipo == "ring" else 1.3
	SpellArt.fx(parent, pos, vida, func(n, k: float):
		_luz(n, k, n.t, tipo, raio_area), true, 4)


static func _luz(n: CanvasItem, ph: float, t: float, tipo: String, raio_area: float) -> void:
	var c := Color8(255, 236, 150)
	var f := _sg(ph, 0.0, 0.15) * (1.0 - _sg(ph, 0.75, 1.0))
	var abre := _ez(clampf(ph * 3.0, 0.0, 1.0))
	match tipo:
		"ring":
			var r := raio_area * abre
			_runa(n, r, c, f, t)
			_runa(n, r * 0.6, Color.WHITE, f * 0.5, -t)
			for i in 8:
				var an := i * TAU / 8.0 + t * 0.3
				var p := Vector2(cos(an) * r * 0.8, sin(an) * r * 0.4)
				var alt := (110.0 + sin(t * 3.0 + i) * 18.0) * abre
				_ln(n, p, p + Vector2(0, -alt), c, 18.0, 0.14 * f)
				_ln(n, p, p + Vector2(0, -alt), Color.WHITE, 3.0, 0.55 * f)
				_soft(n, p + Vector2(0, -alt), 22.0, c, 0.75 * f)
			for i in 40:
				var q := fmod(t * 0.5 + _rn(i), 1.0)
				var an := _rn(i + 3) * TAU
				var rr := _rn(i + 7) * r * 0.9
				_estrela(n, Vector2(cos(an) * rr, sin(an) * rr * 0.5 - q * 150.0), 5.0 * (1.0 - q), c, f * (1.0 - q))
		"heal":
			_runa(n, 46.0 * abre, c, f, t)
			_ln(n, Vector2(0, -260), Vector2.ZERO, c, 44.0, 0.10 * f)
			_ln(n, Vector2(0, -260), Vector2.ZERO, Color.WHITE, 12.0, 0.18 * f)
			_soft(n, Vector2(0, -36), 58.0, c, 0.45 * f)
			for i in 26:
				var q := fmod(t * 0.9 + _rn(i), 1.0)
				var p := Vector2((_rn(i + 4) - 0.5) * 66.0, -q * 120.0)
				_estrela(n, p, 6.0 * (1.0 - q), c, f * (1.0 - q))
				if i % 3 == 0:  # cruzes verdes de cura
					_ln(n, p + Vector2(-4, 9), p + Vector2(4, 9), Color8(160, 255, 170), 2.6, f * (1.0 - q))
					_ln(n, p + Vector2(0, 5), p + Vector2(0, 13), Color8(160, 255, 170), 2.6, f * (1.0 - q))
		"bless", "brave":
			var cor := c if tipo == "bless" else Color8(255, 170, 70)
			_runa(n, 52.0 * abre, cor, f, t)
			_ln(n, Vector2(0, -200), Vector2.ZERO, cor, 36.0, 0.12 * f)
			for i in 3:
				var q := fmod(ph * 1.6 + i / 3.0, 1.0)
				_anel(n, Vector2(0, -q * 90.0), 34.0 * (1.0 - q * 0.35), cor, 2.0, f * (1.0 - q))
			for i in 20:
				var q := fmod(t * 0.8 + _rn(i), 1.0)
				var an := t * 2.5 + i
				var p := Vector2(cos(an) * 30.0, -q * 100.0 + sin(an) * 8.0)
				if tipo == "bless":
					_pol(n, [p, p + Vector2(9, -4), p + Vector2(3, 8)], Color.WHITE, f * (1.0 - q))
				else:
					_chama(n, p, 5.0, 18.0 * (1.0 - q), i, t, PAL.fogo, f * 0.8)
				_estrela(n, p + Vector2(8, 4), 3.5, cor, f * (1.0 - q))


## Corrente de Luz: arco dourado que salta de aliado em aliado, em ordem (pontos na tela).
static func corrente(parent: Node, pontos: Array) -> void:
	if pontos.size() < 2:
		return
	var origem: Vector2 = pontos[0]
	var rel: Array = pontos.map(func(p): return (p as Vector2) - origem)
	SpellArt.fx(parent, origem, 1.1, func(n, k: float):
		var f := 1.0 - _sg(k, 0.75, 1.0)
		var passo := _sg(k, 0.0, 0.65) * (rel.size() - 1)
		for i in rel.size() - 1:
			var q := clampf(passo - i, 0.0, 1.0)
			if q <= 0.0:
				continue
			var a: Vector2 = rel[i] + Vector2(0, -44)
			var b: Vector2 = rel[i + 1] + Vector2(0, -44)
			var pts := PackedVector2Array()
			for j in 13:
				var w := q * j / 12.0
				pts.append(a.lerp(b, w) + Vector2(0, -sin(w * PI) * 46.0))
			_path(n, pts, Color8(255, 236, 150), 11.0, 0.3 * f)
			_path(n, pts, Color.WHITE, 2.6, f)
			_soft(n, pts[pts.size() - 1], 30.0, Color8(255, 236, 150), 0.8 * f)
			if passo > i + 1:
				var p: Vector2 = rel[i + 1]
				_anel(n, p, 26.0 + fmod(n.t * 2.0, 1.0) * 20.0, Color8(255, 236, 150), 2.0, 0.8 * f)
				for j in 8:
					var u: float = fmod(n.t * 0.8 + _rn(j + i), 1.0)
					var s := p + Vector2((_rn(j) - 0.5) * 36.0, -u * 90.0)
					_ln(n, s, s + Vector2(0, -10), Color8(200, 255, 200), 2.0, (1.0 - u) * f), true, 5)


# ------------------------------------------------------------ controle (magia 2): prisão do elemento
static func controle(parent: Node, center: Vector2, rx: float, el: String) -> void:
	SpellArt.fx(parent, center, 1.9, func(n, k: float):
		_controle(n, k, n.t, rx, el, false), false, 3)
	SpellArt.fx(parent, center, 1.9, func(n, k: float):
		_controle(n, k, n.t, rx, el, true), true, 4)


static func _controle(n: CanvasItem, ph: float, t: float, rx: float, el: String, luz: bool) -> void:
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var d: Color = PAL[el][2]
	var f := _sg(ph, 0.0, 0.12) * (1.0 - _sg(ph, 0.78, 1.0))
	var abre := _ez(clampf(ph * 3.0, 0.0, 1.0))
	var r := rx * (0.75 + 0.1 * sin(t * 4.0)) * abre
	if luz:
		_pool(n, Vector2.ZERO, rx * 1.2, c, 0.28 * f)
		_anel(n, Vector2.ZERO, r, c, 2.5, f)
		_ell(n, Vector2.ZERO, r * 0.62, h, 1.2, 0.7 * f)
		_choque(n, Vector2.ZERO, clampf(ph * 2.2, 0.0, 1.0), rx * 1.4, c)
	var total := 10
	for i in total:
		var a := i * TAU / total + t * (1.4 if el in ["vento", "agua", "raio"] else 0.0)
		var p := Vector2(cos(a) * r, sin(a) * r * 0.5)
		match el:
			"fogo", "lava":
				if luz:
					_chama(n, p, 9.0, 46.0 * f * (0.8 + 0.3 * sin(t * 7.0 + i)), i, t, PAL[el], 0.9 * f)
					_soft(n, p, 18.0, c, 0.45 * f)
				elif el == "lava":
					_pol(n, [p + Vector2(-9, 0), p + Vector2(0, -7), p + Vector2(10, 1), p + Vector2(0, 6)], d, f)
			"gelo":
				if not luz:
					_lasca(n, p, (38.0 + _rn(i) * 26.0) * _ez(clampf(ph * 4.0 - _rn(i), 0.0, 1.0)), 9.0, -cos(a) * 0.35, c.darkened(0.1), f)
				else:
					_soft(n, p, 14.0, c, 0.35 * f)
			"agua":
				if not luz:
					var pts := PackedVector2Array()
					for j in 9:
						var q := j / 8.0
						var aa := a + q * 1.8
						pts.append(Vector2(cos(aa) * r * (1.0 - q * 0.35), sin(aa) * r * 0.5 - q * 62.0 * f))
					_fita(n, pts, 6.0, 1.0, c if i % 2 else h, 0.7 * f)
				else:
					_dot(n, p + Vector2(0, -fmod(t * 60.0 + i * 13.0, 70.0)), 2.4, h, f)
			"vento":
				if luz:
					var alto := fmod(t * 0.7 + i * 0.1, 1.0)
					_ell(n, Vector2(0, -alto * 80.0), r * (0.35 + alto * 0.55), c if i % 2 else h, 2.0, (1.0 - alto) * f, a, a + 2.6)
			"raio":
				if luz:
					var b := Vector2(cos(a + TAU / total) * r, sin(a + TAU / total) * r * 0.5)
					_raio(n, p + Vector2(0, -40.0 * f), b + Vector2(0, -12), i * 7, 1.3, c, f, t)
					_raio(n, p, p + Vector2(0, -44.0 * f), i * 13, 1.0, c, f * 0.8, t)
					_soft(n, p, 12.0, h, 0.6 * f)
			"terra":
				if not luz:
					var alt := (30.0 + _rn(i + 1) * 30.0) * _ez(clampf(ph * 4.0 - _rn(i), 0.0, 1.0)) * f
					var v := 10.0
					_pol(n, [p + Vector2(-v, 0), p + Vector2(-v * 0.4, -alt), p + Vector2(v * 0.5, -alt * 0.85), p + Vector2(v, 0)], c.lerp(d, 0.45))
					_path(n, PackedVector2Array([p + Vector2(-v, 0), p + Vector2(-v * 0.4, -alt), p + Vector2(v * 0.5, -alt * 0.85), p + Vector2(v, 0)]), h, 1.2, 0.6 * f)
				else:
					_soft(n, p, 16.0, Color8(255, 140, 50), 0.35 * f)
			"natureza":
				if not luz:
					var pts := PackedVector2Array()
					for j in 10:
						var q := j / 9.0
						var aa := a + q * 2.2
						pts.append(Vector2(cos(aa) * r * (1.0 - q * 0.45), sin(aa) * r * 0.5 - q * 58.0 * abre * f + sin(q * 9.0 + t * 4.0) * 4.0))
					_fita(n, pts, 5.0, 1.2, Color8(40, 130, 40), 0.95 * f)
					_pol(n, [pts[6], pts[6] + Vector2(10, -3), pts[6] + Vector2(1, -8)], h, f)


# ------------------------------------------------------------ cone e linha (magia 4)
## Onda do elemento abrindo em cone a partir do mago (`dir` = direção na tela).
static func cone(parent: Node, pos: Vector2, dir: Vector2, comprimento: float, meio_ang: float, el: String) -> void:
	SpellArt.fx(parent, pos, 0.95, func(n, k: float):
		_cone(n, k, n.t, dir.angle(), comprimento, meio_ang, el, false), false, 4)
	SpellArt.fx(parent, pos, 0.95, func(n, k: float):
		_cone(n, k, n.t, dir.angle(), comprimento, meio_ang, el, true), true, 5)


static func _pt(ang: float, dist: float) -> Vector2:
	return Vector2(cos(ang) * dist, sin(ang) * dist * 0.55 - 26.0)


static func _cone(n: CanvasItem, ph: float, t: float, base: float, comp: float, meio: float, el: String, luz: bool) -> void:
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var d: Color = PAL[el][2]
	var f := 1.0 - _sg(ph, 0.72, 1.0)
	var frente := comp * _ez(clampf(ph * 1.5, 0.0, 1.0))
	if luz:
		for i in 3:
			var rr := frente * (1.0 - i * 0.2)
			var pts := PackedVector2Array()
			for j in 13:
				pts.append(_pt(base - meio + meio * 2.0 * j / 12.0, rr))
			_path(n, pts, c if i else h, 6.0 - i * 1.5, (0.9 - i * 0.25) * f)
		_soft(n, _pt(base, frente * 0.6), comp * 0.35, c, 0.3 * f)
	for i in 34:
		var q := fmod(_rn(i) + t * 1.3, 1.0)
		var dist := frente * q
		var a := base + (_rn(i + 3) - 0.5) * meio * 2.0
		var p := _pt(a, dist)
		var tam := (0.6 + _rn(i + 7)) * (0.5 + q)
		match el:
			"fogo", "lava":
				if luz:
					_soft(n, p, 17.0 * tam, h.lerp(c, q), 0.75 * f)
				elif i % 4 == 0:
					_chama(n, p + Vector2(0, 14), 8.0 * tam, 30.0 * tam, i, t, PAL[el], 0.9 * f)
				elif el == "lava" and i % 3 == 0:
					_dot(n, p, 4.0 * tam, d, f)
			"agua":
				if luz:
					_dot(n, p, 2.6 * tam, h, f)
				elif i % 2 == 0:
					_fita(n, PackedVector2Array([_pt(a, dist - 30), _pt(a, dist - 14) + Vector2(0, -8), p]), 1.0, 7.0 * tam, c, 0.7 * f)
			"gelo":
				if not luz and i % 2 == 0:
					_lasca(n, p + Vector2(0, 12), 22.0 * tam, 5.0 * tam, cos(a) * 0.9, c.darkened(0.08), f)
				elif luz:
					_estrela(n, p, 4.0 * tam, h, f * (1.0 - q))
			"vento":
				if luz:
					_ell(n, p, 12.0 * tam, c if i % 2 else h, 1.8, 0.7 * f, t * 8.0 + i, t * 8.0 + i + 3.6)
					_ln(n, _pt(a, dist - 30), p, Color.WHITE, 1.2, 0.5 * f)
			"raio":
				if luz and i % 3 == 0:
					_raio(n, _pt(a, dist * 0.45), p, i * 11, 1.6, c, f, t)
					_dot(n, p, 2.6, Color.WHITE, f)
			"terra":
				if not luz:
					var pts: Array = []
					for j in 6:
						pts.append(p + Vector2.from_angle(j * 1.05 + t * 6.0 + i) * 6.0 * tam)
					_pol(n, pts, c.lerp(d, _rn(i) * 0.6), f)
				elif i % 2 == 0:
					_soft(n, p, 12.0 * tam, Color8(200, 170, 120), 0.3 * f)
			"natureza":
				if not luz:
					var ax := Vector2.from_angle(a)
					_pol(n, [p + ax * 9.0 * tam, p + ax.orthogonal() * 3.5 * tam, p - ax * 7.0 * tam, p - ax.orthogonal() * 3.5 * tam], c if i % 3 else h, f)
				elif i % 3 == 0:
					_soft(n, p, 10.0 * tam, c, 0.35 * f)


## Feixe do elemento em linha, com explosões em sequência até o alvo.
static func linha(parent: Node, a: Vector2, b: Vector2, el: String) -> void:
	var rel := b - a
	SpellArt.fx(parent, a, 0.95, func(n, k: float):
		_linha(n, k, n.t, rel, el, false), false, 4)
	SpellArt.fx(parent, a, 0.95, func(n, k: float):
		_linha(n, k, n.t, rel, el, true), true, 5)


static func _linha(n: CanvasItem, ph: float, t: float, rel: Vector2, el: String, luz: bool) -> void:
	var c: Color = PAL[el][0]
	var h: Color = PAL[el][1]
	var d: Color = PAL[el][2]
	var f := 1.0 - _sg(ph, 0.7, 1.0)
	var ate := _ez(clampf(ph * 2.2, 0.0, 1.0))
	var alto := Vector2(0, -34)
	var fim := rel * ate
	var nr := Vector2(-rel.y, rel.x).normalized()
	if luz:
		if el == "raio":
			_raio(n, alto, alto + fim, 5, 3.4, c, f, t)
			_raio(n, alto, alto + fim, 41, 1.8, c, f * 0.8, t)
		else:
			_path(n, PackedVector2Array([alto, alto + fim]), c, 18.0, 0.28 * f)
			_path(n, PackedVector2Array([alto, alto + fim]), h, 4.0, 0.75 * f)
		_soft(n, alto + fim, 34.0, h, 0.7 * f)
	for i in 8:
		var q := (i + 1) / 8.0
		if q > ate:
			continue
		var p := rel * q
		var idade := clampf(ph * 2.2 - q, 0.0, 1.0)
		var sobe := sin(minf(1.0, idade * 1.3) * PI)
		if luz:
			_choque(n, p, idade, 40.0, c)
		match el:
			"fogo", "lava":
				if luz:
					_chama(n, p, 13.0, 66.0 * sobe, i, t, PAL[el], 0.95 * f)
				elif el == "lava":
					_pol(n, [p + Vector2(-16, 0), p + Vector2(0, -8), p + Vector2(17, 1), p + Vector2(0, 9)], d, 0.85 * f)
			"agua":
				if not luz:
					for lado in [-1.0, 1.0]:
						_fita(n, PackedVector2Array([p, p + nr * lado * 10.0 + Vector2(0, -34.0 * sobe), p + nr * lado * 26.0 + Vector2(0, -12.0 * sobe)]), 6.0, 1.0, c, 0.8 * f)
			"gelo":
				if not luz:
					_lasca(n, p, 52.0 * _ez(minf(1.0, idade * 3.0)), 10.0, (_rn(i) - 0.5) * 0.6, c.darkened(0.08), f)
			"vento":
				if luz:
					for j in 3:
						_ell(n, p + Vector2(0, -j * 16.0), 10.0 + j * 8.0, c if j % 2 else h, 2.0, sobe * f, t * 9.0 + j + i, t * 9.0 + j + i + 3.8)
			"raio":
				if luz:
					_raio(n, p + Vector2((_rn(i) - 0.5) * 40.0, -90.0), p, i * 9, 1.6, c, sobe * f, t)
			"terra":
				if not luz:
					var alt := (34.0 + _rn(i) * 22.0) * _ez(minf(1.0, idade * 3.0))
					_pol(n, [p + Vector2(-13, 0), p + Vector2(-5, -alt), p + Vector2(7, -alt * 0.8), p + Vector2(14, 0)], c.lerp(d, 0.4), f)
					_path(n, PackedVector2Array([p + Vector2(-13, 0), p + Vector2(-5, -alt), p + Vector2(7, -alt * 0.8), p + Vector2(14, 0)]), h, 1.2, 0.6 * f)
					_detritos(n, p, idade, 3, Color8(110, 80, 50), 0.35, t)
			"natureza":
				if not luz:
					var alt := (44.0 + _rn(i) * 26.0) * _ez(minf(1.0, idade * 3.0))
					var pts := PackedVector2Array()
					for j in 8:
						var w := j / 7.0
						pts.append(p + Vector2(sin(w * 6.0 + i) * 9.0 * w, -w * alt))
					_fita(n, pts, 6.0, 1.0, Color8(40, 130, 40), 0.95 * f)
					_pol(n, [pts[4], pts[4] + Vector2(12, -4), pts[4] + Vector2(1, -9)], h, f)


# ------------------------------------------------------------ mistura de alvo único (magia 7)
## Hélice das duas cores atrás do projétil (camada de brilho).
static func helice(n: CanvasItem, p: Vector2, dir: Vector2, s: float, t: float, el1: String, el2: String) -> void:
	if not tem(el1) or not tem(el2):
		return
	var nr := Vector2(-dir.y, dir.x)
	for i in range(20, -1, -1):
		var q := i / 20.0
		for lado in [0, 1]:
			var cor: Color = PAL[el1 if lado == 0 else el2][0]
			var pos := p - dir * q * 130.0 * s + nr * sin(q * 14.0 - t * 14.0 + lado * PI) * 26.0 * s * (1.0 - q * 0.4)
			_soft(n, pos, (11.0 - q * 8.0) * s, cor, 0.95 * (1.0 - q * 0.7))
			_dot(n, pos, 3.2 * s * (1.0 - q), Color.WHITE, 0.8 * (1.0 - q))
	_soft(n, p, 40.0 * s, (PAL[el1][0] as Color).lerp(PAL[el2][0], 0.5), 0.5)


# ------------------------------------------------------------ Véu, Espírito, Ascensão
## Véu de Luz: cortina cintilante subindo em volta do corpo.
static func veu(parent: Node, pos: Vector2) -> void:
	SpellArt.fx(parent, pos, 1.2, func(n, k: float):
		var f := _sg(k, 0.0, 0.2) * (1.0 - _sg(k, 0.6, 1.0))
		var c := Color8(200, 225, 255)
		for i in 9:
			var a: float = i * TAU / 9.0 + n.t * 1.6
			var base := Vector2(cos(a) * 30.0, sin(a) * 13.0)
			var alt := 96.0 * _ez(clampf(k * 2.5 - _rn(i) * 0.4, 0.0, 1.0))
			_ln(n, base, base + Vector2(0, -alt), c, 9.0, 0.16 * f)
			_ln(n, base, base + Vector2(0, -alt), Color.WHITE, 1.4, 0.55 * f)
			_estrela(n, base + Vector2(0, -alt * fmod(n.t + i * 0.2, 1.0)), 4.0, c, f)
		_anel(n, Vector2.ZERO, 34.0, c, 2.0, f), true, 5)


## Espírito de Luz no ombro: orbe com halo, asinhas e rastro. Desenhado a cada quadro no nó de aura.
static func espirito(n: CanvasItem, t: float) -> void:
	var c := Color8(255, 236, 150)
	var p := Vector2(20.0 + sin(t * 2.0) * 7.0, -82.0 + cos(t * 3.0) * 6.0)
	for i in range(8, 0, -1):
		var tt := t - i * 0.07
		var q := Vector2(20.0 + sin(tt * 2.0) * 7.0, -82.0 + cos(tt * 3.0) * 6.0)
		_soft(n, q, 7.0 - i * 0.6, c, 0.5 * (1.0 - i / 9.0))
	_soft(n, p, 17.0, c, 0.65)
	_dot(n, p, 4.0, Color.WHITE)
	var bate := sin(t * 14.0) * 4.0
	for lado in [-1.0, 1.0]:
		_pol(n, [p + Vector2(lado * 3.0, 0), p + Vector2(lado * 14.0, -7.0 - bate), p + Vector2(lado * 11.0, 2.0)], Color.WHITE, 0.75)
	_ell(n, p + Vector2(0, -9), 6.0, c, 1.2, 0.9)


## Ascensão: raios, coluna e estrelas quando as asas abrem.
static func ascensao(parent: Node, pos: Vector2) -> void:
	SpellArt.fx(parent, pos, 2.0, func(n, k: float):
		var c := Color8(255, 236, 150)
		var f := _sg(k, 0.0, 0.12) * (1.0 - _sg(k, 0.65, 1.0))
		var sobe := _ez(clampf(k * 2.2, 0.0, 1.0))
		_runa(n, 90.0 * sobe, c, f, n.t)
		_ln(n, Vector2(0, -420), Vector2.ZERO, c, 60.0, 0.12 * f)
		_ln(n, Vector2(0, -420), Vector2.ZERO, Color.WHITE, 16.0, 0.22 * f)
		for i in 14:
			var a: float = i * TAU / 14.0 + n.t * 0.3
			var de := Vector2(0, -70)
			_pol(n, [de, de + Vector2.from_angle(a - 0.05) * 190.0 * sobe, de + Vector2.from_angle(a + 0.05) * 190.0 * sobe], c, 0.14 * f)
		_soft(n, Vector2(0, -70), 120.0 * sobe, c, 0.4 * f)
		for i in 34:
			var q: float = fmod(n.t * 0.6 + _rn(i), 1.0)
			_estrela(n, Vector2((_rn(i + 4) - 0.5) * 190.0, -260.0 + q * 260.0), 5.0 * (1.0 - q * 0.5), c, f), true, 5)


# ------------------------------------------------------------ invocações
## Entrada da invocação: círculo mágico nas cores dela, pilar de luz e brasas do elemento.
static func invocacao(parent: Node, pos: Vector2, els: Array, fundida: bool) -> void:
	if els.is_empty() or not tem(str(els[0])):
		return
	var e1 := str(els[0])
	var e2 := str(els[els.size() - 1]) if tem(str(els[els.size() - 1])) else e1
	var esc := 1.35 if fundida else 1.0
	SpellArt.fx(parent, pos, 1.6, func(n, k: float):
		var c1: Color = PAL[e1][0]
		var c2: Color = PAL[e2][0]
		var f := _sg(k, 0.0, 0.12) * (1.0 - _sg(k, 0.7, 1.0))
		var abre := _ez(clampf(k * 3.0, 0.0, 1.0))
		_runa(n, 62.0 * esc * abre, c1, f, n.t)
		if fundida:
			_runa(n, 42.0 * esc * abre, c2, f, -n.t)
		_ln(n, Vector2(0, -230.0 * esc), Vector2.ZERO, c1, 40.0 * esc * (1.0 - k), 0.3 * f)
		_ln(n, Vector2(0, -230.0 * esc), Vector2.ZERO, Color.WHITE, 10.0 * esc * (1.0 - k), 0.55 * f)
		_choque(n, Vector2.ZERO, clampf(k * 1.8 - 0.2, 0.0, 1.0), 110.0 * esc, c2)
		for i in 30:
			var q: float = fmod(n.t * 0.9 + _rn(i), 1.0)
			var a := _rn(i + 3) * TAU
			var rr := _rn(i + 8) * 55.0 * esc
			var p := Vector2(cos(a) * rr, sin(a) * rr * 0.5 - q * 140.0 * esc)
			_soft(n, p, 9.0 * (1.0 - q), c1 if i % 2 else c2, f)
			_dot(n, p, 2.0 * (1.0 - q), PAL[e1][1], f), true, 4)


## Aura própria das invocações fundidas: dois anéis no chão e orbes das duas cores girando.
static func aura_fundida(n: CanvasItem, els: Array, t: float) -> void:
	if els.size() < 2 or not tem(str(els[0])) or not tem(str(els[1])):
		return
	var c1: Color = PAL[str(els[0])][0]
	var c2: Color = PAL[str(els[1])][0]
	_pool(n, Vector2.ZERO, 58.0, c1, 0.22)
	_anel(n, Vector2.ZERO, 34.0 + 2.0 * sin(t * 3.0), c1, 1.8, 0.8)
	_ell(n, Vector2.ZERO, 44.0, c2, 1.6, 0.75, t * 1.5, t * 1.5 + 4.4)
	for i in 6:
		var a := t * 2.0 + i * TAU / 6.0
		var p := Vector2(cos(a) * 40.0, sin(a) * 18.0 - 30.0 - 22.0 * sin(t * 1.7 + i))
		var c := c1 if i % 2 else c2
		_soft(n, p, 9.0, c, 0.9)
		_dot(n, p, 2.2, Color.WHITE, 0.9)


# ------------------------------------------------------------ cena de magia forte
static var _cena_ate := 0


## Tela escurecida, cartão com o nome e clarão curto (Fase 2: só magias de nível alto e golpes de chefe).
## Sem tremor. Desligável em Gráficos; no máximo uma a cada 6 s.
static func cena(tree: SceneTree, nome: String, cor: Color) -> void:
	if tree == null or not Settings.cinema() or Time.get_ticks_msec() < _cena_ate:
		return
	_cena_ate = Time.get_ticks_msec() + 6000
	var camada := CanvasLayer.new()
	camada.layer = 15
	var no := Control.new()
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(no)
	tree.root.add_child(camada)
	var inicio := Time.get_ticks_msec()
	no.draw.connect(func():
		var k := clampf((Time.get_ticks_msec() - inicio) / 1500.0, 0.0, 1.0)
		var f := _sg(k, 0.0, 0.15) * (1.0 - _sg(k, 0.72, 1.0))
		var s := no.size
		no.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.01, 0.07, 0.34 * f))
		if Settings.clarao_impacto():
			no.draw_rect(Rect2(Vector2.ZERO, s), Color(cor.r, cor.g, cor.b, 0.16 * (1.0 - _sg(k, 0.0, 0.14))))
		var fonte := ThemeDB.fallback_font
		var tam := 30
		var larg := maxf(360.0, fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 90.0)
		var x := s.x * 0.5 - larg * 0.5 - (1.0 - _ez(_sg(k, 0.0, 0.22))) * 60.0
		var y := s.y * 0.17
		var corte := 14.0
		var cartao := PackedVector2Array([Vector2(x + corte, y), Vector2(x + larg, y), Vector2(x + larg - corte, y + 56), Vector2(x, y + 56)])
		no.draw_colored_polygon(cartao, Color(0.03, 0.05, 0.14, 0.86 * f))
		no.draw_polyline(cartao + PackedVector2Array([cartao[0]]), Color(cor.r, cor.g, cor.b, f), 2.0)
		no.draw_line(Vector2(x + 30, y + 46), Vector2(x + larg - 30, y + 46), Color(1.0, 0.82, 0.38, 0.8 * f), 1.5)
		no.draw_string(fonte, Vector2(x, y + 37), nome, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, Color(1, 1, 1, f)))
	var cron := tree.create_tween()
	cron.tween_method(func(_v: float): no.queue_redraw(), 0.0, 1.0, 1.5)
	cron.tween_callback(camada.queue_free)
