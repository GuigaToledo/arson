extends RefCounted
## Últimas primordiais do Necromancer: Julgamento das Almas, montaria do dragão esqueleto (o chão e o rastro; o bicho é de
## world/dragao_voador.gd), Fusão Profana e Trono do Rei Morto. Só desenho, nas medidas de necro_magias_fx.gd; as regras ficam em
## game/necro_prim.gd e game/colosso.gd. Juiz, dragão, trono e colosso são 3D renderizado (ferramentas/sprites3d/necro_pecas2.py).
## Sem class_name: use preload.

const Fx1 := preload("res://scripts/world/necro_prim_fx.gd")
const Base := Fx1.Base
const Aju := Base.Aju
const Aux := Base.Aux
const U := Base.U
const TOPO := Base.TOPO
const PISO := Base.PISO


# ------------------------------------------------------------ 345 · Julgamento das Almas
## O juiz encapuzado sobe atrás do jogador e pesa as almas arrancadas dos vivos. acertou(m, 0) quando a alma sai, (m, 1) quando ela
## volta e explode dentro do corpo, (m, 2) para o vizinho pego na explosão e (m, 3) para quem recebe a alma de um corpo caído.
class Julgamento:
	extends Fx1.Cena
	const ARRANCA := 0.95
	const VEREDITO := 2.15
	const VOLTA := 0.28
	const MAX := 12
	const LUGAR := Vector2(0, 0.62)
	const KJ := 0.0040
	const PRATOS := [0, 0, 1, 2, 3, 3, 4, 5, 6, 7]
	var raio := 8.0
	var corpos: Array = []         # lugares no mundo de quem já caiu
	var _a: Array = []
	var _resto: Array = []
	var _c: Array = []

	func montar() -> void:
		dur = 4.3
		var l := vivos().filter(func(m): return Rules.gdist(m.global_position, global_position) <= raio)
		l.sort_custom(func(a, b): return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
		for i in l.size():
			if i >= MAX:
				_resto.append(l[i])
				continue
			var s := vulto(l[i], i * 3.0 + 1.0)
			_a.append({"m": l[i], "s": s, "esc": _esc, "p": rel(l[i].global_position), "dir": str(l[i].facing), "saiu": false})
		for i in mini(10, corpos.size()):
			_c.append({"p": rel(corpos[i]), "alvo": l[i % l.size()] if not l.is_empty() else null, "foi": false})

	func _prato(lado: int, col: int) -> Vector2:
		var th: float = [0.0, 0.08, 0.17, 0.25, 0.10, -0.12, -0.27, -0.33][col]
		return LUGAR + Vector2(lado * 0.74, 0.60 + lado * th * 0.75)

	func quadro() -> void:
		if some_sem_dono():
			return
		var so := Aju.sv(Aju.lim(t, 0.2, ARRANCA))
		var vai := Aju.lim(t, 3.2, 4.1)
		var on := so * (1.0 - vai)
		var col: int = PRATOS[clampi(int(Aju.lim(t, ARRANCA, VEREDITO) * PRATOS.size()), 0, PRATOS.size() - 1)]
		var L := LUGAR
		# o poço de onde ele sobe
		mancha(L.x, L.y, 0.80 * on, 0.9 * on, 4.0)
		poe(33, PISO, L.x, L.y, 1.5 * on, 0.75 * on, 0.95 * on, 3.0, 0.0, -1.0)
		luz(L.x, L.y - 0.1, -2.6, 0.55 * on)
		luz(L.x, L.y - 0.2, 1.2, 0.40 * on)
		if t < 1.5:
			terra(L.x, L.y, t - 0.15, 28, 1.8, 2.0)
			poeira(L.x, L.y, t - 0.15, 16, 1.0, 3.0)
			if not _marcos.has("abre"):
				_marcos.abre = true
				treme(3.5, 1.0)
		folha("juiz", col, 0, L.y + 0.02, L.x, L.y - 0.35 * (1.0 - so) - 0.25 * vai, KJ, 1.0, maxf(1.0 - so, vai), 2.0, 0.9)
		negras(L.x, L.y - 0.05, 3.4, 0.30 * on, 3.0, 6)
		fumo(L.x, L.y, 14, 0.9, 6.0, 0.8 * on, 0.0)
		brasas(L.x, L.y + 0.1, 18, 0.7, 4.0, on, 1.5)
		for e in _a:
			_alma(e, _a.find(e), col)
		if t >= ARRANCA and not _marcos.has("resto"):
			_marcos.resto = true
			for m in _resto:
				avisa(m, 0)
		for i in _c.size():
			_caida(_c[i], i)
		if t >= VEREDITO:
			if not _marcos.has("sent"):
				_marcos.sent = true
				treme(3.0, 0.25)
			var u := t - VEREDITO - VOLTA
			if u >= 0.0 and not _marcos.has("cai"):
				_marcos.cai = true
				treme(7.0, 0.7)
				_explodir()
			onda(0, 0, u, 4.0, -1.0, 0.9)
			onda(0, 0, u - 0.10, 3.0, 1.0, 0.9)

	func _alma(e: Dictionary, i: int, col: int) -> void:
		var m = e.m
		if is_instance_valid(m):
			e.p = rel(m.global_position)
		var p: Vector2 = e.p
		var u := t - ARRANCA - 0.025 * i
		if u < 0.0:
			if t > 0.5:                # o chão puxa quem vai ser julgado
				poe(33, PISO, p.x, p.y, 0.26, 0.13, Aju.lim(t, 0.5, ARRANCA), i * 3.0, 0.0, -1.0)
			return
		if not e.saiu:
			e.saiu = true
			avisa(m, 0)
		var w := Aju.lim(t, VEREDITO, VEREDITO + VOLTA)
		var h := 0.62 * Aju.sv(Aju.lim(u, 0.0, 0.45)) * (1.0 - w * w) + 0.03 * sin(t * 6.0 + i)
		respingo(p.x, p.y, 0.25, u, 8, 0.8, i * 5.0)
		if w < 1.0:
			var q := p + Vector2(0.05 * sin(t * 9.0 + i * 2.0), h)
			poe(33, PISO, p.x, p.y, 0.24, 0.12, 0.9, i * 3.0, 0.0, -1.0)
			luz(p.x, p.y, -0.7, 0.55)
			_esc = e.esc
			mostra(e.s, q, "idle", t * 9.0, e.dir, 1.04, 0.10 + 0.25 * (1.0 - Aju.lim(u, 0.0, 0.3)), 0.4 * sin(t * 8.0 + i), 0.90)
			clarao(q.x, q.y + 0.2, 0.20, 0.32, q.y - 0.1, i, true)
			fio(p + Vector2(0, 0.18), q + Vector2(0, 0.10), 0.02, 0.10, 1.0, i, minf(1.0, u * 5.0), 0.9)
			if t < VEREDITO:           # os pratos puxam as almas
				fio(q + Vector2(0, 0.22), _prato(1 if i % 2 == 0 else -1, col), 0.18, 0.05, 0.0 if i % 2 else 1.0, i + 7.0, Aju.lim(u, 0.15, 0.6), 0.55 * Aju.lim(u, 0.15, 0.4))
		elif e.s != null:
			e.s.visible = false
		var x := t - VEREDITO - VOLTA
		if x >= 0.0:
			estouro(p.x, p.y + 0.22, x, 0.46, 0.55, i * 5.0, p.y - 0.06)
			clarao(p.x, p.y + 0.22, 0.42, 0.8 * (1.0 - Aju.lim(x, 0.0, 0.25)), TOPO, i, true)
			respingo(p.x, p.y, 0.25, x, 16, 1.7, i * 7.0 + 1.0)
			ossada(p.x, p.y, 0.3, x, 5, 1.0, i * 3.0)
			onda(p.x, p.y, x, 0.9, 1.0, 0.6)
			mancha(p.x, p.y, 0.22 * Aju.lim(x, 0.0, 0.2), 0.8 * (1.0 - Aju.lim(x, 1.2, 1.8)), i)
			luz(p.x, p.y, -1.0, 0.9 * (1.0 - Aju.lim(x, 0.0, 0.5)))

	func _explodir() -> void:
		var l := _a.map(func(e): return e.m) + _resto
		for m in l:
			avisa(m, 1)
		for m in l:
			if not is_instance_valid(m):
				continue
			var n := 0
			for o in l:
				if o != m and is_instance_valid(o) and n < 3 and Rules.gdist(o.global_position, m.global_position) <= 1.8:
					n += 1
					avisa(m, 2)

	## A alma de um corpo caído sobe e mergulha num vivo.
	func _caida(e: Dictionary, i: int) -> void:
		var u := t - ARRANCA - 0.05 * i
		if u < 0.0 or not is_instance_valid(e.alvo):
			return
		var chega := VEREDITO + VOLTA + 0.06 * i
		var a: Vector2 = rel(e.alvo.global_position) + Vector2(0, 0.24)
		if t < chega:
			var alto: Vector2 = e.p + Vector2(0.18 * sin(t * 4.0 + i), 0.75 * Aju.sv(Aju.lim(u, 0.0, 0.7)))
			var w := Aju.lim(t, chega - 0.35, chega)
			var p := alto.lerp(a, w * w)
			poe(16, TOPO, p.x, p.y + 0.04, 0.075, 0.13, 0.95, i * 4.0)
			osso(0, t * 14.0 + i, p.x, p.y, TOPO, 0.0009, 0.95, 0.15, i, -0.8)
			clarao(p.x, p.y, 0.12, 0.6, TOPO, i, true)
			fio(e.p, p, 0.05, 0.05, 1.0, i, 1.0, 0.5 * (1.0 - w))
			return
		if not e.foi:
			e.foi = true
			avisa(e.alvo, 3)
		estouro(a.x, a.y, t - chega, 0.26, 0.4, i * 5.0, a.y - 0.3)


static func julgamento(pai: Node, dono: Node2D, raio: float, corpos: Array, acertou := Callable()) -> Node2D:
	Base.Folhas.aquece(["juiz"])
	var c := Julgamento.new()
	c.raio = raio
	c.corpos = corpos
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 359 · Montaria
## O que o dragão faz no chão e no ar em volta dele: a cova que se abre, a poeira de cada batida de asa e o rastro de almas.
class Montaria:
	extends Fx1.Cena
	var altura := 0.0
	var vel := Vector2.ZERO
	var _de := Vector2.ZERO
	var _b: Array = []             # batidas de asa: [lugar, instante]
	var _r: Array = []             # rastro: [lugar no mundo, instante]
	var _prox := 0.0

	func montar() -> void:
		dur = 0.0
		_de = global_position

	func bateu() -> void:
		if altura < 0.6 and _b.size() < 4:
			_b.append([dono.global_position, t])

	func quadro() -> void:
		if not is_instance_valid(dono):
			queue_free()
			return
		global_position = dono.global_position
		if t < 1.9:
			var o := rel(_de)
			var f := 1.0 - Aju.lim(t, 1.1, 1.8)
			mancha(o.x, o.y, 0.70 * Aju.sv(Aju.lim(t, 0.0, 0.25)), f, 5.0)
			poe(33, PISO, o.x, o.y, 1.1 * sqrt(minf(1.0, t * 2.0)), 0.55 * sqrt(minf(1.0, t * 2.0)), f, 7.0, 0.0, -1.0)
			terra(o.x, o.y, t - 0.08, 32, 1.9, 3.0)
			poeira(o.x, o.y, t - 0.08, 18, 1.0, 4.0)
			ossada(o.x, o.y, 0.1, t - 0.10, 10, 1.5, 6.0)
			negras(o.x, o.y, 3.0, 0.6 * f, 2.0, 6)
			onda(o.x, o.y, t - 0.10, 1.8, -1.0, 0.8)
			luz(o.x, o.y, -1.6, 0.8 * f)
			if not _marcos.has("abre"):
				_marcos.abre = true
				treme(4.0, 0.5)
		for b in _b.duplicate():
			var u: float = t - b[1]
			if u > 0.9:
				_b.erase(b)
				continue
			var p := rel(b[0])
			poeira(p.x, p.y, u, 9, 0.75, b[1] * 7.0, 0.34)
		_prox -= get_process_delta_time()
		if _prox <= 0.0 and vel.length() > 0.2:
			_prox = 0.045
			_r.append([dono.global_position + Vector2(0, -altura * U + 14.0), t])
		for i in range(_r.size() - 1, -1, -1):
			var u: float = t - _r[i][1]
			if u > 0.95:
				_r.remove_at(i)
				continue
			var p := rel(_r[i][0])
			var s: float = fposmod(_r[i][1] * 37.0, 31.0)
			var x := p.x + (Aju.h(s, 1.0) - 0.5) * 0.36
			var y := p.y + (Aju.h(s, 2.0) - 0.5) * 0.16
			var z := p.y - altura
			poe(16, z + 0.12, x, y + 0.05 * u, 0.075 * (1.0 - 0.5 * u), 0.12 * (1.0 - 0.4 * u), 0.55 * (1.0 - u / 0.95), s)
			poe(3, z + 0.13, x, y + 0.10 * u, 0.06 + 0.10 * u, 0.05 + 0.08 * u, 0.40 * sin(minf(1.0, u / 0.95) * PI), s, u * 0.6, 0.0)
			poe(11, z + 0.11, x + 0.05 * sin(s), y + 0.12 * u, 0.010, 0.008, 1.0 - u / 0.95, s, 0.0, 0.0, 1.2)


static func montaria(pai: Node, dono: Node2D) -> Node2D:
	return Aux.nasce(pai, Montaria.new(), dono.global_position, dono)


## O dragão desmonta: os ossos caem de onde ele voava.
class Desmonta:
	extends Fx1.Cena
	var alto := 0.3

	func montar() -> void:
		dur = 2.0

	func quadro() -> void:
		ossada(0, 0, alto, t, 26, 1.2, 3.0, 0.0011)
		estouro(0, alto, t, 0.55, 0.5, 4.0, -0.2)
		poeira(0, 0, t - 0.25, 14, 0.8, 2.0)
		negras(0, alto * (1.0 - minf(1.0, t * 1.5)), 2.4, 0.6 * (1.0 - Aju.lim(t, 0.2, 0.8)), 5.0, 5)
		luz(0, 0, -1.0, 0.7 * (1.0 - Aju.lim(t, 0.0, 0.7)))


static func desmonta(pai: Node, onde: Vector2, alto: float) -> void:
	var c := Desmonta.new()
	c.alto = alto
	Aux.nasce(pai, c, onde, null)


# ------------------------------------------------------------ 373 · Fusão Profana
## Carne, osso e sombra das invocações correm para o mesmo ponto, de onde o colosso se levanta.
class Fusao:
	extends Fx1.Cena
	const ERGUE := 1.0
	var de: Array = []             # lugares no mundo de cada invocação

	func montar() -> void:
		dur = 2.8

	func quadro() -> void:
		var f := 1.0 - Aju.lim(t, 1.9, 2.7)
		var so := Aju.sv(Aju.lim(t, 0.0, 0.7))
		mancha(0, 0, 0.75 * so, f, 6.0)
		poe(33, PISO, 0, 0, 1.6 * so, 0.8 * so, f, 5.0, 0.0, -1.0 if t < ERGUE else 1.0)
		poe(37, PISO, 0, 0, 0.62 * so, 0.31 * so, f, 3.0, 0.0, 1.0)
		luz(0, 0, -2.0, 0.7 * so * f)
		for i in de.size():
			var p := rel(de[i])
			var s := i * 3.0 + 1.0
			estouro(p.x, p.y + 0.2, t, 0.32, 0.45, s, p.y - 0.05)
			respingo(p.x, p.y, 0.2, t, 8, 1.0, s)
			poe(33, PISO, p.x, p.y, 0.26, 0.13, 1.0 - Aju.lim(t, 0.6, 1.0), s, 0.0, -1.0)
			var w := Aju.lim(t, 0.05 + 0.03 * (i % 6), ERGUE)
			if w > 0.0 and w < 1.0:
				var al := sin(w * PI)
				fio(p + Vector2(0, 0.18), Vector2(0, 0.45), 0.25, 0.11, 1.0 if i % 2 else 0.0, s, w * 1.9, 0.95)
				for j in 4:
					var v := clampf(w * 1.35 - 0.10 * j, 0.0, 1.0)
					var q := p.lerp(Vector2.ZERO, v * v)
					var h := 0.20 + 0.55 * sin(v * PI) + 0.10 * j * (1.0 - v)
					osso(j % 3, t * 18.0 + i * 3 + j, q.x, q.y + h, q.y, 0.00100, 1.0 if v < 1.0 else 0.0, 0.0, s, 0.0, t * 6.0 + j)
				var g := p.lerp(Vector2.ZERO, w * w)
				negras(g.x, g.y + 0.15, 1.8, 0.8 * al, s, 4)
		var u := t - ERGUE
		if u >= 0.0:
			if not _marcos.has("ergue"):
				_marcos.ergue = true
				treme(8.0, 0.8)
			clarao(0, 0.5, 0.8, 0.8 * (1.0 - Aju.lim(u, 0.0, 0.35)), TOPO, 3.0, true)
			onda(0, 0, u, 2.8, 1.0, 1.0)
			onda(0, 0, u - 0.12, 2.0, -1.0, 0.9)
			terra(0, 0, u, 36, 2.3, 4.0)
			poeira(0, 0, u, 20, 1.2, 5.0)
			respingo(0, 0, 0.5, u, 30, 2.2, 6.0)
			ossada(0, 0, 0.5, u, 16, 1.8, 8.0)
		fumo(0, 0, 12, 0.7, 5.0, 0.8 * so * f, 0.0)
		brasas(0, 0.1, 16, 0.6, 7.0, so * f, 1.3)


static func fusao(pai: Node, dono: Node2D, onde: Vector2, de: Array) -> Node2D:
	var c := Fusao.new()
	c.de = de
	return Aux.nasce(pai, c, onde, dono)


## Os dois punhos do colosso no chão.
class Marretada:
	extends Fx1.Cena

	func montar() -> void:
		dur = 1.5
		treme(4.5, 0.3)

	func quadro() -> void:
		var f := 1.0 - Aju.lim(t, 0.8, 1.4)
		poe(37, PISO, 0, 0, 0.50 * minf(1.0, t * 9.0), 0.25 * minf(1.0, t * 9.0), f, 9.0, 0.0, -1.0)
		onda(0, 0, t, 1.35, -1.0, 0.55)
		onda(0, 0, t - 0.06, 1.0, 1.0, 0.5)
		terra(0, 0, t, 22, 1.7, 2.0)
		poeira(0, 0, t, 14, 0.9, 3.0)
		for i in 5:
			var g := i * TAU / 5.0 + 0.4
			poe(16, sin(g) * 0.18, cos(g) * 0.36, sin(g) * 0.18 + 0.07, 0.07, 0.16, 0.9 * (1.0 - Aju.lim(t, 0.15, 0.6)), i * 4.0)
		luz(0, 0, -1.4, 0.9 * (1.0 - Aju.lim(t, 0.0, 0.5)))


static func marretada(pai: Node, onde: Vector2) -> void:
	Aux.nasce(pai, Marretada.new(), onde, null)


class Desaba:
	extends Fx1.Cena

	func montar() -> void:
		dur = 2.1
		treme(5.0, 0.6)

	func quadro() -> void:
		for i in 3:
			ossada(0, 0, 0.3 + 0.3 * i, t - 0.05 * i, 14, 1.3, 3.0 + i * 9.0, 0.0012)
		respingo(0, 0, 0.6, t, 30, 1.8, 5.0)
		estouro(0, 0.45, t, 0.85, 0.6, 2.0, -0.2)
		poeira(0, 0, t - 0.1, 20, 1.2, 4.0)
		onda(0, 0, t, 2.0, -1.0, 0.8)
		mancha(0, 0, 0.5 * Aju.lim(t, 0.1, 0.4), 0.9 * (1.0 - Aju.lim(t, 1.3, 2.0)), 3.0)
		luz(0, 0, -1.6, 0.8 * (1.0 - Aju.lim(t, 0.0, 0.8)))


static func desaba(pai: Node, onde: Vector2) -> void:
	Aux.nasce(pai, Desaba.new(), onde, null)


# ------------------------------------------------------------ 386 · Trono do Rei Morto
## O trono rasga o chão debaixo do jogador, que se senta nele; de lá correntes de sangue comandam o grupo.
class Trono:
	extends Fx1.Cena
	const SOBE := 0.65
	const KT := 0.0033
	const ASSENTO := 36.0          # altura do assento, em pixels
	var dura := 15.0
	var quem := Callable()
	var _d := 2                    # direção do trono: 1 sudeste, 2 sul, 3 sudoeste (as que mostram quem senta)
	var _l: Array = []
	var _ver := 0.0

	func montar() -> void:
		dur = dura + 0.9
		if not is_instance_valid(dono):
			return
		var foe = dono.get("foe")
		var v: Vector2 = foe.global_position - dono.global_position if is_instance_valid(foe) else Iso.dir_vector(str(dono.facing)) * 100.0
		_d = 1 if v.x > 60.0 else (3 if v.x < -60.0 else 2)

	func acaba() -> void:
		if t < dura:
			dura = t
			dur = t + 0.9
			_larga()

	func _larga() -> void:
		if is_instance_valid(dono) and dono.has_meta("assento"):
			dono.remove_meta("assento")
			if is_instance_valid(dono.get("visual")):
				dono.visual.sentado = -1.0
				dono.visual.position.y = 0.0

	func _exit_tree() -> void:
		_larga()

	func quadro() -> void:
		if some_sem_dono():
			return
		var so := Aju.sv(Aju.lim(t, 0.05, SOBE))
		var fim := Aju.lim(t, dura, dura + 0.6)
		var on := so * (1.0 - fim)
		if t < dura:
			dono.set_meta("assento", -ASSENTO * so)
			dono.visual.position.y = -ASSENTO * so
			if t > 0.22:
				dono.visual.sentado = _d * 2.0
			if rel(dono.global_position).length() > 0.25:      # foi levado para longe
				acaba()
		else:
			_larga()
		var pulso := pow(0.5 + 0.5 * sin(t * 4.2), 3.0)
		mancha(0, 0, 0.72 * on, 0.95 * on, 5.0)
		poe(33, PISO, 0, 0, 1.0 * on, 0.5 * on, 0.9 * on, 4.0, 0.0, 1.0)
		luz(0, 0, 1.7, (0.40 + 0.25 * pulso) * on)
		luz(0, 0.1, -0.9, 0.35 * on)
		folha("trono", _d, 0, 0.12, 0, -0.02 - 0.30 * (1.0 - so) - 0.2 * fim, KT, 1.0, maxf(1.0 - so, fim), 3.0, 0.10 + 0.22 * pulso)
		if t < 1.4:
			terra(0, 0, t - 0.08, 26, 1.7, 2.0)
			poeira(0, 0, t - 0.08, 16, 0.9, 3.0)
			onda(0, 0, t - 0.3, 2.4, 1.0, 0.9)
			if not _marcos.has("abre"):
				_marcos.abre = true
				treme(4.5, 0.6)
		negras(0, 0.18, 3.2, 0.35 * on, 6.0, 5)
		fumo(0, 0.05, 10, 0.7, 4.0, 0.7 * on, 0.4)
		brasas(0, 0.1, 18, 0.5, 5.0, on, 1.2)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.4
			_l = quem.call() if quem.is_valid() else []
		var n := 0
		for a in _l:
			if not is_instance_valid(a) or a.dead:
				continue
			var p := rel(a.global_position)
			if p.length() > 4.2 or n >= 14:
				continue
			n += 1
			var q := fposmod(t * 1.3 + n * 0.37, 1.0)
			poe(33, PISO, p.x, p.y, 0.24, 0.12, 0.85 * on, n * 3.0, 0.0, 1.0)
			luz(p.x, p.y, 0.5, (0.3 + 0.4 * pulso) * on)
			brasas(p.x, p.y, 4, 0.11, n, 0.9 * on, 0.4)
			if n <= 10:                # a ordem do rei corre do trono até cada um
				fio(Vector2(0, 0.42), p + Vector2(0, 0.16), 0.20, 0.035, 0.0, n, q * 2.0, 0.55 * on)
		if fim > 0.0:
			var u := t - dura
			ossada(0, 0, 0.4, u, 18, 1.0, 7.0)
			poeira(0, 0, u, 14, 0.8, 8.0)
			estouro(0, 0.35, u, 0.6, 0.5, 5.0, -0.2)


static func trono(pai: Node, dono: Node2D, dura: float, quem: Callable) -> Node2D:
	Base.Folhas.aquece(["trono"])
	var c := Trono.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono)
