extends RefCounted
## Magias do Necromancer dos níveis 72 a 96: Manto da Noite, Hemorragia, Marca Rubra, Muralha de Ossos, Maré Rubra, Olho do Vazio e
## Fome das Trevas. Só desenho, com as medidas e os avisos de necro_magias_fx.gd; as regras ficam em game/necro_golpes3.gd.
## Asas, coração, vértebras, onda e olho são 3D renderizado (ferramentas/sprites3d/necro_pecas2.py). Sem class_name: use preload.

const Fx2 := preload("res://scripts/world/necro_magias2_fx.gd")
const Base := Fx2.Base
const Aju := Base.Aju
const Aux := Base.Aux
const U := Base.U
const TOPO := Base.TOPO
const PISO := Base.PISO
const Q := Fx2.Q


class Cena:
	extends Fx2.Cena

	static func dir_do(a) -> int:
		return maxi(0, Iso.DIRS.find(str(a.facing))) if is_instance_valid(a) and a.get("facing") != null else 2

	## Direção no chão (radianos, y para cima) -> coluna ou linha das folhas de 16 lados.
	static func lado16(g: float) -> int:
		return posmod(roundi(g / (TAU / 16.0)), 16)

	func gotas_ate(de: Vector2, ate: Vector2, u: float, n: int, s: float) -> void:
		for j in n:
			var v := Aju.sv(Aju.lim(u, 0.06 * j, 0.45 + 0.06 * j))
			if v <= 0.0 or v >= 1.0:
				continue
			var p := de.lerp(ate, v) + Vector2((Aju.h(j, s) - 0.5) * 0.16, 0.10 + 0.08 * Aju.h(j, s + 1.0)) * sin(v * PI)
			poe(18, TOPO, p.x, p.y, 0.013, 0.013, 1.0, j * 3 + s)
			clarao(p.x, p.y, 0.030, 0.5, TOPO, j)


# ------------------------------------------------------------ 72 · Manto da Noite
## Asas de sombra rasgam as costas do jogador e de cada invocação. `bebe` faz o sangue de quem apanhou voltar voando.
class Manto:
	extends Cena
	var dura := 15.0
	var quem := Callable()
	var _ver := 0.0
	var _l: Array = []
	var _bebe: Array = []          # [de onde, instante]

	func montar() -> void:
		dur = dura + 0.8

	func bebe(onde: Vector2) -> void:
		if _bebe.size() < 6:
			_bebe.append([onde, t])

	func _asas(a, k: float, ab: float, s: float) -> void:
		var p := rel(a.global_position)
		var d := dir_do(a)
		var atras := d in [0, 1, 2, 3, 4]
		var f := int(t * 6.0 + s) % 6
		folha("manto", f, d, p.y + (0.13 if atras else -0.13), p.x, p.y + 0.01, k * (0.35 + 0.65 * ab), Aju.lim(ab, 0.0, 0.3), 1.0 - Aju.lim(ab, 0.1, 0.9), s, 0.8 * (1.0 - ab))
		if ab > 0.05:
			negras(p.x, p.y + 0.02, 0.8 * k / 0.0036, 0.42 * ab, s, 3)
			luz(p.x, p.y, -0.45, 0.40 * ab)

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		global_position = dono.global_position
		var ab := Aju.sv(Aju.lim(t, 0.15, 0.75)) * (1.0 - Aju.lim(t, dura, dura + 0.6))
		_asas(dono, 0.0034, ab, 1.0)
		if t < 1.0:
			var w := t / 1.0
			poe(33, PISO, 0, 0, 1.1 * w, 0.55 * w, 1.0 - w * w, 3.0, 0.0, -1.0)
			onda(0, 0, t - 0.2, 1.4, -1.0, 0.8)
			estouro(0, 0.22, t - 0.18, 0.42, 0.5, 4.0, -0.2)
			fumo(0, 0, 8, 0.5, 2.0, 0.8 * (1.0 - w), 0.0)
			if t > 0.2 and not _marcos.has("abre"):
				_marcos.abre = true
				treme(2.0, 0.3)
		for i in 5:                    # penumbra que se arrasta no chão
			var g := t * 0.5 + i * TAU / 5.0
			poe(3, PISO, cos(g) * 0.20, sin(g) * 0.10, 0.17, 0.085, 0.42 * ab, i * 3)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.4
			_l = quem.call() if quem.is_valid() else []
		var n := 0
		for a in _l:
			if n >= 10 or not is_instance_valid(a) or a.dead:
				continue
			var li := 0.35 + 0.07 * n
			n += 1
			if rel(a.global_position).length() < 3.5:
				_asas(a, 0.0021 * clampf(a.visual.scale.x, 0.8, 1.5) if a.get("visual") != null else 0.0021, Aju.sv(Aju.lim(t, li, li + 0.5)) * (1.0 - Aju.lim(t, dura, dura + 0.6)), n * 1.7 + 2.0)
		for b in _bebe.duplicate():
			var u: float = t - b[1]
			if u > 0.8:
				_bebe.erase(b)
				continue
			gotas_ate(rel(b[0]) + Vector2(0, 0.2), Vector2(0, 0.23), u, 5, b[1])


static func manto(pai: Node, dono: Node2D, dura: float, quem: Callable) -> Cena:
	var c := Manto.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono)


# ------------------------------------------------------------ 76 · Hemorragia
## O corte abre, o sangue sobe em veias pelo corpo e incha a cada golpe do grupo (`junta`). No fim, ou se o alvo cai, tudo estoura.
class Hemorragia:
	extends Cena
	const CORTA := 0.18
	var alvo: Node2D
	var dura := 8.0
	var guarda := 0.35
	var guardado := 0.0
	var estoura := Callable()
	var _p := Vector2.ZERO
	var _gr := 1.0
	var _fim := -1.0
	var _golpe := -9.0
	var _golpes := 0

	func montar() -> void:
		dur = dura + 2.6
		_gr = Aux.altura(alvo)

	func junta(n: int) -> void:
		if _fim < 0.0:
			guardado += n * guarda
			_golpes += 1
			if t - _golpe > 0.12:
				_golpe = t

	func _exit_tree() -> void:
		if is_instance_valid(alvo) and alvo.has_meta("hemo") and alvo.get_meta("hemo") == self:
			alvo.remove_meta("hemo")

	func quadro() -> void:
		var vivo: bool = is_instance_valid(alvo) and not alvo.dead
		if vivo and _fim < 0.0:
			_p = rel(alvo.global_position)
		var x := _p.x
		var y := _p.y
		var al := 0.23 * _gr
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.35, 0.6)), true)
		if t < CORTA:
			fio(ponta(), Vector2(x, y + al), 0.05, 0.03, 0.0, 2.0, Aju.lim(t, 0.0, CORTA) * 1.02, 1.0)
			return
		if not _marcos.has("corta"):
			_marcos.corta = true
			treme(1.2, 0.2)
			avisa(alvo, 0)
		var u := t - CORTA
		if u < 0.5:
			garra(x, y + al, TOPO, 0.30 * _gr, 0.18 * _gr, -0.7, Aju.lim(u, -0.02, 0.10) * 0.62 + Aju.lim(u, 0.10, 0.5) * 0.38, 1.0 - Aju.lim(u, 0.3, 0.5), 3.0, true)
		respingo(x, y, al, u, 24, 0.9, 3.0)
		if _fim < 0.0 and (t >= dura or not vivo):
			_fim = t
			dur = t + 2.4
			if is_instance_valid(alvo) and alvo.has_meta("hemo") and alvo.get_meta("hemo") == self:
				alvo.remove_meta("hemo")
			treme(3.4, 0.45)
			if estoura.is_valid():
				estoura.call(global_position + Vector2(x, -y) * U, guardado, alvo if vivo else null)
		if _fim < 0.0:
			var ch := Aju.lim(u, 0.0, dura - CORTA)
			var inch := minf(1.0, 0.25 + 0.5 * ch + _golpes * 0.012)
			var bt := pow(0.5 + 0.5 * sin(t * (5.0 + 9.0 * ch)), 3.0)
			var g := exp(-(t - _golpe) * 6.0)
			mancha(x, y - 0.01, 0.26 * _gr * inch, 0.95, 5.0)
			luz(x, y, 0.55, 0.35 * inch + 0.35 * bt * ch + 0.5 * g)
			gotas(x, y + al * 0.9, 5 + int(7 * inch), 0.08 * _gr, 6.0, 1.0, al * 1.1)
			for i in 4:                # veias grossas que saem do chão e se enfiam no corpo
				var an := i * TAU / 4.0 + 0.6
				var pe := Vector2(x + cos(an) * 0.24 * _gr, y + sin(an) * 0.12 * _gr)
				fio(pe, Vector2(x + cos(an) * 0.03, y + al * (0.8 + 0.3 * Aju.h(i, 2.0))), 0.09 * (1.0 if i % 2 == 0 else -1.0), 0.020 + 0.022 * inch * (0.7 + 0.5 * bt), 0.0, i * 4, Aju.lim(u, 0.1 + 0.05 * i, 0.6 + 0.05 * i) * 1.02, 0.95, sin(an) < 0.0)
			for i in 5:                # bolhas de sangue que incham na pele
				var an := i * 1.9 + 0.5
				var tm := (0.020 + 0.034 * inch) * _gr * (0.75 + 0.35 * sin(t * 4.0 + i * 1.7) + 0.4 * g)
				poe(18, y - 0.03, x + cos(an) * 0.075 * _gr, y + al * (0.55 + 0.22 * i), tm, tm, 1.0, i * 4 + 1)
			if g > 0.1:
				respingo(x, y, al, t - _golpe, 5, 0.6, float(_golpes % 30))
			return
		var w := t - _fim
		var f := clampf(0.9 + _golpes * 0.008, 0.9, 1.5) * _gr
		estouro(x, y + al, w, 0.62 * f, 0.75, 5.0, y - 0.10)
		estouro(x - 0.10, y + al + 0.08, w - 0.07, 0.42 * f, 0.65, 9.0, y - 0.11)
		estouro(x + 0.13, y + al - 0.03, w - 0.12, 0.38 * f, 0.6, 14.0, y - 0.12)
		respingo(x, y, al, w, 46, 1.6, 7.0)
		respingo(x, y, al * 1.3, w - 0.08, 22, 1.1, 21.0)
		onda(x, y, w, 2.4 * Q, 1.0, 0.7)
		mancha(x, y, 0.55 * f * Aju.lim(w, 0.0, 0.35), 1.0 - Aju.lim(w, 1.7, 2.4), 8.0)
		if w < 0.25:
			clarao(x, y + al, 0.55 * f, 1.2 * (1.0 - w / 0.25), y - 0.13, 2.0)
		luz(x, y, 1.1, 1.5 * exp(-w * 4.0))
		for i in 12:
			var an := i * TAU / 12.0 + 0.3
			var r := 0.75 * f * (0.5 + 0.6 * Aju.h(i, 3.0))
			mancha(x + cos(an) * r, y + sin(an) * r * 0.5, 0.05 + 0.06 * Aju.h(i, 7.0), Aju.lim(w, 0.25, 0.4) * (1.0 - Aju.lim(w, 1.7, 2.4)), i * 2.0)


static func hemorragia(pai: Node, dono: Node2D, alvo: Node2D, dura: float, acertou := Callable(), estoura := Callable()) -> Cena:
	var c := Hemorragia.new()
	c.alvo = alvo
	c.dura = dura
	c.estoura = estoura
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 80 · Marca Rubra
## Um coração arrancado, coroado de ossos, bate em cima do condenado. Quando ele cai, o coração salta para outro.
## acertou(m, 0) ao cravar no primeiro; (m, 1) a cada salto.
class Marca:
	extends Cena
	const SOBE := 0.55
	const PULA := 0.45
	var alvo: Node2D
	var dura := 14.0
	var alcance := 7.0
	var _de := Vector2.ZERO
	var _troca := 0.0
	var _p := Vector2.ZERO
	var _golpe := -9.0
	var _morre := -1.0
	var _gr := 1.0

	func montar() -> void:
		dur = dura + 1.2
		_gr = Aux.altura(alvo)
		_de = Vector2(0, 0.30)

	func viva() -> bool:
		return _morre < 0.0 and not is_queued_for_deletion()

	func golpe() -> void:
		if t - _golpe > 0.22:
			_golpe = t

	func _solta() -> void:
		if is_instance_valid(alvo) and alvo.has_meta("marca") and alvo.get_meta("marca") == self:
			alvo.remove_meta("marca")

	func _exit_tree() -> void:
		_solta()

	func quadro() -> void:
		var seg := SOBE if not _marcos.has("crava") else PULA
		if _morre < 0.0 and (not is_instance_valid(alvo) or alvo.dead or alvo.is_queued_for_deletion()):
			_solta()
			var aqui := global_position + Vector2(_p.x, -_p.y) * U
			var novo = null
			var bd := alcance
			for m in vivos():
				var d := Rules.gdist(m.global_position, aqui)
				if d < bd and not m.info.get("dummy", false):
					bd = d
					novo = m
			if novo == null or t > dura:
				_morre = t
				dur = t + 1.0
			else:
				_de = _p + Vector2(0, 0.42 * _gr)
				alvo = novo
				_gr = Aux.altura(alvo)
				_troca = t
		if _morre < 0.0 and t > dura:
			_morre = t
			dur = t + 1.0
			_solta()
		if _morre < 0.0:
			_p = rel(alvo.global_position)
		var topo := Vector2(_p.x, _p.y + 0.50 * _gr + 0.012 * sin(t * 2.2))
		if _morre >= 0.0:
			var w := t - _morre
			estouro(topo.x, topo.y, w, 0.30, 0.55, 4.0, TOPO)
			respingo(topo.x, _p.y, topo.y - _p.y, w, 26, 0.9, 5.0)
			if w < 0.2:
				clarao(topo.x, topo.y, 0.24, 1.0 - w / 0.2, TOPO, 1.0)
			return
		var u := t - _troca
		var v := Aju.sv(Aju.lim(u, 0.0, seg))
		var c := _de.lerp(topo, v) + Vector2(0, 0.20 * sin(v * PI))
		var fase := fposmod(t * 1.35, 1.0)
		var g := exp(-(t - _golpe) * 7.0)
		var bate := maxf(exp(-fase * 6.0), g)
		if u < seg:
			for i in 6:
				var v2 := maxf(0.0, v - 0.05 * i)
				var p := _de.lerp(topo, v2) + Vector2(0, 0.20 * sin(v2 * PI))
				poe(18, TOPO, p.x, p.y, 0.022 - 0.002 * i, 0.022 - 0.002 * i, 0.9, i * 4)
		elif not _marcos.has("crava"):
			_marcos.crava = true
			_marcos["d%d" % alvo.get_instance_id()] = true
			treme(1.6, 0.25)
			avisa(alvo, 0)
		elif not _marcos.has("d%d" % alvo.get_instance_id()):
			_marcos["d%d" % alvo.get_instance_id()] = true
			avisa(alvo, 1)
		var k := 0.00190 * (0.55 + 0.45 * v) * (1.0 + 0.10 * bate)
		clarao(c.x, c.y, 0.17 + 0.09 * bate, 0.55 + 0.75 * bate, _p.y - 0.30, 3.0)
		folha("coracao", int(fase * 8.0) % 8, 0, _p.y - 0.32, c.x, c.y, k, 1.0, 0.0, 0.0, 0.0, 0.05 * sin(t * 1.7))
		gotas(c.x, c.y - 0.05, 5, 0.03, 4.0, 1.0, 0.30 * _gr)
		if u >= seg:
			for i in 4:                # veias do coração até a carne
				var an := i * 1.6 + 0.4
				fio(c + Vector2((i - 1.5) * 0.025, -0.05), _p + Vector2(cos(an) * 0.055 * _gr, (0.20 + 0.07 * sin(an)) * _gr), 0.05 * (1.0 if i % 2 == 0 else -1.0), 0.013 + 0.012 * bate, 0.0, i * 5, Aju.lim(u - seg, 0.04 * i, 0.3 + 0.04 * i) * 1.02, 0.95)
			var r := u - seg
			if r < 0.6:
				respingo(_p.x, _p.y, 0.24 * _gr, r, 18, 0.8, 6.0)
			onda(_p.x, _p.y, fase * 0.74 * 1.2, 0.42 * _gr, 1.0, 0.8)
			luz(_p.x, _p.y, 0.6, 0.35 + 0.65 * bate)
			mancha(_p.x, _p.y, 0.15 * _gr * Aju.lim(r, 0.0, 1.5), 0.9, 3.0)
			if g > 0.3:
				clarao(_p.x, _p.y + 0.22 * _gr, 0.20 * _gr, 0.8 * g, _p.y - 0.06, 7.0)


static func marca(pai: Node, dono: Node2D, alvo: Node2D, dura: float, alcance: float, acertou := Callable()) -> Cena:
	var c := Marca.new()
	c.alvo = alvo
	c.dura = dura
	c.alcance = alcance
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 84 · Muralha de Ossos
## Uma espinha dorsal gigante rasga o chão e roda em volta do grupo. acertou(null, volta) a cada batida; `golpe` = barrou um golpe.
class Muralha:
	extends Cena
	const SOBE := 0.7
	const N := 20
	var raio := 2.4
	var dura := 10.0
	var cada := 0.5
	var _bate := SOBE
	var _barra := []               # [ângulo, instante]

	func montar() -> void:
		dur = dura + 1.4

	func golpe(de: Vector2) -> void:
		var d := rel(de)
		if _barra.size() < 5:
			_barra.append([atan2(d.y * 2.0, d.x), t])

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		global_position = dono.global_position
		var R := raio * Q
		if t >= _bate and t < dura:
			_bate += cada
			if acertou.is_valid():
				acertou.call(null, 0)
		var cai := Aju.lim(t, dura, dura + 0.35)
		if t > SOBE * 0.4 and not _marcos.has("sobe"):
			_marcos.sobe = true
			treme(2.6, 0.5)
		var k := R * TAU * U / N / 83.0 * 1.22 / U
		for i in N:
			var g := i * TAU / N + t * 1.25
			var nasce := Aju.lim(t, 0.02 * i, 0.02 * i + 0.35)
			if nasce <= 0.0:
				continue
			var x := cos(g) * R
			var y := sin(g) * R * 0.5
			var salto := sin(nasce * PI) * 0.12
			var alto := (0.075 + 0.018 * sin(t * 3.0 + i * 1.3)) * nasce * (1.0 - cai) + salto - 0.05 * (1.0 - nasce)
			if cai >= 1.0:
				continue
			var lin := 1 if i % 4 == 0 else 0
			folha("vertebra", lado16(g + PI / 2.0), lin, y - 0.02, x, y + alto, k * (0.5 + 0.5 * nasce), 1.0, cai, i, 0.5 * (1.0 - nasce))
			poe(3, PISO, x, y - 0.01, 0.12, 0.05, 0.42 * nasce * (1.0 - cai), i)
			if i % 4 == 0:
				negras(x, y + alto + 0.05, 0.62, 0.75 * nasce * (1.0 - cai), i, 3)
				luz(x, y, -0.45, 0.45 * nasce * (1.0 - cai))
			if t < 1.0:
				terra(x, y, t - 0.02 * i, 4, 0.7, i * 3)
				poeira(x, y, t - 0.02 * i, 3, 0.10, i, 0.6)
			elif t < dura and i % 3 == 0:      # a espinha raspa o chão
				var w := fposmod(t * 2.6 + i * 0.37, 1.0)
				poeira(x, y, w * 0.9, 2, 0.07, i + floorf(t * 2.6), 0.35)
			if t > dura:
				ossada(x, y, 0.08, t - dura - 0.05 * (i % 3), 2, 0.7, i * 5, 0.0008, i % 4 == 0)
		for b in _barra.duplicate():
			var w: float = t - b[1]
			if w > 0.4:
				_barra.erase(b)
				continue
			var x: float = cos(b[0]) * R
			var y: float = sin(b[0]) * R * 0.5
			clarao(x, y + 0.12, 0.17, 1.0 - w / 0.4, y - 0.04, 2.0, true)
			ossada(x, y, 0.14, w, 4, 0.7, 3.0, 0.0006, false)


static func muralha(pai: Node, dono: Node2D, raio: float, dura: float, cada: float, acertou := Callable()) -> Cena:
	var c := Muralha.new()
	c.raio = raio
	c.dura = dura
	c.cada = cada
	return Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 88 · Maré Rubra
## O sangue do chão se ergue numa onda redonda que varre tudo. acertou(m, 0) quando a crista passa por cada um; `cura` devolve a vida ao grupo.
class Mare:
	extends Cena
	const SAI := 0.45
	const VARRE := 1.35
	const N := 26
	var raio := 8.0
	var cura := Callable()
	var _ja := {}

	func montar() -> void:
		dur = SAI + VARRE + 1.6

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, SAI, SAI + 0.3)), true)
		var pr := Aju.lim(t, 0.0, SAI)
		mancha(0, 0, 0.55 * pr, 1.0 - Aju.lim(t, dur - 1.0, dur), 4.0)
		if t < SAI:
			for i in 14:               # o sangue corre do chão para os pés dele
				var an := Aju.h(i, 2.0) * TAU
				var r := (1.0 - pr) * (0.5 + 0.8 * Aju.h(i, 5.0))
				poe(18, PISO, cos(an) * r, sin(an) * r * 0.5, 0.030, 0.014, pr, i * 2)
			luz(0, 0, 0.9, 0.9 * pr)
			return
		if not _marcos.has("sai"):
			_marcos.sai = true
			treme(4.0, 0.9)
		var u := (t - SAI) / VARRE
		var e := 1.0 - pow(1.0 - minf(u, 1.0), 1.6)
		var R := lerpf(0.10, raio * Q, e)
		var fim := Aju.lim(u, 0.86, 1.08)
		if u < 1.08:
			for m in vivos():
				if not _ja.has(m) and rel(m.global_position).length() < raio * Q * 1.05:
					var d := rel(m.global_position)
					if Vector2(d.x, d.y * 2.0).length() <= R + 0.05:
						_ja[m] = t
						avisa(m, 0)
			var k := clampf(R * TAU / N / 188.0 * 1.55, 0.0011, 0.0058)
			for i in N:
				var g := i * TAU / N + 0.11
				var x := cos(g) * R
				var y := sin(g) * R * 0.5
				folha("mare", (int(t * 13.0) + i) % 4, lado16(g), y, x, y, k, 1.0 - fim, 0.0, i)
				if i % 2 == 0:
					respingo(x, y, 0.10, fposmod(t * 1.7 + i * 0.21, 0.8), 3, 0.7, i + floorf(t * 1.7 + i * 0.21), Vector2(cos(g), sin(g) * 0.5) * 0.7)
				if i % 5 == 0:
					luz(x, y, 0.7, 0.35 * (1.0 - fim))
			for i in 2:
				onda(0, 0, 0.5 * u + 0.12 * i, R * 1.15, 0.25, 0.95)
		for i in 26:                   # poças que ficam para trás
			var an := Aju.h(i, 1.0) * TAU
			var r := raio * Q * sqrt(Aju.h(i, 6.0))
			if r < R:
				mancha(cos(an) * r, sin(an) * r * 0.5, 0.07 + 0.13 * Aju.h(i, 9.0), 0.95 * (1.0 - Aju.lim(t, dur - 1.0 - 0.4 * Aju.h(i, 3.0), dur)), i * 1.7)
		var i := 0
		for m in _ja:                  # cada um que a onda cobriu devolve sangue ao jogador
			i += 1
			if i > 12 or not is_instance_valid(m):
				continue
			var w: float = t - _ja[m]
			var p := rel(m.global_position)
			respingo(p.x, p.y, 0.25, w, 12, 1.0, i)
			gotas_ate(p + Vector2(0, 0.2), peito(), w - 0.35, 5, i)
		if u >= 1.0 and not _marcos.has("cura"):
			_marcos.cura = true
			if cura.is_valid():
				cura.call()
		if u >= 1.0:
			var w := (u - 1.0) * VARRE
			var o := peito()
			clarao(o.x, o.y, 0.30, 0.9 * (1.0 - Aju.lim(w, 0.0, 0.6)), -0.05, 3.0)
			luz(0, 0, 0.9, 1.0 - Aju.lim(w, 0.0, 0.9))


static func mare(pai: Node, dono: Node2D, raio: float, acertou := Callable(), cura := Callable()) -> void:
	var c := Mare.new()
	c.raio = raio
	c.cura = cura
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 92 · Olho do Vazio
## O céu rasga, um olho colossal se abre e o olhar dele queima os inimigos, passando de um para o outro. queima(onde) a cada batida.
class Olho:
	extends Cena
	const ABRE := 1.05
	const ALTO := 1.38
	var raio := 5.0
	var dura := 6.0
	var cada := 0.25
	var queima := Callable()
	var _mira := Vector2.ZERO
	var _alvo = null
	var _vistos := {}
	var _troca := 0.0
	var _bate := 0.0
	var _marcas: Array = []        # [lugar, instante]

	func montar() -> void:
		dur = ABRE + dura + 1.0
		_mira = Vector2(0, 0)

	func _procura(delta: float) -> void:
		_troca -= delta
		if _troca <= 0.0 or not is_instance_valid(_alvo) or _alvo.dead:
			var antes = _alvo if is_instance_valid(_alvo) else null
			_troca = 0.9
			_alvo = null
			var bd := 1.0e9
			for m in vivos():
				var p := rel(m.global_position)
				if Rules.gdist(m.global_position, global_position) > raio + 2.0 or m == antes:
					continue
				var d := p.distance_to(_mira) + 9.0 * float(_vistos.get(m.get_instance_id(), 0))      # primeiro quem ele ainda não olhou
				if d < bd:
					bd = d
					_alvo = m
			if _alvo == null and antes != null and not antes.dead:
				_alvo = antes
			if _alvo != null:
				_vistos[_alvo.get_instance_id()] = int(_vistos.get(_alvo.get_instance_id(), 0)) + 1
		if is_instance_valid(_alvo):
			_mira = _mira.move_toward(rel(_alvo.global_position), delta * 3.4)

	func quadro() -> void:
		var fe := Aju.lim(t, ABRE + dura, ABRE + dura + 0.55)
		var ch := Aju.lim(t, 0.0, 0.7)
		var o := Vector2(0.0, ALTO + 0.02 * sin(t * 1.3))
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, ABRE, ABRE + 0.3)))
		for i in 5:                    # o céu apodrece em volta do olho
			var g := i * TAU / 5.0 + t * 0.12
			poe(34, TOPO + 0.02, o.x + cos(g) * 0.34, o.y + sin(g) * 0.17, 0.80 * ch, 0.50 * ch, 0.95 * ch * (1.0 - fe), i * 5 + 1)
		clarao(o.x, o.y, 0.95, 0.35 * ch * (1.0 - fe), TOPO, 2.0)
		if ch >= 1.0 or t > 0.35:
			var ab := Aju.lim(t, 0.55, ABRE) * (1.0 - fe)
			var pisca := t > ABRE and fposmod(t, 2.7) < 0.14
			var col := 0
			var lin := 0
			if ab < 1.0 or pisca:
				col = clampi(int(ab * 7.0), 0, 7) if not pisca else 3
			else:
				lin = 1
				col = posmod(roundi(atan2(-(_mira.y - o.y + ALTO) * 2.0, _mira.x - o.x) / (PI / 4.0)), 8)
				if _mira.length() < 0.25:
					col = 2
			folha("olho", col, lin, TOPO, o.x, o.y, 0.0040 * (0.6 + 0.4 * Aju.lim(t, 0.35, 0.8)), Aju.lim(t, 0.35, 0.65) * (1.0 - Aju.lim(fe, 0.6, 1.0)), 0.0, 3.0)
		if t < ABRE:
			return
		if not _marcos.has("abre"):
			_marcos.abre = true
			treme(3.0, 0.5)
		if t < ABRE + dura:
			_procura(get_process_delta_time())
			if t >= ABRE + _bate:
				_bate += cada
				if queima.is_valid():
					queima.call(global_position + Vector2(_mira.x, -_mira.y) * U)
				_marcas.append([_mira, t])
				if _marcas.size() > 26:
					_marcas.pop_front()
			var li := Aju.lim(t, ABRE, ABRE + 0.12)
			var de := o + Vector2(clampf(_mira.x, -1.0, 1.0) * 0.09, -0.02)
			var meio := (de + _mira) * 0.5
			var d := de - _mira
			poe(32, TOPO + 0.01, meio.x, meio.y, 0.115 * li, d.length() * 0.5 * 1.03, 1.0, 3.0, 0.0, 0.0, d.angle() - PI / 2.0)
			clarao(de.x, de.y, 0.24, 0.9 * li, TOPO - 0.01, 5.0)
			clarao(_mira.x, _mira.y + 0.05, 0.30 + 0.04 * sin(t * 40.0), 1.15 * li, TOPO, 8.0)
			luz(_mira.x, _mira.y, 1.25, 1.3 * li)
			brasas(_mira.x, _mira.y, 14, 0.20, 3.0, 1.0, 0.55)
			for i in 6:
				var g := i * TAU / 6.0 + t * 2.0
				poe(5, _mira.y - 0.02 - sin(g) * 0.03, _mira.x + cos(g) * 0.13, _mira.y + sin(g) * 0.065 + 0.07, 0.075, 0.11, 0.85 * li, i * 4)
			terra(_mira.x, _mira.y, fposmod(t * 2.2, 1.0), 6, 0.9, floorf(t * 2.2))
			fumo(_mira.x, _mira.y, 5, 0.30, 7.0, 0.55, 0.9)
		for m in _marcas:              # o chão fica rachado e em brasa por onde o olhar passou
			var w: float = t - m[1]
			poe(37, PISO, m[0].x, m[0].y, 0.21, 0.105, 1.0 - Aju.lim(w, 1.4, 2.4), float(m[1]) * 3.0, Aju.lim(w, 0.2, 1.8), 1.0)


static func olho(pai: Node, dono: Node2D, centro: Vector2, raio: float, dura: float, cada: float, queima := Callable()) -> void:
	var c := Olho.new()
	c.raio = raio
	c.dura = dura
	c.cada = cada
	c.queima = queima
	Aux.nasce(pai, c, centro, dono)


# ------------------------------------------------------------ 96 · Fome das Trevas
## A escuridão abre a boca debaixo do grupo. Cada alma engolida (`devora`) faz as invocações crescerem.
class Fome:
	extends Cena
	const TAM := 0.035
	const VOO := 0.65
	var dura := 30.0
	var quem := Callable()
	var _n := 0
	var _almas: Array = []         # [de onde, instante]
	var _l: Array = []
	var _base := {}                # invocação -> tamanho normal
	var _ver := 0.0
	var _cresce := 0.0
	var _pulso := -9.0

	func montar() -> void:
		dur = dura + 0.9

	func devora(onde: Vector2, n: int, falta: float) -> void:
		_n = n
		if _almas.size() < 12:
			_almas.append([onde, t])
		dura = maxf(dura, t + falta)
		dur = dura + 0.9
		_pulso = t + VOO

	func _exit_tree() -> void:
		for a in _base:
			if is_instance_valid(a) and a.get("visual") != null:
				a.visual.scale = _base[a]

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		global_position = dono.global_position
		var on := Aju.lim(t, 0.0, 0.6) * (1.0 - Aju.lim(t, dura, dura + 0.8))
		if t < 1.3:
			var w := t / 1.3
			poe(33, PISO, 0, 0, 1.5 * sqrt(w), 0.75 * sqrt(w), 1.0 - Aju.lim(w, 0.6, 1.0), 2.0, 0.0, -1.0)
			for i in 10:
				var an := i * TAU / 10.0 + w * 3.0
				var r := 1.1 * (1.0 - w)
				negras(cos(an) * r, sin(an) * r * 0.5, 0.9, sin(w * PI), i, 3)
			if not _marcos.has("abre"):
				_marcos.abre = true
				treme(2.2, 0.6)
		_cresce = move_toward(_cresce, float(_n) if t < dura else 0.0, get_process_delta_time() * 4.0)
		var pu := exp(-maxf(0.0, t - _pulso) * 4.0) if t >= _pulso else 0.0
		var f := 0.35 + 0.065 * _cresce
		poe(33, PISO, 0, 0, 0.36 + 0.02 * _cresce, 0.18 + 0.01 * _cresce, 0.85 * on, 5.0, 0.0, -1.0)
		luz(0, 0, -0.6, (0.35 + 0.5 * pu) * on)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.35
			_l = quem.call() if quem.is_valid() else []
		var i := 0
		for a in _l:
			if not is_instance_valid(a) or a.dead or a.get("visual") == null:
				continue
			if not _base.has(a):
				_base[a] = a.visual.scale
			a.visual.scale = _base[a] * (1.0 + TAM * _cresce * forca + 0.05 * pu)
			i += 1
			var p := rel(a.global_position)
			if i > 14 or p.length() > 3.4:
				continue
			var tm: float = (0.22 + 0.016 * _cresce) * clampf(a.visual.scale.x, 0.8, 2.0)
			poe(33, PISO, p.x, p.y, tm, tm * 0.5, on * f * 1.4, i * 3, 0.0, -1.0)
			negras(p.x, p.y + 0.02, 0.75 + 0.06 * _cresce, on * f, i, 3 if _cresce < 5.0 else 5)
			if pu > 0.05:
				clarao(p.x, p.y + 0.22, 0.24, 0.8 * pu, p.y - 0.05, i, true)
				luz(p.x, p.y, -0.6, pu)
		for al in _almas.duplicate():  # a alma sai do corpo gritando e se despedaça entre as invocações
			var w: float = t - al[1]
			if w > VOO + 0.1:
				_almas.erase(al)
				continue
			var de := rel(al[0]) + Vector2(0, 0.12)
			var v := pow(Aju.lim(w, 0.0, VOO), 1.6)
			var p := de.lerp(Vector2(0, 0.20), v) + Vector2(0.05 * sin(w * 14.0), 0.24 * sin(v * PI))
			osso(0, 8.0 + w * 9.0, p.x, p.y, TOPO, 0.0011, 1.0 - Aju.lim(v, 0.85, 1.0), 0.15 + 0.4 * v, 3.0, 1.5)
			for j in 5:
				var v2 := maxf(0.0, v - 0.05 * j)
				var p2 := de.lerp(Vector2(0, 0.20), v2) + Vector2(0.05 * sin((w - 0.03 * j) * 14.0), 0.24 * sin(v2 * PI))
				poe(16, TOPO + 0.01, p2.x, p2.y + 0.02, 0.055 - 0.006 * j, 0.085 - 0.009 * j, 0.95 - 0.15 * j, j * 4 + al[1])
			clarao(p.x, p.y, 0.13, 0.7, TOPO + 0.01, 2.0, true)


static func fome(pai: Node, dono: Node2D, dura: float, quem: Callable) -> Cena:
	var c := Fome.new()
	c.dura = dura
	c.quem = quem
	return Aux.nasce(pai, c, dono.global_position, dono)
