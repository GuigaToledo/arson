extends RefCounted
## Magias do Necromancer dos níveis 40 a 68, no visual aprovado (prompts/previa-necro-magias2-isometrico.html): Revoada de Corvos,
## Casulo de Sangue, Praga, Correntes do Abismo, Crânios em Chamas, Pacto de Sangue, Cegueira e Prisão de Costelas.
## Só desenho, com as mesmas medidas e avisos de necro_magias_fx.gd; as regras ficam em game/necro_golpes2.gd.
## Corvos, insetos, cristal, corrente e costelas são 3D renderizado (ferramentas/sprites3d/necro_pecas.py). Sem class_name: use preload.

const Base := preload("res://scripts/world/necro_magias_fx.gd")
const Rei := Base.Rei
const Cova := Base.Cova
const Aju := Base.Aju
const Aux := Base.Aux
const U := Base.U
const TOPO := Base.TOPO
const PISO := Base.PISO
const CORRENTE := preload("res://shaders/necro_corrente.gdshader")
const PACTO := preload("res://shaders/necro_pacto.gdshader")
const ELO := preload("res://assets/vf/magia/necro_elo.webp")
const Q := 0.387                   # um quadrado do mapa, em unidades


class Cena:
	extends Base.Cena
	static var _mat_elo: ShaderMaterial
	var _fitas: Array = []
	var _fita_n := 0

	func _passo() -> void:
		_fita_n = 0
		super()
		for i in range(_fita_n, _fitas.size()):
			_fitas[i].visible = false

	func tem_dono() -> bool:
		return is_instance_valid(dono) and not dono.is_queued_for_deletion()

	## Direção (0 a 7, na ordem do jogo) de quem anda com esta velocidade em unidades.
	func dir_de(v: Vector2) -> int:
		return posmod(roundi(atan2(-v.y * 2.0, v.x) / (PI / 4.0)), 8)

	## p = (x, y, altura); y é o lugar no chão.
	func corvo(p: Vector3, v: Vector2, q: float, k: float, a: float) -> void:
		folha("corvo", posmod(int(q), 8), dir_de(v), p.y, p.x, p.y + p.z, k, a)

	func penas(x: float, y: float, alt: float, u: float, n: int, r: float, s: float) -> void:
		for i in n:
			var w := u - Aju.h(i, s) * 0.5
			if w < 0.0 or w > 2.1:
				continue
			var an := Aju.h(i, s + 1.0) * TAU
			var v := r * (0.4 + 0.8 * Aju.h(i, s + 2.0)) * (1.0 - exp(-w * 2.5))
			var al := maxf(0.0, alt * (0.4 + 1.1 * Aju.h(i, s + 3.0)) + 0.10 * sin(minf(w * 4.0, 1.57)) - 0.17 * w)
			var Y := y + sin(an) * v * 0.5
			var ar := al > 0.0
			poe(31, Y - 0.01, x + cos(an) * v + (0.025 * sin(w * 5.0 + i) if ar else 0.0), Y + al + 0.006, 0.050, 0.024, 1.0 - Aju.lim(w, 1.6, 2.1), i + s, 0.0, 0.0,
				(w * 2.2 * (Aju.h(i, s + 4.0) - 0.5) if ar else 0.0) + Aju.h(i, s + 5.0) * TAU)

	## Cacos de cristal arremessados, que quicam e param no chão.
	func cacos(x: float, y: float, alt: float, u: float, n: int, f: float, s: float, k := 0.0010, some := 1.7) -> void:
		if u < 0.0 or u > some:
			return
		const G := 2.6
		for i in n:
			var an := (i + Aju.h(i, s) * 0.8) / n * TAU
			var v := (0.35 + 0.55 * Aju.h(i, s + 1.0)) * f
			var al := (0.25 + 0.70 * Aju.h(i, s + 2.0)) * f
			var z0 := alt * (0.2 + 1.1 * Aju.h(i, s + 3.0))
			var t0 := (al + sqrt(al * al + 2.0 * G * z0)) / G
			var z := 0.0
			var d := 0.0
			var gi := t * 22.0 * (Aju.h(i, s + 5.0) - 0.5) + i * 3.0
			if u < t0:
				z = z0 + al * u - G / 2.0 * u * u
				d = v * u
			else:
				var w := u - t0
				var a2 := al * 0.35
				var t2 := 2.0 * a2 / G
				z = a2 * w - G / 2.0 * w * w if w < t2 else 0.0
				d = v * t0 + v * 0.35 * minf(w, t2)
				if w > t2:
					gi = i * 3.0
			var Y := y + sin(an) * d * 0.5
			folha("caco", posmod(roundi(gi), 16), i % 2, Y - 0.01, x + cos(an) * d, Y + z, k * (0.55 + 0.75 * Aju.h(i, s + 4.0)), 1.0 - Aju.lim(u, some - 0.35, some))

	func bola(x: float, y: float, u: float, r: float, d: float, s: float, z: float) -> void:
		if u >= 0.0 and u < d:
			poe(27, z, x, y, r, r, 1.0, s, u / d)

	## Corrente por uma lista de pontos. q = quanto já saiu; puls = onde está o clarão que corre por ela (0 a 1).
	func corrente(P: PackedVector2Array, larg: float, q: float, z: float, s: float, puls := -1.0) -> void:
		if q <= 0.0 or forca <= 0.0:
			return
		var n := P.size()
		var comp := 0.0
		for i in n - 1:
			comp += P[i].distance_to(P[i + 1])
		var elos := maxf(1.0, roundf(comp / (larg * 5.0)))
		var ate := minf(q, 1.0) * (n - 1)
		if _fita_n >= _fitas.size():
			var nova := Rei.FaixaCor.new()
			if _mat_elo == null:
				_mat_elo = ShaderMaterial.new()
				_mat_elo.shader = CORRENTE
			nova.material = _mat_elo
			nova.texture = ELO
			add_child(nova)
			_fitas.append(nova)
		var fx: Rei.FaixaCor = _fitas[_fita_n]
		_fita_n += 1
		fx.visible = true
		fx.position.y = -z * U
		var v := PackedVector2Array()
		var uv := PackedVector2Array()
		var cs := PackedColorArray()
		for i in ceili(ate) + 1:
			var e := minf(i, ate)
			var p := P[i] if e >= i else P[i - 1].lerp(P[i], e - (i - 1))
			var d := P[mini(n - 1, i + 1)] - P[maxi(0, i - 1)]
			var lado := Vector2(-d.y, d.x) / maxf(d.length(), 0.0001) * larg
			var x := e / (n - 1)
			var pu := exp(-pow((x - puls) * 7.0, 2.0)) if puls >= 0.0 else 0.0
			for k in 2:
				var pt := p + lado * (1.0 - 2.0 * k)
				v.append(Vector2(pt.x, z - pt.y) * U)
				uv.append(Vector2(x * elos, k))
				cs.append(Color(forca, pu, fposmod(s, 32.0) / 32.0))
		if v.size() >= 4:
			fx.refazer(v, uv, cs)
		else:
			fx.visible = false

	func curva(a: Vector2, b: Vector2, cai: float, tr := 0.0, n := 20) -> PackedVector2Array:
		var P := PackedVector2Array()
		for i in n + 1:
			var u := i / float(n)
			P.append(a.lerp(b, u) + Vector2(sin(t * 50.0 + i) * tr, cos(t * 43.0 + i * 2.0) * tr - cai * 4.0 * u * (1.0 - u)))
		return P

	func volta(x: float, y: float, rx: float, ry: float, g0: float, g1: float) -> PackedVector2Array:
		var P := PackedVector2Array()
		for i in 9:
			var g := lerpf(g0, g1, i / 8.0)
			P.append(Vector2(x + cos(g) * rx, y + sin(g) * ry))
		return P


# ------------------------------------------------------------ 40 · Revoada de Corvos
## O corpo se desfaz em corvos, que cortam quem está no caminho e se juntam do outro lado. Quem lança anda junto (as regras o movem);
## aqui ele só fica escondido. acertou(m, 0) quando a revoada passa por cada um.
class Corvos:
	extends Cena
	const SOME := 0.28
	const VOO := 1.0
	const CHEGA := SOME + VOO + 0.28
	const N := 34
	const LARGURA := 1.1           # quadrados para cada lado
	var ate := Vector2.ZERO        # no mundo
	var _b := Vector2.RIGHT
	var _d := Vector2.RIGHT
	var _lado := Vector2(0, 0.5)
	var _dir := "E"
	var _v0: AnimatedSprite2D
	var _v1: AnimatedSprite2D
	var _pegos := {}               # monstro -> [instante, lugar, tamanho]
	var _sumido := false

	func montar() -> void:
		_b = rel(ate)
		_d = _b.normalized() if _b.length() > 0.01 else Vector2.RIGHT
		_lado = Vector2(-2.0 * _d.y, 0.5 * _d.x) / Vector2(_d.x, _d.y * 2.0).length()
		_dir = Iso.dir_from_vector(Vector2(_d.x, -_d.y))
		_v0 = vulto(dono, 2.0)
		_v1 = vulto(dono, 5.0)
		dur = CHEGA + 2.7

	func _exit_tree() -> void:
		_esconde(false)

	func _esconde(sim: bool) -> void:
		if (sim or _sumido) and tem_dono() and dono.get("visual") != null:
			dono.visual.visible = not sim
			_sumido = sim

	func pos(i: int, tt: float) -> Vector3:
		var e := clampf((tt - SOME - 0.26 * Aju.h(i, 1.0)) / VOO, 0.0, 1.0)
		var q := Aju.sv(e)
		var ab := sin(e * PI)
		var la := (Aju.h(i, 2.0) - 0.5) * 0.62 * ab + 0.07 * sin(tt * 5.0 + i * 2.0) * ab
		var al := 0.05 + 0.34 * Aju.h(i, 3.0) + 0.16 * ab * (Aju.h(i, 4.0) - 0.15) + 0.03 * sin(tt * 7.0 + i)
		var p := _b * q + _lado * la * 1.24 + _d * (la * 0.10) + Vector2((Aju.h(i, 5.0) - 0.5) * 0.09 * (1.0 - ab), 0)
		return Vector3(p.x, p.y, maxf(0.02, al))

	func quadro() -> void:
		var fora: bool = not tem_dono() or dono.get("dead") == true
		_esconde(not fora and t > SOME and t < CHEGA and not (dono.get("corvos") is Dictionary and dono.corvos.is_empty()))
		for v in [_v0, _v1]:
			if v != null:
				v.visible = false
		orbe(Aju.lim(t, 0.0, 0.12) * (1.0 - Aju.lim(t, SOME - 0.05, SOME)))
		if t > SOME - 0.10 and t < SOME + 0.55:
			var q := Aju.lim(t, SOME - 0.10, SOME + 0.50)
			mostra(_v0, Vector2.ZERO, "cast", 4, _dir, 1.0, q * 1.05, 0.0, 1.0 - Aju.lim(t, SOME + 0.25, SOME + 0.55))
			negras(0, -0.02, 1.1, 0.8 * (1.0 - q), 2.0, 6)
		if t > CHEGA - 0.45 and t < CHEGA + 1.0 and not fora:
			var q := Aju.lim(t, CHEGA - 0.45, CHEGA + 0.25)
			var aqui := _b if t < CHEGA else rel(dono.global_position)
			if t < CHEGA:
				mostra(_v1, aqui, "idle", t * 5.0, _dir, 1.0, 1.0 - q, 0.0, Aju.lim(q, 0.0, 0.3))
			negras(aqui.x, aqui.y - 0.02, 1.2, 0.85 * sin(q * PI), 6.0, 7)
			onda(_b.x, _b.y, t - CHEGA, 0.62, -1.0, 0.7)
		luz(_b.x, _b.y, -0.7, 0.8 * sin(Aju.lim(t, CHEGA - 0.45, CHEGA + 0.9) * PI))
		luz(0, 0, -0.7, 0.8 * sin(Aju.lim(t, 0.0, SOME + 0.8) * PI))
		onda(0, 0, t - SOME, 0.55, -1.0, 0.6)
		for i in N:
			var ini := SOME + 0.26 * Aju.h(i, 1.0)
			var u := (t - ini) / VOO
			if u <= -0.02 or u >= 1.02:
				continue
			var p := pos(i, t)
			var p2 := pos(i, t + 0.03)
			corvo(p, Vector2(p2.x - p.x, p2.y - p.y), t * 17.0 + i * 3, 0.00245 * (0.72 + 0.55 * Aju.h(i, 7.0)) * minf(1.0, 0.35 + Aju.lim(u, 0.0, 0.10) * 0.65) * minf(1.0, 0.35 + 0.65 * (1.0 - Aju.lim(u, 0.92, 1.0))),
				minf(1.0, Aju.lim(u, 0.0, 0.05)) * (1.0 - Aju.lim(u, 0.97, 1.02)))
			if i % 3 == 0:
				poe(3, PISO, p.x, p.y, 0.055, 0.026, 0.40, i)
			if i % 2 == 0:
				for j in range(1, 4):
					if t - 0.045 * j < ini:
						break
					var w := pos(i, t - 0.045 * j)
					poe(16, w.y + 0.01, w.x, w.y + w.z, 0.030 * (1.0 - j * 0.2), 0.034 * (1.0 - j * 0.2), 0.26 * (1.0 - j * 0.25), i + j)
		penas(0, 0, 0.30, t - SOME, 10, 0.26, 3.0)
		penas(_b.x, _b.y, 0.30, t - CHEGA + 0.15, 9, 0.24, 9.0)
		if t < CHEGA:
			var og := Iso.to_grid(global_position)
			var gb := Iso.to_grid(ate) - og
			var alc := gb.length()
			var gd := gb / maxf(alc, 0.001)
			for m in vivos():
				if _pegos.has(m):
					continue
				var d := Iso.to_grid(m.global_position) - og
				var x := d.dot(gd)
				if x > -0.6 and x < alc + 0.6 and absf(d.cross(gd)) <= LARGURA and t >= SOME + 0.12 + VOO * (0.10 + 0.80 * clampf(x / maxf(alc, 0.1), 0.0, 1.0)):
					_pegos[m] = [t, rel(m.global_position), Aux.altura(m)]
					treme(1.2, 0.16)
					avisa(m)
		var i := 0
		for m in _pegos:
			var w: float = t - _pegos[m][0]
			var p: Vector2 = _pegos[m][1]
			var gr: float = _pegos[m][2]
			i += 1
			if i > 14:
				break
			for j in 5:
				var v := w - j * 0.085
				if v > 0.0 and v < 0.32:
					garra(p.x + (Aju.h(j, i) - 0.5) * 0.10, p.y + (0.10 + 0.24 * Aju.h(j, i + 3)) * gr, p.y - 0.05, 0.13, 0.08, (Aju.h(j, i + 5) - 0.5) * 2.6, Aju.lim(v, 0.0, 0.12) * 0.62 + Aju.lim(v, 0.12, 0.32) * 0.38, 1.0 - Aju.lim(v, 0.2, 0.32), j, true)
			respingo(p.x, p.y, 0.20 * gr, w, 11, 0.75, i * 9 + 1, _d * 0.3)
			estouro(p.x + 0.02, p.y + 0.20 * gr, w, 0.17, 0.5, i * 3 + 1, p.y - 0.05)
			penas(p.x, p.y, 0.30, w, 5, 0.16, i * 7 + 20)
			mancha(p.x + 0.03, p.y, 0.12 * Aju.lim(w, 0.3, 1.2), 1.0 - Aju.lim(t, dur - 0.8, dur), i * 1.9)


static func corvos(pai: Node, dono: Node2D, ate: Vector2, acertou := Callable()) -> void:
	var c := Corvos.new()
	c.ate = ate
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 44 · Casulo de Sangue
## O sangue do chão sobe em cristal em volta de quem lança; `golpe` tira lascas; no fim estilhaça: acertou(null, 0).
class Casulo:
	extends Cena
	const SOBE := 0.45
	const DURA := 3.0
	const QUEBRA := SOBE + DURA
	var raio := 2.6
	var _golpes: Array = []        # [instante, lado]
	var _pegos: Array = []         # lugares de quem estava em volta quando estilhaçou

	func montar() -> void:
		dur = QUEBRA + 2.6

	## Um golpe bateu no cristal: a lasca sai do lado de quem está mais perto.
	func golpe() -> void:
		if not _golpes.is_empty() and t - _golpes[-1][0] < 0.12:
			return
		var de := Vector2(randf_range(-1, 1), randf_range(-1, 1))
		var bd := 4.0
		for m in vivos():
			var d := Rules.gdist(m.global_position, global_position)
			if d < bd:
				bd = d
				de = rel(m.global_position)
		var g := Vector2(de.x, de.y * 2.0).normalized()
		_golpes.append([t, Vector2(g.x, g.y * 0.5) * 0.165])
		if _golpes.size() > 6:
			_golpes.pop_front()

	func quadro() -> void:
		if t < QUEBRA:
			if not tem_dono() or dono.get("dead") == true:
				queue_free()
				return
			global_position = dono.global_position
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 1.1, 1.4)), true)
		if t < 0.95:
			for i in 9:
				var an := i / 9.0 * TAU + 0.3
				var r := lerpf(0.52, 0.10, Aju.sv(Aju.lim(t, 0.02 * i, 0.40 + 0.02 * i)))
				mancha(cos(an) * r, sin(an) * r * 0.5, 0.075 * (1.0 - 0.4 * Aju.lim(t, 0.0, 0.5)) * Aju.lim(t, -0.1, 0.1), 1.0 - Aju.lim(t, 0.6, 0.95), i)
		mancha(0, 0, 0.36 * Aju.lim(t, 0.25, 0.70), 1.0 - Aju.lim(t, dur - 0.8, dur), 4.0)
		var u := t - SOBE
		var hit := 0.0
		for g in _golpes:
			hit = maxf(hit, exp(-(t - g[0]) * 9.0))
		var rac := Aju.lim(t, QUEBRA - 0.4, QUEBRA)
		if u > 0.0 and t < QUEBRA:
			if not _marcos.has("sobe"):
				_marcos.sobe = true
				treme(1.4, 0.4)
			var q := mini(7, int(Aju.lim(u, 0.0, 0.62) * 8.0))
			var tr := (hit * 0.004 + rac * 0.005) * sin(t * 90.0)
			folha("casulo", q, 0, 0.030, tr, 0, 0.00236)
			folha("casulo", q, 1, -0.030, tr, 0, 0.00236, 0.90)
			luz(0, 0, 0.85, 0.45 + 0.6 * hit + 1.2 * rac)
			clarao(0, 0.24, 0.36, 0.16 + 0.35 * hit + 0.75 * rac, -0.05, 3.0)
			for j in 7:
				var w := fposmod(t * 0.7 + j / 7.0, 1.0)
				clarao(cos(j * 2.4 + t) * 0.15, 0.06 + 0.42 * w, 0.026, 0.9 * sin(w * PI), -0.06, j)
			if u < 0.75:
				pedras(0, 0, u, 14, 0.75, 3.0)
				poeira(0, 0, u, 9, 0.26, 5.0, 0.6)
				respingo(0, 0, 0.04, u, 26, 0.8, 7.0)
			for k in _golpes.size():
				var z: float = t - _golpes[k][0]
				var p: Vector2 = _golpes[k][1]
				if z < 0.6:
					cacos(p.x, p.y - 0.01, 0.24, z, 5, 0.45, int(_golpes[k][0] * 10.0) % 29, 0.0006, 0.6)
					if z < 0.2:
						clarao(p.x, p.y + 0.22, 0.13, 1.1 * (1.0 - z / 0.2), minf(p.y, 0.0) - 0.05, k)
		var v := t - QUEBRA
		if v < 0.0:
			return
		if not _marcos.has("quebra"):
			_marcos.quebra = true
			treme(2.6, 0.45)
			for m in vivos():
				if Rules.gdist(m.global_position, global_position) <= raio + 0.3 and _pegos.size() < 10:
					_pegos.append(rel(m.global_position))
			if acertou.is_valid():
				acertou.call(null, 0)
		cacos(0, 0, 0.40, v, 40, 1.25, 5.0, 0.00125)
		cacos(0, 0, 0.30, v, 34, 0.80, 25.0, 0.00080)
		estouro(0, 0.22, v, 0.52, 0.60, 3.0, -0.05)
		onda(0, 0, v, raio * Q, 1.0, 0.75)
		respingo(0, 0, 0.22, v, 30, 1.4, 11.0)
		if v < 0.3:
			clarao(0, 0.22, 0.62 * (1.0 + v), 1.3 * (1.0 - v / 0.3), -0.06, 4.0)
		luz(0, 0, 1.3, 1.5 * (1.0 - Aju.lim(v, 0.0, 0.8)))
		for i in _pegos.size():
			var p: Vector2 = _pegos[i]
			respingo(p.x, p.y, 0.2, v - 0.05, 12, 0.9, i * 7 + 30, p.normalized() * 0.3)
			mancha(p.x * 1.1, p.y * 1.1, 0.11 * Aju.lim(v, 0.3, 1.0), 1.0 - Aju.lim(t, dur - 0.8, dur), i * 2.1)


static func casulo(pai: Node, dono: Node2D, raio: float, acertou := Callable()) -> Cena:
	var c := Casulo.new()
	c.raio = raio
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 48 · Praga
## O enxame sai do cajado, cobre o alvo e o devora; se ele morre, pula para os vizinhos. acertou(m, n) a cada mordida.
class Praga:
	extends Cena
	const SAI := 0.22
	const DURA := 6.0
	const MORDIDAS := 8
	const PULO := 4.5              # quadrados até o vizinho
	const MAX_FOCOS := 8
	var alvo: Node2D
	var n := 64
	var _focos: Array = []         # {m, chega, lugar, gr, dados, fim}
	var _ins: Array = []           # inseto -> {foco, t0, t1, de, ult}
	var _acaba := false

	func montar() -> void:
		dur = 60.0                 # o fim de verdade é marcado quando o enxame se desfaz
		_foco(alvo, 0.85)
		var o := ponta()
		var pe := rel(dono.global_position) if tem_dono() else Vector2.ZERO
		for i in n:
			var s0 := SAI + 0.45 * Aju.h(i, 1.0)
			var de := Vector3(o.x, pe.y, o.y - pe.y)
			_ins.append({"foco": 0, "t0": s0, "t1": 0.85 + 0.30 * Aju.h(i, 2.0), "de": de, "ult": de})

	func _foco(m: Node2D, chega: float) -> void:
		_focos.append({"m": m, "chega": chega, "lugar": rel(m.global_position), "gr": Aux.altura(m), "dados": 0, "fim": -1.0, "morreu": false})

	func _orb(i: int, f: Dictionary) -> Vector3:
		var R: float = (0.055 + 0.125 * Aju.h(i, 3.0)) * minf(f.gr, 1.6)
		var g := Aju.h(i, 5.0) * TAU + t * (3.0 + 4.5 * Aju.h(i, 4.0)) * (1.0 if i % 2 == 1 else -1.0)
		var al: float = 0.05 + 0.36 * f.gr * (0.5 + 0.5 * sin(t * (1.3 + Aju.h(i, 6.0) * 2.0) + i))
		return Vector3(f.lugar.x + cos(g) * R, f.lugar.y + sin(g) * R * 0.5, al + 0.012 * sin(t * 31.0 + i * 3))

	## O foco acabou: metade do enxame para cada um dos dois vizinhos mais perto; sem vizinho, se desfaz.
	func _espalha(k: int) -> void:
		var f: Dictionary = _focos[k]
		f.fim = t
		var novos := []
		if f.morreu:
			var ja := _focos.filter(func(x): return x.fim < 0.0).map(func(x): return x.m)
			var onde := global_position + Vector2(f.lugar.x, -f.lugar.y) * U
			var l := vivos().filter(func(m): return not ja.has(m) and Rules.gdist(m.global_position, onde) <= PULO)
			l.sort_custom(func(a, b): return onde.distance_squared_to(a.global_position) < onde.distance_squared_to(b.global_position))
			for m in l.slice(0, 2):
				if _focos.size() < MAX_FOCOS:
					novos.append(_focos.size())
					_foco(m, t + 0.50)
		var j := 0
		for i in n:
			if _ins[i].foco != k:
				continue
			var a := 0.30 * Aju.h(i, 2.0)
			_ins[i].foco = novos[j % novos.size()] if not novos.is_empty() else -1
			_ins[i].de = _ins[i].ult
			_ins[i].t0 = t + a * 0.7
			_ins[i].t1 = t + 0.50 + a
			j += 1

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.8, 1.2)))
		for k in _focos.size():
			var f: Dictionary = _focos[k]
			if f.fim >= 0.0:
				continue
			var vivo: bool = is_instance_valid(f.m) and not f.m.dead
			if vivo:
				f.lugar = rel(f.m.global_position)
				if f.dados < MORDIDAS and t >= f.chega + (f.dados + 0.6) * DURA / MORDIDAS:
					f.dados += 1
					avisa(f.m, f.dados)
					vivo = is_instance_valid(f.m) and not f.m.dead
			if not vivo or t > f.chega + DURA:
				f.morreu = not vivo
				_espalha(k)
		for i in n:
			var s: Dictionary = _ins[i]
			if t < s.t0 and s.foco == 0 and _focos[0].dados == 0 and s.de == s.ult and _focos[0].fim < 0.0:
				continue                         # ainda na ponta do cajado
			var p: Vector3 = s.ult
			var a := 1.0
			if s.foco < 0:
				var w: float = t - s.t0
				var e := Aju.lim(w, 0.0, 0.9)
				p = s.de + Vector3((Aju.h(i, 13.0) - 0.5) * 0.5, (Aju.h(i, 14.0) - 0.5) * 0.3, 0.35 * Aju.h(i, 12.0)) * e
				a = 1.0 - Aju.lim(e, 0.4, 1.0)
			else:
				var o := _orb(i, _focos[s.foco])
				var u := Aju.lim(t, s.t0, s.t1)
				if u < 1.0:
					var e := Aju.sv(u)
					var b := sin(e * PI)
					p = (s.de as Vector3).lerp(o, e) + Vector3((Aju.h(i, 9.0) - 0.5) * 0.10 * b, (Aju.h(i, 10.0) - 0.5) * 0.16 * b, 0.14 * b * Aju.h(i, 8.0)) \
						+ Vector3(sin(t * 23.0 + i * 5), sin(t * 27.0 + i * 5 + 1.0) * 0.5, sin(t * 31.0 + i * 5 + 2.0)) * 0.010
				else:
					p = o
			var v := Vector2(p.x - s.ult.x, p.y - s.ult.y)
			s.ult = p
			var mosca := i % 5 < 2
			folha("praga", int(t * 34.0 + i) % 4, dir_de(v) + (8 if mosca else 0), p.y, p.x, p.y + p.z, (0.00135 if mosca else 0.00175) * (0.75 + 0.5 * Aju.h(i, 11.0)), a, 0.0, 0.0, 0.40)
		var ativos := 0
		for k in _focos.size():
			var f: Dictionary = _focos[k]
			var X: float = f.lugar.x
			var Y: float = f.lugar.y
			var gr: float = f.gr
			var ch := Aju.lim(t, f.chega - 0.1, f.chega + 0.5) * (1.0 - (Aju.lim(t, f.fim, f.fim + 0.6) if f.fim >= 0.0 else 0.0))
			if f.fim < 0.0:
				ativos += 1
			if ch > 0.0:
				for j in 7:
					var v := fposmod(t * 0.5 + j / 7.0, 1.0)
					poe(3, Y - 0.02 + 0.05 * (j % 2), X + (Aju.h(j, k) - 0.5) * 0.20 * gr + 0.03 * sin(t * 2.0 + j), Y + (0.07 + 0.34 * Aju.h(j, k + 4)) * gr + 0.05 * v, 0.085 * gr, 0.070 * gr, 0.52 * ch * sin(v * PI), j * 2 + k, v * 0.5)
				luz(X, Y, -0.5, 0.35 * ch)
				if f.fim < 0.0:
					gotas(X, Y + 0.18 * gr, 4, 0.06, k * 3, 0.9 * Aju.lim(t, f.chega + 0.2, f.chega + 2.0), 0.18 * gr)
					for j in 4:
						var v := fposmod(t * 1.6 + j / 4.0, 1.0)
						poe(16, Y - 0.02, X + (Aju.h(j, k + floorf(t * 1.6 + j / 4.0)) - 0.5) * 0.10, Y + (0.10 + 0.26 * Aju.h(j, k + 9)) * gr, 0.022, 0.030, 0.6 * sin(v * PI), j + k)
			if f.fim >= 0.0 and f.morreu:
				var w: float = t - f.fim
				respingo(X, Y, 0.15, w, 10, 0.5, k * 5)
				mancha(X + 0.02, Y, 0.10 * Aju.lim(w, 0.3, 1.2), 1.0 - Aju.lim(w, 2.6, 3.4), k * 1.7)
		if ativos == 0 and not _acaba:
			_acaba = true
			dur = t + 3.4


static func praga(pai: Node, dono: Node2D, alvo: Node2D, acertou := Callable(), n := 64) -> void:
	var c := Praga.new()
	c.alvo = alvo
	c.n = n
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 52 · Correntes do Abismo
## Correntes saem do abismo e ligam os inimigos entre si. acertou(m, 0) quando prendem cada um; `pulsar(m)` faz o golpe correr pelos elos.
class Correntes:
	extends Cena
	const DURA := 8.0
	const INI := 0.30
	const FIM := INI + 0.7 + DURA
	var alvos: Array = []
	var _e: Array = []             # {m, lugar, alt, larg, i, bate}
	var _pl: Cova.Chao
	var _pulso := -9.0
	var _de := 0
	var _cai: Array = []           # [instante, a, b, chão]
	var _so := false               # só um: as correntes do abismo não se recolhem

	func montar() -> void:
		dur = FIM + 1.7
		_pl = Aju.placa(self, 1.0, 0.45)
		var l := alvos.filter(func(m): return is_instance_valid(m) and not m.dead)
		l.sort_custom(func(a, b): return rel(a.global_position).angle() < rel(b.global_position).angle())
		for m in l:
			var gr := Aux.altura(m)
			_e.append({"m": m, "lugar": rel(m.global_position), "alt": 0.20 * gr, "larg": 0.070 * gr, "i": _e.size(), "bate": -9.0, "presa": false})
		_so = _e.size() < 2

	func _exit_tree() -> void:
		for e in _e:
			_solta(e)

	func _solta(e: Dictionary) -> void:
		if is_instance_valid(e.m) and e.m.has_meta("elo") and is_same(e.m.get_meta("elo"), self):
			e.m.remove_meta("elo")

	func presos() -> Array:
		return _e.filter(func(e): return e.presa and is_instance_valid(e.m) and not e.m.dead).map(func(e): return e.m) if t < FIM else []

	func pulsar(m: Node2D) -> void:
		if t - _pulso < 0.45:
			return
		for k in _e.size():
			if is_same(_e[k].m, m):
				_pulso = t
				_de = k

	func _peito(e: Dictionary) -> Vector2:
		return e.lugar + Vector2(0, e.alt)

	func quadro() -> void:
		var viva := t < FIM
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 1.1, 1.5)))
		if viva:
			for k in range(_e.size() - 1, -1, -1):
				var e: Dictionary = _e[k]
				if is_instance_valid(e.m) and not e.m.dead and rel(e.m.global_position).length() < 3.2:
					e.lugar = rel(e.m.global_position)
				else:
					_parte(k)
					_solta(e)
					_e.remove_at(k)
					if _e.is_empty() or (_e.size() == 1 and not _so and t > INI + 1.6):
						viva = false
						dur = minf(dur, t + 1.7)
			if not viva or t >= FIM - 0.03:
				viva = false
				for k in _e.size():
					_parte(k)
				for e in _e:
					_solta(e)
				_e.clear()
		var n := _e.size()
		var ab := Aju.lim(t, 0.05, 0.40) * (1.0 - (Aju.lim(t, 5.0, 5.7) if not _so else Aju.lim(t, FIM - 0.4, FIM)))
		poca(_pl, 0, 0, 0.27 * ab, ab)
		pedras(0, 0, t - 0.15, 14, 0.7, 4.0)
		poeira(0, 0, t - 0.15, 7, 0.2, 6.0, 0.5)
		luz(0, 0, -0.9, 0.9 * ab)
		fumo(0, 0, 6, 0.16, 3.0, 0.6 * ab * (1.0 - Aju.lim(t, 1.0, 1.6)))
		var u := (t - _pulso) / 0.42
		for k in n:
			var e: Dictionary = _e[k]
			var pe := _peito(e)
			var s: float = INI + 0.05 * e.i
			var q := Aju.lim(t, s, s + 0.35)
			var rec := 0.0 if _so else Aju.lim(t, 1.45, 1.75)
			if rec < 1.0:
				corrente(curva(Vector2(0, -0.01), pe, -0.10 * (1.0 - q) - 0.03, 0.0015), 0.021, q * 1.02 * (1.0 - rec), minf(e.lugar.y, 0.0) - 0.02, k)
			if q >= 1.0 and not e.presa:
				e.presa = true
				treme(1.0, 0.15)
				avisa(e.m)
			var en := Aju.lim(t, s + 0.30, s + 0.55)
			if en > 0.0:
				for f in [[0.0, -0.040], [1.0, 0.025]]:
					corrente(volta(pe.x, pe.y + f[1], e.larg, 0.022, 0.0, PI), 0.015, en * 1.02, e.lugar.y + 0.012, k + f[0])
					corrente(volta(pe.x, pe.y + f[1], e.larg, 0.022, PI, TAU), 0.015, en * 1.02, e.lugar.y - 0.012, k + f[0] + 3.0)
			if t > s + 0.35 and t < s + 0.60:
				clarao(pe.x, pe.y, 0.11, 1.0 - (t - s - 0.35) / 0.25, e.lugar.y - 0.03, k, true)
			# de um para o outro
			if n >= 3 or (n == 2 and k == 0):
				var o: Dictionary = _e[(k + 1) % n]
				var l := Aju.lim(t, 1.15 + 0.07 * k, 1.45 + 0.07 * k)
				if l > 0.0:
					var pu := -1.0
					if u >= 0.0 and u < 1.25:
						var m2 := n / 2.0
						var frente := posmod(k - _de, n)
						var tras := posmod(_de - 1 - k, n)
						pu = u * m2 - frente if frente <= tras else 1.0 - (u * m2 - tras)
						if pu < 0.0 or pu > 1.0:
							pu = -1.0
					var b := _peito(o)
					corrente(curva(pe, b, 0.012 + 0.043 * clampf(1.2 - pe.distance_to(b), 0.0, 1.0), 0.0012), 0.021, l * 1.02, minf(e.lugar.y, o.lugar.y) + 0.004, k * 2, pu)
			# o golpe que chega
			if n > 1 and u >= 0.0 and u < 1.3 and t - e.bate > 0.42:
				var falta: float = minf(posmod(k - _de, n), posmod(_de - k, n)) * 0.14
				if t - _pulso >= falta:
					e.bate = t
			var w: float = t - e.bate
			if w < 1.0:
				if k == _de:
					if w < 0.25:
						clarao(pe.x, pe.y, 0.17, 1.1 * (1.0 - w / 0.25), e.lugar.y - 0.04, k)
				else:
					bola(pe.x, pe.y, w, 0.19, 0.50, k * 3, e.lugar.y - 0.035)
				respingo(e.lugar.x, e.lugar.y, e.alt, w, 7, 0.7, k * 9 + int(e.bate * 3.0) % 7)
				luz(e.lugar.x, e.lugar.y, -0.45, 0.8 * exp(-w * 4.0))
		for i in _cai.size():
			var c: Array = _cai[i]
			var v: float = t - c[0]
			if v < 1.5:
				for j in 4:
					var x := (j + 0.5) / 4.0
					var p: Vector2 = (c[1] as Vector2).lerp(c[2], x)
					var z := maxf(0.0, 0.20 + 0.35 * v * Aju.h(i, j) - 1.5 * v * v)
					folha("elo", 0, 0, p.y, p.x + (Aju.h(j, i + 3) - 0.5) * 0.35 * minf(v, 0.5), p.y + z + 0.008, 0.00080, 1.0 - Aju.lim(v, 1.0, 1.5), 0.0, i, 0.0, Aju.h(i, j + 2) * 6.0 + minf(v, 0.45) * 9.0 * (Aju.h(j, i) - 0.5))

	## Os elos de um para o seguinte se partem e caem.
	func _parte(k: int) -> void:
		if t < INI + 0.6:
			return
		var e: Dictionary = _e[k]
		_cai.append([t, e.lugar, _e[(k + 1) % _e.size()].lugar if _e.size() > 1 else Vector2.ZERO])


static func correntes(pai: Node, dono: Node2D, centro: Vector2, alvos: Array, acertou := Callable()) -> Cena:
	var c := Correntes.new()
	c.alvos = alvos
	return Aux.nasce(pai, c, centro, dono, acertou)


# ------------------------------------------------------------ 56 · Crânios em Chamas
## Os crânios saem do cajado, perseguem o inimigo mais perto e explodem. explode(lugar no mundo, parte do dano).
class Cranios:
	extends Cena
	const N := 6
	const SAI := 0.30
	const PASSO := 0.20
	const VOO := 0.80
	const ECO := 1.2
	var alvos: Array = []          # quem cada crânio persegue
	var raio := 1.3
	var explode := Callable()
	var eco := false               # conjunto Cataclismo: cada explosão se repete, com metade do dano
	var _k: Array = []             # {m, o, oy, fim, y, hit}

	func montar() -> void:
		dur = SAI + PASSO * N + VOO + 0.3 + 2.0 + (ECO if eco else 0.0)
		for i in N:
			var m = alvos[i % alvos.size()] if not alvos.is_empty() else null
			_k.append({"m": m, "o": Vector2.ZERO, "oy": 0.0, "saiu": false, "fim": Vector2(0.6, 0.2), "y": 0.0, "hit": -1.0})

	func _pos(i: int, tt: float) -> Vector3:
		var s: Dictionary = _k[i]
		var sai := SAI + PASSO * i
		var u := Aju.lim(tt, sai, sai + VOO + 0.10 * (i % 3))
		var e := u * (0.55 + 0.45 * u)
		var o: Vector2 = s.o
		var b: Vector2 = s.fim
		var la := (1.0 if i % 2 == 1 else -1.0) * (0.16 + 0.14 * Aju.h(i, 3.0))
		var fr := signf(b.x - o.x) if absf(b.x - o.x) > 0.05 else 1.0
		var p := o.bezier_interpolate(o + Vector2((0.10 + 0.10 * Aju.h(i, 1.0)) * fr, 0.16 + 0.12 * Aju.h(i, 2.0)), o.lerp(b, 0.6) + Vector2(0, la), b, e)
		var w := sin(e * PI)
		return Vector3(p.x + 0.012 * sin(tt * 15.0 + i) * w, p.y + 0.016 * sin(tt * 12.0 + i * 2) * w, lerpf(s.oy, s.y, e))

	func _persegue(i: int) -> void:
		var s: Dictionary = _k[i]
		if not is_instance_valid(s.m) or s.m.dead:
			# o alvo caiu antes: vai no mais perto dele
			var aqui := global_position + Vector2(s.fim.x, -s.y) * U
			var bd := 5.0
			var novo = null
			for m in vivos():
				var d := Rules.gdist(m.global_position, aqui)
				if d < bd:
					bd = d
					novo = m
			s.m = novo
		if s.m != null:
			var p := rel(s.m.global_position)
			s.y = p.y
			s.fim = p + Vector2(-0.02, 0.215 * Aux.altura(s.m))

	func _boom(i: int, parte: float) -> void:
		treme(1.5 * parte, 0.22)
		if explode.is_valid():
			var s: Dictionary = _k[i]
			explode.call(global_position + Vector2(s.fim.x, -s.y) * U, parte)

	func quadro() -> void:
		var o := ponta()
		orbe(Aju.lim(t, 0.0, 0.12) * (1.0 - Aju.lim(t, SAI + PASSO * N, SAI + PASSO * N + 0.3)))
		var pe_y := rel(dono.global_position).y if tem_dono() else 0.0
		for i in N:
			var s: Dictionary = _k[i]
			var sai := SAI + PASSO * i
			if t < sai:
				continue
			if not s.saiu:
				s.saiu = true
				s.o = o
				s.oy = pe_y
			if s.hit < 0.0:
				_persegue(i)
				if t >= sai + VOO + 0.10 * (i % 3):
					s.hit = t
					_boom(i, 1.0)
			if t < sai + 0.2:
				clarao(s.o.x, s.o.y, 0.16, 1.1 * (1.0 - (t - sai) / 0.2), TOPO, i, true)
			if s.hit < 0.0:
				var p := _pos(i, t)
				var p2 := _pos(i, t + 0.02)
				var v := Vector2(p2.x - p.x, p2.y - p.y)
				var an := v.angle()
				var nas := Aju.lim(t, sai, sai + 0.14)
				poe(28, p.z - 0.020, p.x - cos(an) * 0.150 * nas, p.y - sin(an) * 0.150 * nas, 0.170 * nas, 0.085 * nas, 1.0, i * 3.1, 0.0, 0.0, an)
				clarao(p.x, p.y, 0.11, 0.55, p.z - 0.021, i, true)
				osso(0, (atan2(v.y * 1.2, v.x) + PI / 2.0) / TAU * 16.0, p.x, p.y, p.z - 0.022, 0.00112 * (0.35 + 0.65 * nas), 1.0, 0.0, 0.0, 0.9, 0.10 * sin(t * 16.0 + i))
				for j in 4:
					poe(16, p.z - 0.0212, p.x - cos(an) * 0.018 + (j - 1.5) * 0.021, p.y + 0.022, 0.036, 0.088 * (1.0 - 0.25 * absf(j - 1.5)), 0.95 * nas, i * 5 + j)
				luz(p.x, p.z, -0.42, 0.55)
				poe(3, PISO, p.x, p.z, 0.05, 0.024, 0.40, i)
				continue
			var w: float = t - s.hit
			var X: float = s.fim.x
			var Y: float = s.y
			var Z: float = s.fim.y
			bola(X, Z, w, 0.30, 0.80, i * 5 + 1, Y - 0.05)
			bola(X + 0.05, Z - 0.05, w - 0.05, 0.20, 0.70, i * 5 + 3, Y - 0.055)
			onda(X, Y, w, raio * Q, -1.0, 0.6)
			ossada(X, Y, Z - Y, w, 9, 0.85, i * 7 + 3, 0.00062, false)
			poeira(X, Y, w, 6, 0.17, i * 3, 0.55)
			respingo(X, Y, Z - Y, w, 9, 0.8, i * 5)
			if w < 0.18:
				clarao(X, Z, 0.36 * (1.0 + w), 1.25 * (1.0 - w / 0.18), Y - 0.06, i, true)
			luz(X, Y, -0.75, 1.3 * exp(-w * 4.0))
			mancha(X + 0.04, Y, 0.09 * Aju.lim(w, 0.4, 1.2), 1.0 - Aju.lim(t, dur - 0.7, dur), i * 2.3)
			if eco:
				var v := w - ECO
				bola(X, Z, v, 0.24, 0.70, i * 5 + 8, Y - 0.05)
				onda(X, Y, v, raio * Q * 0.8, -1.0, 0.5)
				if v >= 0.0 and not _marcos.has("e%d" % i):
					_marcos["e%d" % i] = true
					_boom(i, 0.5)


static func cranios(pai: Node, dono: Node2D, alvos: Array, raio: float, explode := Callable(), eco := false) -> void:
	var c := Cranios.new()
	c.alvos = alvos
	c.raio = raio
	c.explode = explode
	c.eco = eco
	Aux.nasce(pai, c, dono.global_position, dono)


# ------------------------------------------------------------ 60 · Pacto de Sangue
## A mão se corta, o sangue corre até cada invocação e as marcas acendem em todos. `golpe` faz o dano repartido correr pelas veias.
class Pacto:
	extends Cena
	const CORTE := 0.25
	const INI := 0.60
	var dura := 12.0
	var quem := Callable()         # devolve as invocações de agora
	var _lig := {}                 # invocação -> instante em que a veia saiu
	var _marcas := {}              # desenho -> a cópia por cima dele
	var _golpe := -9.0
	var _mat: ShaderMaterial
	var _ver := 0.0
	var _aliados: Array = []

	func montar() -> void:
		dur = INI + dura + 0.7
		_mat = ShaderMaterial.new()
		_mat.shader = PACTO

	func _exit_tree() -> void:
		for s in _marcas.values():
			if is_instance_valid(s):
				s.queue_free()

	func golpe() -> void:
		if t - _golpe > 0.5:
			_golpe = t

	## Riscos acesos em cima de cada camada do corpo (pele e roupa).
	func _marca(a: Node2D, b: float, pulso: float, s: float) -> void:
		var v = a.get("visual")
		if v == null or v.get("layers") == null:
			return
		if a.get("_chegando") == true:       # ainda sobe do portal: o corpo está cortado no chão
			b = 0.0
		for c in v.layers.values():
			var de = c.get("_sprite") if is_instance_valid(c) else null
			if not de is AnimatedSprite2D or de.sprite_frames == null:
				continue
			var o = _marcas.get(de)
			if not is_instance_valid(o):
				o = AnimatedSprite2D.new()
				o.material = _mat
				de.add_child(o)
				_marcas[de] = o
			if o.sprite_frames != de.sprite_frames:
				o.sprite_frames = de.sprite_frames
			o.centered = de.centered
			o.offset = de.offset
			o.flip_h = de.flip_h
			if o.animation != de.animation:
				o.animation = de.animation
			o.frame = de.frame
			o.modulate = Color(clampf(b, 0.0, 1.0), clampf(pulso * 0.25, 0.0, 1.0), fposmod(s, 32.0) / 32.0, forca)

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		global_position = dono.global_position
		var fim := INI + dura
		var at := Aju.lim(t, INI, INI + 0.5) * (1.0 - Aju.lim(t, fim, fim + 0.5))
		var pul := exp(-(t - _golpe) * 4.0)
		var bt := 0.35 + 0.35 * sin(t * 6.0)
		var rec := exp(-(t - _golpe - 0.38) * 5.0) if t > _golpe + 0.38 else 0.0
		_marca(dono, Aju.lim(t, INI - 0.2, INI + 0.5) * (1.0 - Aju.lim(t, fim, fim + 0.5)), bt * at + pul, 3.0)
		# o corte na mão
		var mao := ponta() + Vector2(0, -0.06)
		var w := t - CORTE
		if w > -0.1 and w < 0.45:
			garra(mao.x, mao.y, TOPO, 0.12, 0.08, -0.8, Aju.lim(w, -0.1, 0.08) * 0.6 + Aju.lim(w, 0.08, 0.45) * 0.4, 1.0 - Aju.lim(w, 0.25, 0.45), 4.0, true)
		if w > 0.0:
			respingo(mao.x, 0, 0.235, w, 18, 0.6, 3.0, Vector2(0.2, 0))
			if w < 0.2:
				clarao(mao.x, mao.y, 0.13, 1.0 - w / 0.2, TOPO, 2.0)
			if t < INI + 1.0:
				gotas(mao.x, mao.y, 7, 0.018, 5.0, 1.0 - Aju.lim(t, INI + 0.6, INI + 1.0), 0.24)
		mancha(0.04, -0.02, 0.17 * Aju.lim(t, CORTE + 0.2, INI + 0.4), 1.0 - Aju.lim(t, 2.4, 3.2), 6.0)
		onda(0, 0, t - INI, 1.15, 1.0, 0.95)
		onda(0, 0, t - INI - 0.25, 0.85, 1.0, 0.9)
		luz(0, 0, 0.9, 0.75 * at + 0.9 * pul)
		if pul > 0.05 and t - _golpe < 0.3:
			clarao(0.07, 0.22, 0.20, 1.1 * (1.0 - (t - _golpe) / 0.3), -0.05, 1.0)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.3
			_aliados = quem.call() if quem.is_valid() else []
			for a in _aliados:
				if not _lig.has(a):
					_lig[a] = maxf(t, INI) + 0.05 * (_lig.size() % 12)
			for de in _marcas.keys():
				if not is_instance_valid(de):
					_marcas.erase(de)
		var pe := Vector2(0, 0.23)
		var i := 0
		for a in _aliados:
			if not is_instance_valid(a) or a.dead:
				continue
			var ini: float = _lig[a]
			var li := ini + 0.35
			var on := Aju.lim(t, li, li + 0.45) * (1.0 - Aju.lim(t, fim, fim + 0.5))
			_marca(a, on, (bt + 0.25) * on + rec * 0.8, i * 2.7 + 1.0)
			var e := rel(a.global_position)
			var ch := e + Vector2(0, 0.23)
			if e.length() < 3.0:
				var arco := 0.07 + 0.03 * (i % 5)
				if i < 10:             # veia que fica ligada; muitas de uma vez pesariam
					fio(pe, ch, arco if i % 2 == 0 else -arco, 0.022, 0.0, i * 3, Aju.lim(t, ini, li + 0.1) * 1.02 + 1.05 * Aju.lim(t, fim - 0.1, fim + 0.5), 0.45 + 0.5 * pul, minf(e.y, 0.0) < 0.0)
				var u := (t - _golpe) / 0.38
				if u >= 0.0 and u < 1.0 and i < 10:
					for j in 3:
						var v := maxf(0.0, u - 0.06 * j)
						var p := pe.lerp(ch, v) + Vector2(0, arco * sin(v * PI))
						clarao(p.x, p.y, 0.075 - 0.012 * j, 1.2 - 0.25 * j, TOPO, j)
				if on > 0.0 and t - li < 0.5:
					clarao(ch.x, ch.y, 0.24, 0.8 * (1.0 - Aju.lim(t, li, li + 0.5)), e.y - 0.05, i)
				if rec > 0.4:
					clarao(ch.x, ch.y, 0.15, 0.9 * rec, e.y - 0.04, i)
				luz(e.x, e.y, 0.5, 0.42 * on + 0.5 * rec)
			i += 1


static func pacto(pai: Node, dono: Node2D, dura: float, quem: Callable) -> Cena:
	var c := Pacto.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono)


# ------------------------------------------------------------ 64 · Cegueira
## A cúpula engole a área, com a borda redonda que se dissolve. acertou(m, 0) para quem está dentro quando fecha; (m, 1) para quem entra depois.
class Cegueira:
	extends Cena
	const FECHA := 0.85
	var raio := 2.6
	var dura := 5.0
	var _pl: Cova.Chao
	var _pegos := {}               # monstro -> altura dos olhos
	var _ver := 0.0

	func montar() -> void:
		dur = FECHA + dura + 1.2
		_pl = Aju.placa(self, 1.0, raio * Q * 1.2)

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 1.1, 1.5)))
		var ab := Aju.sv(Aju.lim(t, 0.15, FECHA + 0.05))
		var so := 1.0 - Aju.lim(t, FECHA + dura, dur)
		var R := raio * Q
		poca(_pl, 0, 0, 0.75 * R * ab * so, so)
		luz(0, 0, -1.5, 0.30 * ab * so)
		var L := R / 0.66 * (1.0 + 0.02 * sin(t * 1.7))
		var abre := ab * (0.9 + 0.1 * so)
		poe(30, R * 0.5, 0, 0, L, L * 0.98, 0.95 * so * Aju.lim(ab, 0.0, 0.1), 3.0, abre, -1.0)
		poe(30, -R * 0.55, 0, 0, L, L * 0.98, 0.92 * so * Aju.lim(ab, 0.0, 0.1), 7.0, abre, 1.0)
		if t >= FECHA and t < FECHA + dura - 0.5:
			var primeira := not _marcos.has("fecha")
			if primeira:
				_marcos.fecha = true
				treme(1.4, 0.3)
			_ver -= get_process_delta_time()
			if _ver <= 0.0:
				_ver = 0.25
				for m in vivos():
					if not _pegos.has(m) and Rules.gdist(m.global_position, global_position) <= raio + 0.2:
						_pegos[m] = 0.31 * Aux.altura(m)
						avisa(m, 0 if primeira else 1)
		var i := 0
		for m in _pegos:
			i += 1
			if not is_instance_valid(m) or m.dead or i > 14:
				continue
			var p := rel(m.global_position)
			var al: float = _pegos[m]
			for j in 3:
				poe(3, p.y - 0.006, p.x + (j - 1) * 0.022, p.y + al + 0.004 * sin(t * 5.0 + j), 0.052, 0.036, 0.97 * so, j * 2 + i, 0.02)
			for j in 4:
				var v := fposmod(t * 0.55 + j / 4.0 + i * 0.13, 1.0)
				poe(3, p.y - 0.007, p.x - 0.02 - 0.10 * v + (Aju.h(j, i) - 0.5) * 0.03, p.y + al + 0.015 + 0.10 * v, 0.030 + 0.035 * v, 0.022 + 0.028 * v, 0.75 * so * (1.0 - v), j * 3 + i, 0.1 + 0.5 * v)


static func cegueira(pai: Node, dono: Node2D, centro: Vector2, raio: float, dura: float, acertou := Callable()) -> void:
	var c := Cegueira.new()
	c.raio = raio
	c.dura = dura
	Aux.nasce(pai, c, centro, dono, acertou)


## O primeiro golpe em quem está cego: rasgo violeta que aparece por cima da cúpula.
class GolpeCego:
	extends Cena
	var gr := 1.0
	var s := 0.0

	func montar() -> void:
		dur = 1.6
		s = randf() * 20.0
		treme(2.0, 0.3)

	func quadro() -> void:
		var al := 0.22 * gr
		if t < 0.6:
			garra(0, al, TOPO, 0.36 * gr, 0.24 * gr, -0.5 + s * 0.1, Aju.lim(t, -0.02, 0.14) * 0.62 + Aju.lim(t, 0.14, 0.5) * 0.38, 1.0 - Aju.lim(t, 0.3, 0.6), s)
		if t < 0.3:
			clarao(0, al, 0.20 * (1.0 + t), 0.8 * (1.0 - t / 0.3), TOPO, s, true)
		bola(0, al, t, 0.30 * gr, 0.60, s, TOPO)
		estouro(0.04, al + 0.01, t, 0.24 * gr, 0.55, s, TOPO)
		respingo(0, 0, al, t, 22, 1.15, s, Vector2(0.4, 0))
		onda(0, 0, t, 0.42, -1.0, 0.55)
		luz(0, 0, -0.8, 1.2 * exp(-t * 4.0))


static func golpe_cego(m: Node2D) -> void:
	var c := GolpeCego.new()
	c.gr = Aux.altura(m)
	Aux.nasce(m.get_parent(), c, m.global_position, null)


# ------------------------------------------------------------ 68 · Prisão de Costelas
## As costelas rasgam o peito do alvo e cravam no chão em volta. acertou(m, 0) = rasgo, 1 a 4 = apertos. Se ele morre preso,
## servo(m) tenta erguê-lo e devolve true quando consegue.
class Costelas:
	extends Cena
	const ABRE := 0.55
	const APERTA := [0.95, 1.65, 2.35, 3.05]      # depois de abrir
	const SOLTA := 3.7
	var alvo: Node2D
	var servo := Callable()
	var _p := Vector2.ZERO
	var _gr := 1.0
	var _morreu := -1.0
	var _servo := -1.0
	var _tenta := 0.0

	func montar() -> void:
		dur = ABRE + SOLTA + 1.4
		_gr = clampf(Aux.altura(alvo), 0.8, 2.0)

	func quadro() -> void:
		var vivo: bool = is_instance_valid(alvo) and not alvo.dead
		if vivo and _morreu < 0.0:
			_p = rel(alvo.global_position)
		var w := t - ABRE
		if not vivo and _morreu < 0.0:
			if is_instance_valid(alvo):
				_p = rel(alvo.global_position)
			_morreu = t
			if w <= 0.0:
				queue_free()       # caiu antes de as costelas saírem
				return
			dur = t + 4.2
		var x := _p.x
		var y := _p.y
		var ch := _p + Vector2(0, 0.215 * _gr)
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.8, 1.2)))
		if w < 0.0:
			var pr := Aju.lim(t, 0.05, ABRE)
			clarao(ch.x, ch.y, 0.10 + 0.12 * pr, 0.9 * pr, y - 0.03, 2.0)
			fio(ponta(), ch, 0.10, 0.026, 1.0, 3.0, Aju.lim(t, 0.0, 0.3) * 1.02 + 1.05 * Aju.lim(t, 0.3, 0.7), 1.0)
			return
		if not _marcos.has("abre"):
			_marcos.abre = true
			treme(2.2, 0.35)
			avisa(alvo, 0)
		var dor := 0.0
		for k in APERTA.size():
			var v: float = w - APERTA[k]
			if v < 0.0:
				continue
			if not _marcos.has(k):
				_marcos[k] = t if _morreu < 0.0 else -9.0
				if _morreu < 0.0:
					avisa(alvo, k + 1)
			v = t - float(_marcos[k])
			dor = maxf(dor, exp(-v * 6.0))
			respingo(x, y, 0.24 * _gr, v, 9, 0.65, k * 6 + 9)
			if v < 0.2:
				clarao(ch.x, ch.y, 0.17, 0.7 * (1.0 - v / 0.2), y - 0.05, k)
		# morreu preso: vira servo, assim que o corpo puder ser erguido
		if _morreu >= 0.0 and _servo < 0.0 and t > _morreu + 0.7:
			_tenta -= get_process_delta_time()
			if _tenta <= 0.0:
				_tenta = 0.25
				if t > _morreu + 2.4 or not servo.is_valid() or servo.call(alvo):
					_servo = t
					dur = t + 2.0
		var cz := 0.0
		if _servo >= 0.0:
			cz = Aju.lim(t, _servo, _servo + 0.85)
		elif _morreu < 0.0:
			cz = Aju.lim(w, SOLTA, SOLTA + 0.8)
		if cz < 1.0:
			var q := mini(7, int(Aju.lim(w, 0.0, 0.52) * 8.0))
			var tr := 0.0025 * dor * sin(t * 80.0)
			for l in 2:
				folha("costela", q, l, y + (-0.028 if l == 1 else 0.028) * _gr, x + tr, y, 0.00212 * _gr, 1.0, cz, l * 3 + 1)
		respingo(x, y, 0.24 * _gr, w, 34, 1.05, 3.0)
		estouro(ch.x, ch.y, w, 0.34 * _gr, 0.62, 5.0, y - 0.045)
		if w < 0.25:
			clarao(ch.x, ch.y, 0.36, 1.3 * (1.0 - w / 0.25), y - 0.05)
		mancha(x, y - 0.01, 0.24 * _gr * Aju.lim(w, 0.2, 1.4), 1.0 - Aju.lim(t, dur - 0.8, dur), 7.0)
		var v := w - 0.42
		if v > 0.0 and v < 1.3:
			if not _marcos.has("crava"):
				_marcos.crava = true
				treme(1.6, 0.25)
			for i in 8:
				var a := (i + 0.5) / 8.0 * TAU
				terra(x + cos(a) * 0.177 * _gr, y + sin(a) * 0.088 * _gr, v - 0.02 * (i % 3), 5, 0.45, i * 5)
				poeira(x + cos(a) * 0.177 * _gr, y + sin(a) * 0.088 * _gr, v - 0.02 * (i % 3), 3, 0.06, i, 0.55)
		if vivo and cz <= 0.0:
			gotas(x, y + 0.22 * _gr, 6, 0.09, 7.0, 0.9, 0.22 * _gr)
		if cz > 0.0 and cz < 1.0:
			fumo(x, y, 6, 0.24, 5.0, 0.5 * sin(cz * PI))
		if _servo >= 0.0:
			negras(x, y - 0.02, 1.5 * _gr, 0.8 * sin(cz * PI), 4.0, 8)
			luz(x, y, -0.8, 1.1 * sin(cz * PI))
			onda(x, y, t - _servo - 0.6, 0.55, -1.0, 0.6)


static func costelas(pai: Node, dono: Node2D, alvo: Node2D, acertou := Callable(), servo := Callable()) -> void:
	var c := Costelas.new()
	c.alvo = alvo
	c.servo = servo
	Aux.nasce(pai, c, dono.global_position, dono, acertou)
