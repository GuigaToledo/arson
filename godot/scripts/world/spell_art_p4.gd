## Parte 4 de 6 de spell_art.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/spell_art_p3.gd"


## Efeito extra das melhorias: 1 anel de brilho, 2 dois anéis, 3 faíscas subindo, 4 runa no chão, 5 onda de choque e clarão.
static func upgrade_fx(parent: Node, pos: Vector2, col: Color, up: int) -> void:
	return
	if up >= 1:
		SpellFx.ring(parent, pos, 0.6, col.lightened(0.3), 0.5)
	if up >= 2:
		SpellFx.ring(parent, pos, 1.0, col, 0.7)
	if up >= 3:
		parts(parent, pos + Vector2(0, -20), 24, 90.0, 0.9, 0.05, col.lightened(0.5), col, -160.0)
	if up >= 4:
		fxg(parent, pos, 1.0, func(n: DrawFx, k: float):
			var a := 1.0 - k
			_no(n, Vector2.ZERO, RX * 1.2, Color(col, 0.6 * a), false, 2.0)
			for i in 6:
				var t := TAU * i / 6.0 + k * 2.0
				n.draw_line(Vector2(cos(t), sin(t) * 0.5) * RX * 1.2, Vector2(cos(t + 2.1), sin(t + 2.1) * 0.5) * RX * 1.2, Color(col.lightened(0.3), a * 0.8), 1.5, SpellArt.AA))
	if up >= 5:
		fx(parent, pos, 0.6, func(n: DrawFx, k: float): _no(n, Vector2.ZERO, RX * (0.5 + k * 2.5), Color(1, 1, 1, (1.0 - k) * 0.7), false, 4.0 * (1.0 - k)))
		_no(parent, pos + Vector2(0, -30), col, 3.0, 2.0, 0.5)


## Polígono com volume: escurece do lado oposto à luz (vem do alto à esquerda) e clareia o lado da luz.
static func spoly(n: CanvasItem, pts: PackedVector2Array, col: Color, k := 0.32) -> void:
	if pts.size() < 3:
		return
	var area := 0.0
	var cen := Vector2.ZERO
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		area += a.x * b.y - b.x * a.y
		cen += a
	if absf(area) < 1.0:
		return
	if pts.size() > 3 and not _convex(pts) and Geometry2D.triangulate_polygon(pts).is_empty():
		pts = Geometry2D.convex_hull(pts)
		if pts.size() < 4:
			return
		pts.remove_at(pts.size() - 1)
	cen /= pts.size()
	var L := Vector2(-0.6, -0.8)
	var cols := PackedColorArray()
	for q in pts:
		var d := (q - cen)
		var f := d.normalized().dot(L) if d.length() > 0.01 else 0.0
		cols.append(col.lightened(f * k) if f > 0.0 else col.darkened(-f * k * 1.4))
	var fi := PackedInt32Array()
	for i in range(1, pts.size() - 1):
		fi.append_array(PackedInt32Array([0, i, i + 1]))
	ElemArt.emit(n, fi, pts, cols)


## Pedacinho de elemento: gota, folha, brasa, lasca de gelo, pedrinha, fiapo de vento.
static func bit(n: CanvasItem, el: String, p: Vector2, rot: float, a: float) -> void:
	if a <= 0.02:
		return
	var d := Vector2.RIGHT.rotated(rot)
	var q := Vector2(-d.y, d.x)
	match el:
		"agua":
			poly(n, PackedVector2Array([p + Vector2(0, -4), p + Vector2(2.2, 1), p + Vector2(0, 2.5), p + Vector2(-2.2, 1)]), Color(0.65, 0.88, 1, 0.85 * a))
		"natureza":
			poly(n, PackedVector2Array([p + d * 5, p + q * 2.2, p - d * 5, p - q * 2.2]), Color(0.35, 0.68, 0.2, a).lerp(Color(0.6, 0.8, 0.25, a), 0.5 + 0.5 * sin(rot)))
			n.draw_line(p - d * 5, p + d * 5, Color(0.2, 0.4, 0.1, a), 0.8)
		"fogo":
			poly(n, PackedVector2Array([p + Vector2(0, -6), p + Vector2(2, 0), p + Vector2(0, 2), p + Vector2(-2, 0)]), Color(1, 0.6 + 0.3 * a, 0.15, a))
		"lava":
			poly(n, PackedVector2Array([p + Vector2(0, -4), p + Vector2(2.6, 1), p + Vector2(0, 3), p + Vector2(-2.6, 1)]), Color(1, 0.4 + 0.3 * a, 0.05, a))
		"gelo":
			poly(n, PackedVector2Array([p + d * 4, p + q * 1.5, p - d * 4, p - q * 1.5]), Color(0.85, 0.96, 1, 0.9 * a))
		"terra":
			rock(n, p, 2.5, Color(0.42, 0.35, 0.27, a), int(rot * 10.0) % 7, rot)
		"vento":
			ElemArt.arc(n, p, 5.0, rot, rot + 1.8, 6, Color(0.9, 1, 0.95, 0.7 * a), 1.2)
		"trevas":
			ElemArt.circle(n, p, 3.0, Color(0.3, 0.1, 0.4, 0.5 * a))
		"gosma":
			ElemArt.drop(n, p, Vector2(0, 200), 2.0, Color(0.45, 0.9, 0.35, 0.9 * a))
		"teia":
			n.draw_line(p, p + Vector2.from_angle(rot) * 5.0, Color(0.95, 0.95, 0.9, 0.6 * a), 0.8)
		_:
			pass


static func projectile(parent: Node, from: Vector2, target: Node2D, el: String, big: bool, els: Array, on_hit: Callable, spd := 0.0, estagio: int = 1) -> void:
	on_hit = seguro(on_hit)
	if el == "morte" or el == "lasca":      # Necromancer: Lança de Osso e a lasca do golpe básico
		preload("res://scripts/world/necro_fx.gd").lanca(parent, from, target, on_hit, 1.0 + 0.06 * boost, el == "lasca")
		return
	if not els.is_empty() and Spellbook.ELEMENTS.has(el):
		MagiaFx.carga(parent, from, els, 1.7 if big else 1.0)
	if big and els.size() > 1 and str(els[0]) == "fogo":
		# Cometa de Magma: cai do céu no alvo; o dano vem no impacto
		preload("res://scripts/world/magma_fx.gd").cometa(parent, target, on_hit)
		return
	if big and els.size() > 1 and str(els[0]) == "agua":
		# Lança de Granizo: o jato congela no meio do caminho e dispara; o dano vem no impacto
		preload("res://scripts/world/granizo_fx.gd").lanca(parent, from, target, on_hit)
		return
	if big and els.size() > 1 and str(els[0]) == "vento":
		# Lança da Tempestade: a broca de vento fura o alvo e o raio corre pelo túnel; o dano vem com o raio
		preload("res://scripts/world/tempestade_fx.gd").lanca(parent, from, target, on_hit)
		return
	if big and els.size() > 1 and str(els[0]) == "terra":
		# Estaca de Espinhos: a raiz corre por baixo da terra e atravessa o alvo; o dano vem na perfuração
		preload("res://scripts/world/floresta_fx.gd").estaca(parent, from, target, on_hit)
		return
	if el == "raio":
		var esc: float = AnimeArt.ESCALA[clampi(estagio, 1, 5)] * (1.6 if big else 1.0)
		fx(parent, Vector2.ZERO, 0.32, func(n: DrawFx, k: float):
			if is_instance_valid(target):
				var de := from + Vector2(0, -50)
				var para := target.global_position + Vector2(0, -40)
				AnimeArt.projetil(n, de.lerp(para, minf(1.0, k * 2.5)), (para - de).normalized(), esc, n.t, "raio", true))
		parent.get_tree().create_timer(0.05).timeout.connect(func():
			on_hit.call()
			if is_instance_valid(target):
				impact(parent, target.global_position, "raio", big))
		return
	if el == "natureza" and big:
		# Estaca de Espinhos: brota do chão embaixo do alvo
		var p0 := target.global_position
		fxn(parent, p0, 0.9, func(n: DrawFx, k: float):
			var g := minf(1.0, k * 4.0)
			for i in 5:
				var a := TAU * i / 5.0
				thorn(n, Vector2(cos(a) * 14, sin(a) * 7), Vector2(cos(a) * 6, sin(a) * 3 - 70 * g * (0.7 + 0.3 * (i % 2))), 6.0, Color(0.42, 0.36, 0.28).lerp(Color(0.3, 0.55, 0.2), float(i) / 5)))
		parts(parent, p0, 30, 120.0, 0.7, 0.06, Color(0.6, 0.5, 0.4), Color(0.3, 0.25, 0.2), 300.0, 60.0, Vector2.UP, false)
		parent.get_tree().create_timer(0.12).timeout.connect(on_hit)
		return
	var pr := Proj.new()
	pr.el = el
	pr.els = els
	pr.estagio = estagio
	pr.target = target
	pr.big = big
	pr.on_hit = on_hit
	pr.speed = spd if spd > 0.0 else (380.0 if el == "terra" else 560.0)
	pr.global_position = from
	parent.add_child(pr)


# ------------------------------------------------------------ cone e linha (magia 4)
## Escudo quebrando: a bolha racha e estoura em cacos que voam girando e caem.
static func shield_break(parent: Node, pos: Vector2, col: Color, els: Array) -> void:
	var shards := []
	for i in 16:
		var a := TAU * i / 16.0 + randf_range(-0.15, 0.15)
		var from := Vector2(cos(a) * 34.0, sin(a) * 40.0 - 44.0)
		shards.append([from, Vector2(cos(a), sin(a) * 0.8 - 0.3) * randf_range(90, 180), randf() * TAU, randf_range(-9, 9), randf_range(5, 9)])
	var c2 := col.lightened(0.35)
	# rachaduras na bolha (bem rápido)
	fx(parent, pos, 0.18, func(n: DrawFx, k: float):
		for i in 7:
			var a := TAU * i / 7.0
			var p0 := Vector2(0, -44)
			var p1 := p0 + Vector2(cos(a), sin(a)) * 18.0
			var p2 := p1 + Vector2(cos(a + 0.4), sin(a + 0.4)) * 16.0
			ElemArt.polyline(n, PackedVector2Array([p0, p1, p2]), Color(1, 1, 1, 1.0 - k), 2.0))
	fxn(parent, pos, 0.9, func(n: DrawFx, k: float):
		for sd in shards:
			var p: Vector2 = sd[0] + sd[1] * k + Vector2(0, 260.0 * k * k)
			var r: float = sd[2] + sd[3] * k
			var sz: float = sd[4] * (1.0 - k * 0.4)
			var d := Vector2.RIGHT.rotated(r)
			var q := Vector2(-d.y, d.x)
			poly(n, PackedVector2Array([p + d * sz, p + q * sz * 0.5, p - d * sz * 0.7, p - q * sz * 0.4]), Color(col, 0.85 * (1.0 - k)))
			n.draw_line(p - d * sz * 0.5, p + d * sz, Color(c2, 1.0 - k), 1.2))
	parts(parent, pos + Vector2(0, -44), 26, 160.0, 0.6, 0.05, c2, col, 300.0, 180.0)


static func blood(parent: Node, pos: Vector2, dmg_frac: float, kind := "sangue", h := 44.0) -> void:
	var n := int(clampf(14 + dmg_frac * 140.0, 14, 60))
	match kind:
		"sangue":
			# esguicho grosso, névoa fina e gotas pesadas
			parts(parent, pos + Vector2(0, -h), n, 190.0, 0.75, 0.045, Color(0.65, 0.02, 0.02), Color(0.28, 0.0, 0.0), 720.0, 80.0, Vector2.UP, false)
			parts(parent, pos + Vector2(0, -h * 0.85), int(n * 0.7), 120.0, 0.45, 0.022, Color(0.8, 0.05, 0.03), Color(0.4, 0.0, 0.0), 380.0, 180.0, Vector2.UP, false)
			var lado := Vector2(-1.0 if randf() < 0.5 else 1.0, -0.45).normalized()
			parts(parent, pos + Vector2(0, -h), int(n * 0.5), 280.0, 0.55, 0.032, Color(0.55, 0.0, 0.0), Color(0.22, 0.0, 0.0), 820.0, 22.0, lado, false)
			var teto := 2 if Settings.modo60() else (MAX_POCAS_CEL if MOBILE else MAX_POCAS)
			if (_pocas >= teto and dmg_frac < 0.25) or _pocas >= teto * 2:
				return
			_pocas += 1
			var sd := randi()
			var big := clampf(0.7 + dmg_frac * 4.0, 0.8, 2.2)
			var poca := fxg(parent, pos + Vector2(randf_range(-8, 8), randf_range(-3, 3)), 14.0, func(nn: DrawFx, k: float):
				var al := (1.0 - maxf(0.0, k - 0.75) / 0.25) * 0.82
				var g := minf(1.0, k * 28.0)
				for i in 9:
					var hh := fposmod(sin(float(sd) * 1.7 + i * 3.1) * 999.0, 1.0)
					var dist := 6.0 + (16.0 if i > 4 else 0.0) * hh
					var p := Vector2(cos(i * 2.4 + sd) * dist, sin(i * 2.4 + sd) * dist * 0.45) * big
					var r := (2.0 + hh * (7.0 if i <= 4 else 3.0)) * big * g
					ellipse(nn, p, r, Color(0.26, 0.005, 0.005, al))
					if i < 3:
						ellipse(nn, p + Vector2(-r * 0.2, -r * 0.1), r * 0.45, Color(0.5, 0.02, 0.02, al * 0.8)))
			# a poça cresce no começo e some no fim; no meio é só uma imagem parada
			poca.parado_de = 0.06
			poca.parado_ate = 0.75
			poca.tree_exited.connect(func(): _pocas = maxi(0, _pocas - 1))
		"osso":
			parts(parent, pos + Vector2(0, -h), n, 120.0, 0.6, 0.03, Color(0.85, 0.82, 0.72), Color(0.5, 0.48, 0.4), 600.0, 70.0, Vector2.UP, false)
		"pedra":
			parts(parent, pos + Vector2(0, -h), n, 120.0, 0.6, 0.04, Color(0.5, 0.45, 0.4), Color(0.3, 0.28, 0.25), 600.0, 70.0, Vector2.UP, false)
		"palha":
			parts(parent, pos + Vector2(0, -h), n, 90.0, 0.9, 0.035, Color(0.85, 0.72, 0.4), Color(0.6, 0.48, 0.25), 260.0, 80.0, Vector2.UP, false)
		_:
			var c := cor(kind)
			parts(parent, pos + Vector2(0, -h), n, 110.0, 0.5, 0.04, c.lightened(0.4), c, 200.0)


# ------------------------------------------------------------ Luz
static func _light_old(parent: Node, kind: String, pos: Vector2) -> void:
	var gold := Color(1, 0.92, 0.55)
	match kind:
		"heal":  # pilar de luz do céu
			fx(parent, pos, 0.9, func(n: DrawFx, k: float):
				var a := sin(k * PI)
				n.draw_rect(Rect2(-12, -260, 24, 260), Color(1, 0.95, 0.7, 0.25 * a))
				n.draw_rect(Rect2(-5, -260, 10, 260), Color(1, 1, 0.9, 0.5 * a))
				_no(n, Vector2.ZERO, 26, Color(1, 0.95, 0.6, 0.4 * a)))
			parts(parent, pos + Vector2(0, -20), 30, 60.0, 1.0, 0.05, Color(1, 1, 0.85), gold, -120.0)
		"ring":  # Círculo Sagrado: runas douradas no chão
			fx(parent, pos, 1.2, func(n: DrawFx, k: float):
				var a := 1.0 - k
				_no(n, Vector2.ZERO, RX * 3.0 * minf(1.0, k * 3.0), Color(1, 0.9, 0.5, a), false, 3.0)
				_no(n, Vector2.ZERO, RX * 2.4 * minf(1.0, k * 3.0), Color(1, 0.95, 0.7, a * 0.7), false, 2.0)
				for i in 8:
					var t := TAU * i / 8.0 + k
					ElemArt.circle(n, Vector2(cos(t), sin(t) * 0.5) * RX * 2.7, 3.0, Color(1, 1, 0.8, a)))
		"bless":  # halo subindo
			fx(parent, pos, 1.0, func(n: DrawFx, k: float):
				_no(n, Vector2(0, -80 - k * 30), 14, Color(1, 0.95, 0.6, 1.0 - k), false, 3.0))
		"brave":  # chamas douradas
			parts(parent, pos + Vector2(0, -30), 40, 60.0, 1.0, 0.07, Color(1, 0.95, 0.6), Color(1, 0.6, 0.1), -150.0)
		"veil":  # cintilar
			parts(parent, pos + Vector2(0, -40), 30, 40.0, 0.9, 0.04, Color(1, 1, 1), Color(0.7, 0.8, 1), 0.0)


static func cone(parent: Node, pos: Vector2, dir: Vector2, length_px: float, half_ang: float, el: String) -> void:
	if el == "natureza":
		preload("res://scripts/world/natureza_fx.gd").trepadeiras(parent, pos, dir, length_px)
		shake(parent, 3.0, 0.4)
		return
	if el == "fogo":
		preload("res://scripts/world/fogo_fx.gd").sopro(parent, pos, dir, length_px, half_ang)
		return
	if el == "vento":
		preload("res://scripts/world/vento_fx.gd").vendaval(parent, pos, dir, length_px)
		shake(parent, 3.0, 0.4)
		return
	if el == "gelo":
		preload("res://scripts/world/gelo_fx.gd").rajada(parent, pos, dir, length_px)
		shake(parent, 3.0, 0.4)
		return
	if el == "agua":
		preload("res://scripts/world/agua_fx.gd").onda(parent, pos, dir, length_px, half_ang)
		shake(parent, 3.0, 0.4)
		return
	preload("res://scripts/world/golpes_fx.gd").trilha(parent, pos, Vector2(dir.x, dir.y * 0.55) * length_px, el, 0.12)
	shake(parent, 3.0, 0.4)


static func line(parent: Node, a: Vector2, b: Vector2, el: String) -> void:
	if el == "terra":
		preload("res://scripts/world/terra_fx.gd").gladio(parent, a, b)
		shake(parent, 6.0, 0.5)
		return
	if el == "raio":
		preload("res://scripts/world/raio_fx.gd").corrente(parent, a, b)
		shake(parent, 3.0, 0.5)
		return
	if el == "lava":
		preload("res://scripts/world/lava_fx.gd").rio(parent, a, b)
		shake(parent, 3.0, 0.5)
		return
	preload("res://scripts/world/golpes_fx.gd").trilha(parent, a, b - a, el)
	shake(parent, 3.0, 0.4)


