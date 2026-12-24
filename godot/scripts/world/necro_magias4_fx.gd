extends RefCounted
## Magias do Necromancer dos níveis 100 a 120: Toque da Decomposição, Cemitério, Banquete Carmesim, Ceifa Rubra, Procissão dos Mortos e
## Noite Eterna. Só desenho, com as medidas e os avisos de necro_magias_fx.gd; as regras ficam em game/necro_golpes4.gd.
## Lápides, bocarra, foice e carruagem são 3D renderizado (ferramentas/sprites3d/necro_pecas2.py). Sem class_name: use preload.

const Fx3 := preload("res://scripts/world/necro_magias3_fx.gd")
const Base := Fx3.Base
const Aju := Base.Aju
const Aux := Base.Aux
const Cova := Base.Cova
const U := Base.U
const TOPO := Base.TOPO
const PISO := Base.PISO
const Q := Fx3.Q
const CEU := preload("res://shaders/noite_eterna.gdshader")
const ESQUELETO := "res://assets/monstros/esqueleto_guerreiro/sprites.json"


class Cena:
	extends Fx3.Cena
	var _mortos: Array = []        # esqueletos desenhados, reaproveitados

	## Esqueleto número i em p (unidades), na animação an, quadro f, direção d (0 a 7). alto = quanto já saiu da terra.
	func esqueleto(i: int, p: Vector2, an: String, f: float, d: int, a := 1.0, alto := 1.0, k := 1.0) -> void:
		var item: EquipmentItem = Actor.sprite_body(ESQUELETO)
		if item == null:
			return
		while _mortos.size() <= i:
			var n := AnimatedSprite2D.new()
			n.sprite_frames = item.sprite_frames
			n.offset = item.anchor
			add_child(n)
			_mortos.append(n)
		var s: AnimatedSprite2D = _mortos[i]
		var nome := "%s_%s" % [an, Iso.DIRS[posmod(d, 8)]]
		if not s.sprite_frames.has_animation(nome):
			return
		s.visible = true
		s.animation = nome
		s.frame = clampi(int(f), 0, s.sprite_frames.get_frame_count(nome) - 1) if an == "punch" else posmod(int(f), s.sprite_frames.get_frame_count(nome))
		s.position = Vector2(p.x, -p.y) * U
		s.scale = Vector2(1.0, alto) * item.sprite_scale * k
		s.modulate = Color(0.92, 0.84, 1.0, a * forca)
		Cova.Aj.recorte(s)

	## Desenha depois do pós-processamento, que está na mesma camada 1 e cobriria o céu (a ordem entre os dois sairia por sorte).
	func por_cima(c: CanvasLayer) -> void:
		RenderingServer.viewport_set_canvas_stacking(get_viewport().get_viewport_rid(), c.get_canvas(), c.layer, 1000)

	func _passo() -> void:
		for s in _mortos:
			s.visible = false
		super()

	## Vetor de uma direção do jogo (0 a 7) no chão, em unidades, para um passo de um quadrado.
	static func passo_de(d: int) -> Vector2:
		var a := d * PI / 4.0
		return Vector2(cos(a), -sin(a) * 0.5) * Q

	## Direção do jogo mais próxima de um deslocamento em unidades.
	static func rumo(v: Vector2) -> int:
		return posmod(roundi(atan2(-v.y * 2.0, v.x) / (PI / 4.0)), 8)


# ------------------------------------------------------------ 100 · Toque da Decomposição
## A carne incha, escurece e se abre. acertou(m, 0) a cada mordida da podridão; `pega(m)` quando ela passa para outro.
class Podridao:
	extends Cena
	const CHEGA := 0.35
	const MAX := 8
	var alvo: Node2D
	var dura := 10.0
	var pega := Callable()
	var _l := {}                   # monstro -> instante em que apodreceu
	var _bate := CHEGA
	var _vapor: Array = []         # [lugar, instante, tamanho]: o que sobra de quem caiu

	func montar() -> void:
		dur = dura + 1.6

	func tem(m) -> bool:
		return _l.has(m)

	func _entra(m) -> void:
		if _l.has(m) or _l.size() >= MAX or t > dura:
			return
		_l[m] = t
		if pega.is_valid():
			pega.call(m)

	func quadro() -> void:
		var pr := Aju.lim(t, 0.0, CHEGA)
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.35, 0.6)))
		if t < CHEGA + 0.15 and is_instance_valid(alvo):
			var a := ponta()
			var b := rel(alvo.global_position) + Vector2(0, 0.22)
			fio(a, b, 0.06, 0.045, 1.0, 3.0, pr * 1.02 + Aju.lim(t, CHEGA, CHEGA + 0.15), 1.0)
			for j in 9:                # moscas que vão na frente do toque
				var v := Aju.sv(clampf(pr * 1.3 - 0.04 * j, 0.0, 1.0))
				var p := a.lerp(b, v) + Vector2(sin(t * 30.0 + j * 2.0), cos(t * 26.0 + j)) * 0.03
				folha("praga", int(t * 34.0 + j) % 4, dir_de(b - a) + 8, TOPO, p.x, p.y, 0.0013, 1.0)
				poe(36, TOPO + 0.01, p.x, p.y, 0.05, 0.04, 0.6, j * 3, v * 0.4)
		if t < CHEGA:
			return
		if _l.is_empty() and not _marcos.has("toca"):
			_marcos.toca = true
			treme(1.6, 0.25)
			if is_instance_valid(alvo) and not alvo.dead:
				_entra(alvo)
		if t >= _bate and t < dura:
			_bate += 1.0
			for m in _l.keys():
				if is_instance_valid(m) and not m.dead:
					avisa(m, 0)
			for m in _l.keys():        # a podridão salta para quem estiver encostado
				if _l.size() >= MAX or not is_instance_valid(m) or t - _l[m] < 0.9:
					continue
				for o in vivos():
					if not _l.has(o) and Rules.gdist(o.global_position, m.global_position) <= 2.2:
						_vapor.append([rel(m.global_position).lerp(rel(o.global_position), 0.5), t, 0.8])
						_entra(o)
						break
		var some := 1.0 - Aju.lim(t, dura, dura + 0.8)
		var i := 0
		for m in _l.keys():
			i += 1
			if not is_instance_valid(m) or m.dead:
				if is_instance_valid(m):
					_vapor.append([rel(m.global_position), t, 1.6])
				_l.erase(m)
				continue
			var u: float = t - _l[m]
			var p := rel(m.global_position)
			var gr := Aux.altura(m)
			var al := 0.23 * gr
			var on := Aju.lim(u, 0.0, 0.6) * some
			var pu := exp(-fposmod(t - CHEGA, 1.0) * 5.0)
			mancha(p.x, p.y, (0.10 + 0.13 * Aju.lim(u, 0.0, 4.0)) * gr, 0.85 * on, i * 3.0)
			poe(36, PISO, p.x, p.y, 0.42 * gr * on, 0.21 * gr * on, 0.75 * on, i * 5)
			for j in 4:                # vapor verde-negro que sobe do corpo
				var w := fposmod(t * 0.5 + j * 0.25 + i * 0.13, 1.0)
				poe(36, p.y - 0.05 + 0.10 * (j % 2), p.x + (Aju.h(j, i) - 0.5) * 0.16 * gr, p.y + al * 0.6 + 0.30 * w * gr, (0.10 + 0.09 * w) * gr, (0.09 + 0.08 * w) * gr, sin(w * PI) * 0.75 * on, j * 7 + i, w * 0.7)
			for j in 6:                # pústulas que incham e estouram
				var w := fposmod(t * 1.1 + Aju.h(j, i + 2.0), 1.0)
				var an := j * 1.9 + i
				var tm := (0.012 + 0.024 * w) * gr * on
				var x := p.x + cos(an) * 0.07 * gr
				var y := p.y + al * (0.45 + 0.24 * j)
				if w < 0.86:
					poe(18, p.y - 0.04, x, y, tm, tm, 1.0, j * 5 + 1)
				else:
					respingo(x, p.y, y - p.y, (w - 0.86) * 1.0, 3, 0.4, j * 3.0)
			gotas(p.x, p.y + al, 5, 0.06 * gr, 6.0 + i, on, al * 1.1)
			for j in 9:                # moscas em volta
				var g := t * (3.0 + 2.0 * Aju.h(j, i)) * (1.0 if j % 2 == 0 else -1.0) + j * 2.4
				var r := (0.10 + 0.09 * Aju.h(j, i + 4.0)) * gr
				var y := p.y + sin(g) * r * 0.5
				folha("praga", int(t * 34.0 + j) % 4, posmod(roundi(-(g + PI * 0.5 * (1.0 if j % 2 == 0 else -1.0)) / (PI / 4.0)), 8) + 8, y, p.x + cos(g) * r, y + al * (0.5 + 0.9 * Aju.h(j, 9.0)), 0.00125, on)
			if pu > 0.2:
				luz(p.x, p.y, 0.4, 0.35 * pu * on)
		for v in _vapor.duplicate():
			var w: float = (t - v[1]) / 1.1
			if w > 1.0:
				_vapor.erase(v)
				continue
			for j in 5:
				var an: float = j * TAU / 5.0 + v[1]
				poe(36, v[0].y - 0.06, v[0].x + cos(an) * 0.20 * w * v[2], v[0].y + 0.10 + sin(an) * 0.10 * w * v[2] + 0.10 * w, 0.17 * v[2] * (0.4 + w), 0.14 * v[2] * (0.4 + w), 1.0 - w, j * 4, w * 0.6)
			respingo(v[0].x, v[0].y, 0.15, t - v[1], 12, 0.7 * v[2], v[1])


static func podridao(pai: Node, dono: Node2D, alvo: Node2D, dura: float, acertou := Callable(), pega := Callable()) -> Cena:
	var c := Podridao.new()
	c.alvo = alvo
	c.dura = dura
	c.pega = pega
	return Aux.nasce(pai, c, alvo.global_position, dono, acertou)


# ------------------------------------------------------------ 104 · Cemitério
## Seis lápides rasgam o chão e cospem esqueletos, que correm até um inimigo, golpeiam e se desmontam. acertou(m, 0) em cada golpe.
class Cemiterio:
	extends Cena
	const N := 6
	const CADA := 0.21
	const CORRE := 6.2             # quadrados por segundo
	const MAX := 14
	var raio := 3.5
	var dura := 12.0
	var _solta := 0.9
	var _n := 0
	var _e: Array = []             # {i, p, alvo, t0, bate (instante do golpe, -1), feito, d}
	var _livres: Array = range(MAX)
	var _restos: Array = []        # [lugar, instante, semente]

	func montar() -> void:
		dur = dura + 2.2

	func lugar(i: int) -> Vector2:
		var a := i * TAU / N + 0.35
		var r := raio * Q * (0.62 + 0.38 * Aju.h(i, 3.0))
		return Vector2(cos(a) * r, sin(a) * r * 0.5)

	func _procura(p: Vector2):
		var l := vivos().filter(func(m): return Rules.gdist(m.global_position, global_position) <= raio + 3.0)
		if l.is_empty():
			return null
		l.sort_custom(func(a, b): return rel(a.global_position).distance_squared_to(p) < rel(b.global_position).distance_squared_to(p))
		return l[_n % mini(3, l.size())]

	func quadro() -> void:
		var delta := get_process_delta_time()
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.6, 0.9)))
		var fe := Aju.lim(t, dura, dura + 1.2)
		var R := raio * Q
		poe(34, PISO, 0, 0, R * 1.35, R * 0.68, 0.75 * Aju.lim(t, 0.0, 0.8) * (1.0 - fe), 4.0)
		fumo(0, 0, 9, R * 0.7, 3.0, 0.40 * Aju.lim(t, 0.3, 1.2) * (1.0 - fe), -0.6)
		for i in N:
			var p := lugar(i)
			var te := 0.10 + 0.09 * i
			var u := t - te
			if u < 0.0:
				continue
			var ergue := 1.0 - pow(1.0 - Aju.lim(u, 0.0, 0.32), 3.0)
			if not _marcos.has(i):
				_marcos[i] = true
				treme(1.8, 0.2)
			poe(37, PISO, p.x, p.y - 0.01, 0.20 * ergue, 0.10 * ergue, 1.0 - fe, i * 3, 0.15 + 0.2 * sin(t * 2.0 + i), -1.0)
			folha("lapide", i, 0, p.y, p.x, p.y - 0.30 * (1.0 - ergue) - 0.34 * fe, 0.0024, Aju.lim(u, 0.0, 0.1) * (1.0 - Aju.lim(fe, 0.6, 1.0)), Aju.lim(fe, 0.2, 1.0), i, 0.0, 0.03 * sin(u * 40.0) * (1.0 - Aju.lim(u, 0.0, 0.5)))
			terra(p.x, p.y, u, 12, 1.1, i * 3)
			poeira(p.x, p.y, u, 7, 0.20, i, 0.8)
			poeira(p.x, p.y, t - dura - 0.1 * i, 6, 0.18, i, 0.7)
			luz(p.x, p.y, -0.5, (0.35 + 0.15 * sin(t * 3.0 + i)) * ergue * (1.0 - fe))
			negras(p.x, p.y - 0.02, 0.45, 0.5 * ergue * (1.0 - fe), i, 2)
		if t >= _solta and t < dura and not _livres.is_empty():
			var p := lugar(_n % N) + Vector2(0, -0.05)
			var alvo = _procura(p)
			_solta = t + CADA
			if alvo != null:
				_e.append({"i": _livres.pop_back(), "p": p, "alvo": alvo, "t0": t, "bate": -1.0, "feito": false, "d": rumo(rel(alvo.global_position) - p)})
				_n += 1
		for e in _e.duplicate():
			var u: float = t - e.t0
			var p: Vector2 = e.p
			if u < 0.34:               # sai da cova
				esqueleto(e.i, p, "idle", 0, e.d, 1.0, maxf(0.05, Aju.sv(u / 0.34)))
				terra(p.x, p.y, u, 5, 0.8, e.t0)
				poeira(p.x, p.y, u, 3, 0.10, e.t0, 0.7)
				continue
			if e.bate < 0.0:
				if not is_instance_valid(e.alvo) or e.alvo.dead:
					e.alvo = _procura(p)
				if e.alvo == null or u > 3.2 or t > dura + 0.6:
					_desmonta(e)
					continue
				var v: Vector2 = rel(e.alvo.global_position) - p
				var g := Vector2(v.x, v.y * 2.0)
				e.d = rumo(v)
				if g.length() <= 0.62 * Q + 0.10 * Aux.altura(e.alvo):
					e.bate = t
				else:
					g = g.normalized() * minf(g.length(), CORRE * Q * delta)
					e.p = p + Vector2(g.x, g.y * 0.5)
				esqueleto(e.i, e.p, "walk", u * 15.0, e.d)
				continue
			var w: float = t - e.bate
			esqueleto(e.i, p, "punch", w / 0.36 * 7.0, e.d)
			if w >= 0.2 and not e.feito:
				e.feito = true
				if is_instance_valid(e.alvo) and not e.alvo.dead:
					avisa(e.alvo, 0)
					var q := rel(e.alvo.global_position)
					garra(q.x, q.y + 0.22, q.y - 0.05, 0.15, 0.10, 0.6 if _n % 2 == 0 else -0.7, 0.7, 0.9, _n)
					respingo(q.x, q.y, 0.2, 0.02, 6, 0.6, _n)
			if w >= 0.40:
				_desmonta(e)
		for r in _restos.duplicate():
			var w: float = t - r[1]
			if w > 1.9:
				_restos.erase(r)
				continue
			ossada(r[0].x, r[0].y, 0.20, w * 1.1, 7, 0.55, r[2], 0.0008)
			poeira(r[0].x, r[0].y, w, 3, 0.10, r[2], 0.5)

	func _desmonta(e: Dictionary) -> void:
		_restos.append([e.p, t, float(_n % 40)])
		_livres.append(e.i)
		_e.erase(e)


static func cemiterio(pai: Node, dono: Node2D, centro: Vector2, raio: float, dura: float, acertou := Callable()) -> void:
	var c := Cemiterio.new()
	c.raio = raio
	c.dura = dura
	Aux.nasce(pai, c, centro, dono, acertou)


# ------------------------------------------------------------ 108 · Banquete Carmesim
## Bocarras se abrem debaixo dos corpos, engolem, mastigam e o sangue volta para o grupo. `cura` quando a primeira fecha.
class Banquete:
	extends Cena
	const ENGOLE := 0.42
	const FECHA := 0.72
	var corpos: Array = []         # [lugar no mundo, folha .json, direção, tamanho]
	var dura := 12.0
	var quem := Callable()
	var cura := Callable()
	var _c: Array = []             # [lugar, desenho, instante, tamanho, escala]
	var _l: Array = []
	var _ver := 0.0

	func montar() -> void:
		for i in corpos.size():
			var c: Array = corpos[i]
			var item: EquipmentItem = Actor.sprite_body(str(c[1])) if str(c[1]) != "" else null
			var s: AnimatedSprite2D = null
			var pe := rel(c[0])
			if item != null and item.sprite_frames.has_animation("death_" + str(c[2])):
				var info := Cova.Aj.corpo_caido(str(c[1]), str(c[2]))
				var esc: float = item.sprite_scale * float(c[3])
				s = AnimatedSprite2D.new()
				s.sprite_frames = item.sprite_frames
				s.offset = item.anchor - Vector2(info[0], info[1])
				s.animation = "death_" + str(c[2])
				s.frame = s.sprite_frames.get_frame_count(s.animation) - 1
				add_child(s)
				Cova.Aj.recorte(s)
				pe += Vector2(info[0], -info[1]) * esc / U
				_c.append([pe, s, 0.16 * i, clampf(float(c[3]), 0.8, 1.7), esc])
			else:
				_c.append([pe, null, 0.16 * i, clampf(float(c[3]), 0.8, 1.7), 1.0])
		dur = dura

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.35
			_l = quem.call() if quem.is_valid() else []
		var meu := rel(dono.global_position)
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 1.0, 1.4)), true)
		for i in _c.size():
			var p: Vector2 = _c[i][0]
			var s: AnimatedSprite2D = _c[i][1]
			var gr: float = _c[i][3]
			var u: float = t - _c[i][2]
			if u < 0.0 or u > 3.4:
				if s != null:
					s.visible = u < 0.0
					s.position = Vector2(p.x, -p.y) * U
					s.scale = Vector2.ONE * _c[i][4]
				continue
			var some := 1.0 - Aju.lim(u, 1.45, 1.75)
			var ab := Aju.lim(u, 0.0, 0.26)
			if u > ENGOLE:
				ab = 1.0 - Aju.lim(u, ENGOLE + 0.14, FECHA)
			if u > FECHA:              # mastiga
				ab = 0.30 * absf(sin((u - FECHA) * 13.0)) * (1.0 - Aju.lim(u, 1.2, 1.4))
			var tm := 0.0033 * gr * Aju.lim(u, 0.0, 0.12)
			folha("boca", clampi(int(ab * 7.99), 0, 7), 0, p.y + 0.10 if u < ENGOLE + 0.16 else p.y - 0.12, p.x, p.y - 0.03, tm, some, 1.0 - some, i)
			luz(p.x, p.y, 0.7, 0.8 * ab * some + 0.3 * some)
			mancha(p.x, p.y, 0.30 * gr * Aju.lim(u, 0.3, 0.9), 1.0 - Aju.lim(u, 2.6, 3.4), i * 2.0)
			terra(p.x, p.y, u, 9, 0.9, i * 3)
			if s != null:
				var cai := Aju.lim(u, 0.24, ENGOLE + 0.14)
				s.visible = cai < 1.0
				s.position = Vector2(p.x, -p.y + 0.10 * cai) * U + Vector2(sin(t * 60.0 + i), 0) * 1.5 * Aju.lim(u, 0.0, 0.24)
				s.scale = Vector2.ONE * _c[i][4] * (1.0 - 0.75 * cai * cai)
				s.rotation = 0.8 * cai * (1.0 if i % 2 == 0 else -1.0)
				s.modulate = Color(1.0, 1.0 - 0.7 * cai, 1.0 - 0.7 * cai, forca)
			if u >= FECHA:
				if not _marcos.has(i):
					_marcos[i] = true
					treme(2.6, 0.25)
					if i == 0 and cura.is_valid():
						cura.call()
				var w := u - FECHA
				estouro(p.x, p.y + 0.12, w, 0.38 * gr, 0.55, i * 5.0, p.y - 0.14)
				respingo(p.x, p.y, 0.12, w, 22, 1.2, i * 7.0)
				respingo(p.x, p.y, 0.12, w - 0.28, 9, 0.7, i * 9.0)
				ossada(p.x, p.y, 0.12, w - 0.45, 5, 0.75, i * 4.0, 0.0008)      # cospe os ossos
				gotas_ate(p + Vector2(0, 0.12), meu + Vector2(0, 0.23), w - 0.15, 6, i)
				if i < 6 and i < _l.size() and is_instance_valid(_l[i]):
					gotas_ate(p + Vector2(0, 0.12), rel(_l[i].global_position) + Vector2(0, 0.22), w - 0.30, 4, i + 9.0)
		if t < FECHA:
			return
		var on := Aju.lim(t, FECHA, FECHA + 0.5) * (1.0 - Aju.lim(t, dur - 0.7, dur))
		var fase := fposmod(t * 1.5, 1.0)
		var bate := exp(-fase * 5.0)
		var n := 0
		for a in [dono] + _l:          # o grupo farto: o sangue pulsa e pinga de cada um
			if not is_instance_valid(a) or a.dead:
				continue
			n += 1
			var p := rel(a.global_position)
			if n > 12 or p.length() > 4.0:
				continue
			luz(p.x, p.y, 0.45, (0.45 + 0.75 * bate) * on)
			clarao(p.x, p.y + 0.22, 0.17 + 0.05 * bate, 0.42 * (0.4 + bate) * on, p.y + 0.06, n)
			gotas(p.x, p.y + 0.28, 3, 0.05, n * 3.0, on, 0.28)
			for j in 3:                # línguas de sangue que lambem os pés
				var g := t * 2.2 + j * TAU / 3.0 + n
				poe(18, p.y + sin(g) * 0.05, p.x + cos(g) * 0.11, p.y + sin(g) * 0.055 + 0.03 + 0.03 * absf(sin(t * 3.0 + j)), 0.014, 0.020, on, j * 5 + n)


static func banquete(pai: Node, dono: Node2D, corpos: Array, dura: float, quem: Callable, cura := Callable()) -> Cena:
	var c := Banquete.new()
	c.corpos = corpos
	c.dura = dura
	c.quem = quem
	c.cura = cura
	return Aux.nasce(pai, c, dono.global_position, dono)


# ------------------------------------------------------------ 112 · Ceifa Rubra
## Uma foice colossal de sangue endurecido dá duas voltas. acertou(m, volta) quando a lâmina passa por cada um.
class Ceifa:
	extends Cena
	const NASCE := 0.35
	const GIRA := 1.35
	const VOLTAS := 2.0
	const PONTA := 3.02            # ângulo da ponta na folha, no giro zero
	var raio := 3.6
	var _ini := 0.0
	var _ja := {}                  # monstro -> golpes já levados
	var _cai: Array = []           # [lugar, instante, matou]

	func montar() -> void:
		dur = NASCE + GIRA + 0.75
		var d := dir_do(dono)
		_ini = -d * PI / 4.0 - PI * 0.75

	func quadro() -> void:
		if tem_dono():
			global_position = dono.global_position
		var R := raio * Q
		var u := Aju.lim(t, NASCE, NASCE + GIRA)
		var e := u * u * (3.0 - 2.0 * u) * 0.55 + u * 0.45
		var ang := _ini + e * VOLTAS * TAU
		var fe := Aju.lim(t, NASCE + GIRA, NASCE + GIRA + 0.35)
		var na := Aju.sv(Aju.lim(t, 0.0, NASCE))
		var q := posmod(roundi((ang - PONTA) / (TAU / 24.0)), 24)
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, NASCE, NASCE + 0.2)), true)
		mancha(0, 0, 0.40 * na, 1.0 - fe, 3.0)
		luz(0, 0, 1.7 * raio / 3.6, (0.20 + 0.25 * u) * na * (1.0 - fe))
		if t < NASCE:
			for i in 12:               # o sangue sobe e endurece na forma da lâmina
				var a := i * TAU / 12.0
				gotas_ate(Vector2(cos(a), sin(a) * 0.5) * 0.7, Vector2(cos(ang), sin(ang) * 0.5) * R * 0.7 + Vector2(0, 0.1), t / NASCE * 0.7, 2, i)
		if u > 0.0 and fe < 1.0:
			var comp := minf(0.85, e * VOLTAS) * (1.0 - fe)
			poe(35, PISO, 0, 0, R * 1.10, R * 0.55, 1.0 - fe, ang / TAU * 32.0, comp)
			poe(35, 0.02, 0, 0.10, R * 1.02, R * 0.51, 0.45 * (1.0 - fe), (ang - 0.12) / TAU * 32.0, comp * 0.6)
			if not _marcos.has("gira"):
				_marcos.gira = true
				treme(3.0, GIRA)
		var k := R / 212.0
		folha("foice", q % 12, q / 12, -0.30, 0, 0.10 + 0.25 * (1.0 - na), k * (0.6 + 0.4 * na), na * (1.0 - Aju.lim(fe, 0.5, 1.0)), 1.0 - na + fe, 4.0, 0.0)
		if u > 0.0 and u < 1.0:
			var pt := Vector2(cos(ang) * R, sin(ang) * R * 0.5)
			respingo(pt.x, pt.y, 0.10, fposmod(t * 3.0, 0.5), 8, 1.0, floorf(t * 3.0), Vector2(-sin(ang), cos(ang) * 0.5) * 1.2)
			terra(pt.x, pt.y, fposmod(t * 3.0, 0.6), 5, 0.8, floorf(t * 3.0))
			for m in vivos():
				var p := rel(m.global_position)
				var g := Vector2(p.x, p.y * 2.0)
				if g.length() > R * 1.08:
					continue
				var falta := fposmod(g.angle() - _ini, TAU)
				var n := floori((e * VOLTAS * TAU - falta) / TAU) + 1
				while int(_ja.get(m, 0)) < mini(n, 2):
					_ja[m] = int(_ja.get(m, 0)) + 1
					avisa(m, _ja[m] - 1)
					_cai.append([p, t, not is_instance_valid(m) or m.dead])
		for c in _cai.duplicate():
			var w: float = t - c[1]
			if w > 0.9:
				_cai.erase(c)
				continue
			respingo(c[0].x, c[0].y, 0.22, w, 16 if c[2] else 9, 1.3 if c[2] else 0.9, c[1] * 9.0)
			garra(c[0].x, c[0].y + 0.22, TOPO, 0.24, 0.12, 0.15, minf(1.0, w * 5.0), 1.0 - Aju.lim(w, 0.2, 0.45), c[1] * 5.0, true)
			if c[2]:                   # condenado: abre ao meio
				estouro(c[0].x, c[0].y + 0.22, w, 0.42, 0.6, c[1] * 7.0, c[0].y - 0.08)
				mancha(c[0].x, c[0].y, 0.26 * Aju.lim(w, 0.0, 0.3), 1.0 - Aju.lim(w, 0.6, 0.9), 4.0)
		if fe > 0.0:                   # a lâmina se desfaz em sangue
			for i in 10:
				var a := ang - i * 0.16
				respingo(cos(a) * R * 0.92, sin(a) * R * 0.46, 0.10, t - NASCE - GIRA, 4, 0.7, i * 5.0)


static func ceifa(pai: Node, dono: Node2D, raio: float, acertou := Callable()) -> void:
	var c := Ceifa.new()
	c.raio = raio
	Aux.nasce(pai, c, dono.global_position, dono, acertou)


# ------------------------------------------------------------ 116 · Procissão dos Mortos
## O carro fúnebre rasga o véu, atropela tudo na linha e some do outro lado, com os mortos correndo atrás. acertou(m, 0) em cada um.
class Procissao:
	extends Cena
	const ABRE := 0.45
	const VEL := 8.0               # quadrados por segundo
	const ANTES := 7.0
	const DEPOIS := 7.5
	const SEGUEM := 7
	var d := 0
	var larg := 1.6
	var _ja := {}
	var _trilha: Array = []        # [lugar, instante]
	var _marca := 0.0

	func montar() -> void:
		dur = ABRE + (ANTES + DEPOIS) / VEL + 1.9

	func quadro() -> void:
		orbe(Aju.lim(t, 0.0, 0.1) * (1.0 - Aju.lim(t, 0.6, 0.9)))
		var ps := passo_de(d)
		var lado := Vector2(-ps.y * 2.0, ps.x * 0.5)      # perpendicular no chão
		var total := (ANTES + DEPOIS) / VEL
		for k in 2:                    # os dois rasgos no véu: de onde sai e por onde some
			var c := ps * (-ANTES if k == 0 else DEPOIS)
			var a := Aju.lim(t, 0.0, ABRE) * (1.0 - Aju.lim(t, 1.5, 2.0)) if k == 0 else Aju.lim(t, ABRE + total - 0.9, ABRE + total - 0.4) * (1.0 - Aju.lim(t, ABRE + total + 0.9, ABRE + total + 1.4))
			if a > 0.0:
				poe(33, PISO, c.x, c.y, 0.95 * a, 0.48 * a, a, k * 5 + 1, 0.0, -1.0)
				poe(34, c.y + 0.10, c.x, c.y + 0.30, 0.62 * a, 0.52 * a, 0.95 * a, k * 7 + 2)
				negras(c.x, c.y, 2.6 * a, a, k + 3.0, 7)
				clarao(c.x, c.y + 0.28, 0.75, 0.6 * a, c.y + 0.12, 3.0, true)
				luz(c.x, c.y, -1.6, a)
		if t < ABRE:
			return
		if not _marcos.has("sai"):
			_marcos.sai = true
			treme(4.0, total)
		var s := -ANTES + (t - ABRE) * VEL
		var c := ps * s
		var vis := Aju.lim(s, -ANTES, -ANTES + 1.6) * (1.0 - Aju.lim(s, DEPOIS - 1.4, DEPOIS))
		if s < DEPOIS + 0.5:
			var sac := 0.012 * absf(sin(t * 21.0))
			folha("carruagem", int(t * 17.0) % 8, d, c.y - 0.12, c.x, c.y + sac, 0.0052, Aju.lim(vis, 0.0, 0.4), 1.0 - vis, 2.0, 0.6 * (1.0 - vis))
			luz(c.x, c.y, 1.3, 0.75 * vis)
			luz(c.x, c.y, -1.5, 0.6 * vis)
			for i in 6:                # fogo negro nos cascos e nas rodas
				var p := c + ps * (1.9 - 0.75 * i) + lado * (0.45 if i % 2 == 0 else -0.45)
				negras(p.x, p.y, 0.75, 0.9 * vis, i + floorf(t * 9.0), 2)
				terra(p.x, p.y, fposmod(t * 3.0 + i * 0.3, 0.7), 4, 0.9, i + floorf(t * 3.0 + i * 0.3))
				poeira(p.x, p.y, fposmod(t * 2.0 + i * 0.37, 0.9), 2, 0.12, i + floorf(t * 2.0 + i * 0.37), 0.6)
			brasas(c.x, c.y + 0.05, 16, 0.45, 3.0, vis, 0.6)
			if t >= _marca:
				_marca = t + 0.045
				_trilha.append([c + ps * 0.8, t])
			for m in vivos():
				if _ja.has(m):
					continue
				var p := rel(m.global_position)
				var g := Vector2(p.x, p.y * 2.0) / Q
				var dv := Vector2(ps.x, ps.y * 2.0) / Q
				var ao := g.dot(dv)
				if absf(g.dot(dv.orthogonal())) <= larg + 0.2 and ao <= s + 1.8 and ao >= -ANTES:
					_ja[m] = t
					avisa(m, 0)
					treme(2.0, 0.15)
		for i in SEGUEM:               # os mortos que acompanham o caixão
			var s2 := s - 3.0 - 0.75 * i
			if s2 < -ANTES or s2 > DEPOIS:
				continue
			var p := ps * s2 + lado * ((Aju.h(i, 3.0) - 0.5) * 2.4)
			var a := Aju.lim(s2, -ANTES, -ANTES + 1.0) * (1.0 - Aju.lim(s2, DEPOIS - 1.0, DEPOIS))
			esqueleto(i, p, "walk", t * 17.0 + i * 3, d, a)
			negras(p.x, p.y + 0.02, 0.8, 0.8 * a, i, 3)
			if i % 2 == 0:             # alma penada por cima da fila
				var al := p + Vector2(0.06 * sin(t * 5.0 + i), 0.52 + 0.05 * sin(t * 4.0 + i))
				for j in 4:
					poe(16, TOPO + 0.01, al.x - ps.x * 0.28 * j, al.y - ps.y * 0.28 * j + 0.01, 0.060 - 0.008 * j, 0.080 - 0.010 * j, (0.9 - 0.18 * j) * a, i * 4 + j)
				osso(0, 8.0 - d * 2.0 + 4.0, al.x, al.y, TOPO, 0.0009, a, 0.15, i, 1.0)
		for r in _trilha:              # sulcos em brasa
			var w: float = t - r[1]
			var a := 1.0 - Aju.lim(w, 0.9, 1.8)
			for k in [-1.0, 1.0]:
				var p: Vector2 = r[0] + lado * 0.42 * k
				poe(38, PISO, p.x, p.y, 0.16, 0.045, a, r[1] * 7.0 + k, Aju.lim(w, 0.1, 1.3), -1.0 if k > 0.0 else 1.0, atan2(ps.y, ps.x))
		var n := 0
		for m in _ja:
			n += 1
			if n > 14 or not is_instance_valid(m):
				continue
			var w: float = t - _ja[m]
			var p := rel(m.global_position)
			respingo(p.x, p.y, 0.22, w, 14, 1.3, n, Vector2(ps.x, ps.y) * 2.2)
			estouro(p.x, p.y + 0.18, w, 0.26, 0.45, n * 3.0, p.y - 0.05)


static func procissao(pai: Node, dono: Node2D, centro: Vector2, d: int, acertou := Callable()) -> void:
	var c := Procissao.new()
	c.d = d
	Aux.nasce(pai, c, centro, dono, acertou)


# ------------------------------------------------------------ 120 · Noite Eterna
## A treva fecha a tela e olhos se abrem nela. `natural`: a noite do mundo já é dele, só a sombra aos pés fica acesa.
class Noite:
	extends Cena
	var dura := 15.0
	var natural := false
	var quem := Callable()
	var _ceu: CanvasLayer
	var _mat: ShaderMaterial
	var _l: Array = []
	var _ver := 0.0

	func montar() -> void:
		dur = dura + 1.2
		if natural:
			return
		_ceu = CanvasLayer.new()
		_ceu.layer = 1
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = CEU
		r.material = _mat
		_ceu.add_child(r)
		add_child(_ceu)
		por_cima(_ceu)

	## Renova sem piscar (a noite do mundo ainda não acabou).
	func segue(seg: float) -> void:
		dura = maxf(dura, t + seg)
		dur = dura + 1.2

	func quadro() -> void:
		if not tem_dono() or dono.get("dead") == true:
			queue_free()
			return
		global_position = dono.global_position
		var on := Aju.lim(t, 0.0, 1.1) * (1.0 - Aju.lim(t, dura, dura + 1.0))
		if _mat != null:
			var vr := CharacterVisual.view_rect
			var perto := vr.size.x <= 0.0 or vr.has_point(global_position)
			_ceu.visible = perto
			_mat.set_shader_parameter("forca", Aju.sv(on) * forca)
			var tela := get_viewport_rect().size
			_mat.set_shader_parameter("prop", tela.x / maxf(1.0, tela.y))
		if t < 1.6:
			var w := t / 1.6
			poe(33, PISO, 0, 0, 2.4 * sqrt(w), 1.2 * sqrt(w), 1.0 - Aju.lim(w, 0.55, 1.0), 7.0, 0.0, -1.0)
			for i in 14:               # a sombra de tudo em volta corre para ele e sobe
				var a := i * TAU / 14.0 + w * 2.2
				var r := 1.7 * (1.0 - w)
				negras(cos(a) * r, sin(a) * r * 0.5, 1.3, sin(w * PI), i, 3)
			clarao(0, 0.25, 0.55, 0.9 * sin(w * PI), -0.05, 4.0, true)
			for i in 8:
				var a := i * TAU / 8.0 + t * 3.0
				corvo(Vector3(cos(a) * (0.3 + 1.6 * w), sin(a) * (0.15 + 0.8 * w), 0.2 + 1.4 * w), Vector2(-sin(a), cos(a) * 0.5), t * 14.0 + i, 0.0019, 1.0 - Aju.lim(w, 0.7, 1.0))
			if not _marcos.has("cai"):
				_marcos.cai = true
				treme(2.8, 0.8)
		_ver -= get_process_delta_time()
		if _ver <= 0.0:
			_ver = 0.4
			_l = quem.call() if quem.is_valid() else []
		var bate := 0.5 + 0.5 * sin(t * 2.4)
		var n := 0
		for a in [dono] + _l:
			if not is_instance_valid(a) or a.dead:
				continue
			n += 1
			var p := rel(a.global_position)
			if n > 12 or p.length() > 4.0:
				continue
			var tm := 0.30 if n == 1 else 0.20
			poe(33, PISO, p.x, p.y, tm, tm * 0.5, (0.65 + 0.25 * bate) * on, n * 3, 0.0, -1.0)
			luz(p.x, p.y, -0.5, (0.30 + 0.25 * bate) * on)
			negras(p.x, p.y + 0.02, 0.7, 0.45 * on, n, 3)


static func noite(pai: Node, dono: Node2D, dura: float, quem: Callable, natural := false) -> Cena:
	var c := Noite.new()
	c.dura = dura
	c.quem = quem
	c.natural = natural
	return Aux.nasce(pai, c, dono.global_position, dono)
