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
	# Estágio visual do projétil (B3)
	estagio_overlay(parent, from, el, estagio)


# ------------------------------------------------------------ cone e linha (magia 4)
static func _cone_old(parent: Node, pos: Vector2, dir: Vector2, length_px: float, half_ang: float, el: String) -> void:
	var c := cor(el)
	var o := pos + Vector2(0, -36)
	match el:
		"fogo":
			SpellFx.cone(parent, pos, dir, length_px, half_ang, Color(1, 0.85, 0.5), Color(0.8, 0.12, 0.02))
			# lençol de chamas avançando no cone e o chão queimando onde passou
			fx(parent, pos, 0.9, func(n: DrawFx, k: float):
				var a := 1.0 - maxf(0.0, k - 0.55) / 0.45
				var base := dir.angle()
				for i in 9:
					var t := base - half_ang + 2.0 * half_ang * (i + 0.5) / 9.0
					for j in 3:
						var f := minf(1.0, k * 2.2) * (0.35 + j * 0.3)
						var p := Vector2(cos(t), sin(t) * 0.55) * length_px * f
						flame(n, p, (22.0 + j * 10.0) * (1.0 - absf(f - 0.6)), 8.0 + j * 2.0, n.t, i * 2.1 + j, a))
			for i in 3:
				var fp := pos + Vector2(dir.x, dir.y * 0.55) * length_px * (0.45 + i * 0.22)
				parent.get_tree().create_timer(0.15 + i * 0.1).timeout.connect(func(): fire_patch(parent, fp, 30.0, 1.2, 4))
			parts(parent, o + dir * length_px * 0.6, 30, 30.0, 1.4, 0.12, Color(0.3, 0.28, 0.26, 0.6), Color(0.1, 0.1, 0.1, 0.0), -50.0, 180.0, Vector2.UP, false)
		"agua":  # Onda: frente de água avançando
			fx(parent, pos, 0.7, func(n: DrawFx, k: float):
				var r := length_px * k
				var base := dir.angle()
				var pts := PackedVector2Array()
				for i in 17:
					var t := base - half_ang + 2.0 * half_ang * i / 16.0
					pts.append(Vector2(cos(t) * r, sin(t) * r * 0.55) + Vector2(0, -12 - sin(i * 0.8 + k * 12) * 6))
				ElemArt.polyline(n, pts, Color(0.3, 0.55, 1, 0.55 * (1.0 - k * 0.5)), 16.0, SpellArt.AA)
				ElemArt.polyline(n, pts, Color(0.85, 0.95, 1, 1.0 - k * 0.5), 4.0, SpellArt.AA))
			parts(parent, o + dir * length_px * 0.5, 50, 160.0, 0.8, 0.045, Color(0.8, 0.95, 1), Color(0.2, 0.45, 1), 450.0, rad_to_deg(half_ang), dir)
		"gelo":
			SpellFx.cone(parent, pos, dir, length_px, half_ang, Color(1, 1, 1), Color(0.5, 0.8, 1))
			fx(parent, pos, 0.8, func(n: DrawFx, k: float):
				for i in 8:
					var t := dir.angle() - half_ang + 2.0 * half_ang * (i + 0.5) / 8.0
					var p := Vector2(cos(t), sin(t) * 0.55) * length_px * minf(1.0, k * 1.8) * (0.5 + 0.5 * (i % 2))
					var d2 := Vector2(cos(t), sin(t) * 0.55)
					poly(n, PackedVector2Array([p - d2 * 10 + Vector2(0, -30), p + d2 * 10 + Vector2(0, -30), p + Vector2(0, -36) + Vector2(-d2.y, d2.x) * 4]), Color(0.8, 0.95, 1, 1.0 - k)))
		"vento":
			fx(parent, pos, 0.6, func(n: DrawFx, k: float):
				for i in 10:
					var t := dir.angle() - half_ang + 2.0 * half_ang * randf()
					var d2 := Vector2(cos(t), sin(t) * 0.55)
					var r0 := length_px * k * randf_range(0.3, 1.0)
					n.draw_line(d2 * r0 + Vector2(0, -30), d2 * (r0 + 40) + Vector2(0, -30), Color(0.85, 1, 0.95, (1.0 - k) * 0.8), 2.0, SpellArt.AA))
			parts(parent, o, 40, length_px * 2.0, 0.6, 0.05, Color(0.75, 0.7, 0.6), Color(0.5, 0.45, 0.4), 0.0, rad_to_deg(half_ang), dir, false)
		"natureza":  # Trepadeiras chicoteando no cone
			fxn(parent, pos, 1.0, func(n: DrawFx, k: float):
				for i in 5:
					var t := dir.angle() - half_ang + 2.0 * half_ang * (i + 0.5) / 5.0
					var d2 := Vector2(cos(t), sin(t) * 0.55)
					var pts := PackedVector2Array()
					var g := minf(1.0, k * 2.5)
					for j in 12:
						var f := j / 11.0 * g
						pts.append(d2 * length_px * f + Vector2(-d2.y, d2.x) * sin(f * 9 + i) * 10 + Vector2(0, -10 - f * 20))
					ElemArt.polyline(n, pts, Color(0.2, 0.4, 0.1, 1.0 - maxf(0, k - 0.7) / 0.3), 4.0, SpellArt.AA)
					ElemArt.polyline(n, pts, Color(0.4, 0.75, 0.25, 1.0 - maxf(0, k - 0.7) / 0.3), 2.0, SpellArt.AA))
		_:
			SpellFx.cone(parent, pos, dir, length_px, half_ang, c.lightened(0.4), c)


static func _line_old(parent: Node, a: Vector2, b: Vector2, el: String) -> void:
	var d := b - a
	match el:
		"lava":  # Rio de Lava: magma correndo pelo chão, esfriando no fim
			var segs := 7
			for i in segs:
				var f := (i + 0.5) / segs
				var p := a + d * f
				var dl := f * 0.35
				parent.get_tree().create_timer(dl).timeout.connect(func():
					fxg(parent, p, 2.0, func(n: DrawFx, k: float):
						var g := minf(1.0, k * 6.0)
						var al := 1.0 - maxf(0.0, k - 0.6) / 0.4
						lava(n, Vector2.ZERO, 30.0 * g, n.t, n.seed_v, al))
					parts(parent, p + Vector2(0, -6), 5, 50.0, 0.8, 0.04, Color(1, 0.6, 0.15), Color(0.4, 0.05, 0), 260.0, 40.0))
			fx(parent, a, 1.8, func(n: DrawFx, k: float):
				var al := 1.0 - maxf(0, k - 0.6) / 0.4
				for i in 10:
					var f := fmod(k * 1.8 + i / 10.0, 1.0)
					ElemArt.circle(n, d * f, 4.0, Color(1, 0.85, 0.4, al * 0.8)))
		"raio":  # Corrente Elétrica
			fx(parent, Vector2.ZERO, 0.4, func(n: DrawFx, k: float):
				jag(n, a + Vector2(0, -44), b + Vector2(0, -40), Color(0.85, 0.85, 1, 1.0 - k), 3.0, 14, 14.0)
				jag(n, a + Vector2(0, -44), b + Vector2(0, -40), Color(0.6, 0.6, 1, 0.7 * (1.0 - k)), 1.5, 14, 18.0))
		"terra":  # Fenda: o chão se abre com estacas de pedra
			shake(parent, 3.0, 0.35)
			fxn(parent, a, 1.4, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 3.0)
				var al := 1.0 - maxf(0, k - 0.6) / 0.4
				var nrm := Vector2(-d.normalized().y, d.normalized().x)
				var pts := PackedVector2Array()
				for i in 14:
					var f := i / 13.0 * g
					pts.append(d * f + nrm * (i % 2 * 2 - 1) * 5)
				if pts.size() > 1:
					ElemArt.polyline(n, pts, Color(0.05, 0.03, 0.02, al), 7.0, SpellArt.AA)
				for i in 6:
					var f := (i + 0.5) / 6.0
					if f <= g:
						var p := d * f
						var h := 26.0 * minf(1.0, (g - f) * 6.0) * al
						poly(n, PackedVector2Array([p + Vector2(-7, 0), p + Vector2(-1, -h), p + Vector2(7, 0)]), Color(0.42, 0.36, 0.3, al)))
			for i in 5:
				parts(parent, a + d * (i + 1) / 5.0, 8, 120.0, 0.6, 0.05, Color(0.6, 0.5, 0.4), Color(0.35, 0.3, 0.25), 450.0, 50.0, Vector2.UP, false)
		_:
			SpellFx.line(parent, a, b, cor(el))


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


## Clarões e marcas correndo pelo caminho de um cone ou de uma linha.
static func _rastro(parent: Node, de: Vector2, v: Vector2, el: String, passos: Array) -> void:
	MagiaFx.clarao(parent, de, el, 0.7, 40.0)
	for f: float in passos:
		var p := de + v * f
		parent.get_tree().create_timer(0.08 + f * 0.35).timeout.connect(func():
			MagiaFx.clarao(parent, p, el, 0.55 + f * 0.4, 16.0)
			MagiaFx.marca(parent, p, el, 26.0 + 26.0 * f, 3.8))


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
	_rastro(parent, pos, Vector2(dir.x, dir.y * 0.55) * length_px, el, [0.45, 0.85])
	if AnimeArt.tem(el):
		AnimeArt.cone(parent, pos, dir, length_px, half_ang, el)
		return
	match el:
		"fogo", "lava":
			_cone_old(parent, pos, dir, length_px, half_ang, el)
		"agua":  # Onda: parede de água avançando, espuma e gotas
			fxn(parent, pos, 0.85, func(n: DrawFx, k: float):
				var r := length_px * minf(1.0, k * 1.25)
				var base := dir.angle()
				var lp := PackedVector2Array()
				for i in 17:
					var t := base - half_ang + 2.0 * half_ang * i / 16.0
					lp.append(Vector2(cos(t) * r, sin(t) * r * 0.55))
				ElemArt.water_wall(n, lp, 34.0 * (1.0 - k * 0.5), n.t, 1.0 - maxf(0.0, k - 0.7) / 0.3))
			for i in 4:
				var f := 0.3 + i * 0.22
				var p := pos + Vector2(dir.x, dir.y * 0.55) * length_px * f
				parent.get_tree().create_timer(f * 0.65).timeout.connect(func(): splash(parent, p, 9, 90.0, Color(0.6, 0.85, 1.0, 0.9), 26.0))
		"gelo":  # Sopro gelado: cristais nascendo pelo cone, névoa e flocos
			fxn(parent, pos, 1.3, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v)
				var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
				var arr := []
				for i in 16:
					var t := dir.angle() + rng.randf_range(-half_ang, half_ang)
					var f := rng.randf_range(0.2, 1.0)
					arr.append([Vector2(cos(t), sin(t) * 0.55) * length_px * f, f, rng.randf_range(10, 30), rng.randf_range(3, 6), rng.randf_range(-0.5, 0.5)])
				arr.sort_custom(func(p, q): return p[0].y < q[0].y)
				for e in arr:
					var gg := clampf((k * 2.0 - float(e[1])) * 3.0, 0.0, 1.0)
					ElemArt.shard(n, e[0], float(e[2]) * gg, float(e[3]), float(e[4]), a))
			for i in 4:
				var p := pos + Vector2(dir.x, dir.y * 0.55) * length_px * (0.25 + i * 0.22)
				cloud(parent, p, 26.0, Color(0.88, 0.96, 1.0, 0.4), 4, 1.1, 8.0)
		"vento":  # Ventania: fitas de vento de comprimentos diferentes, folhas e poeira
			fx(parent, pos + Vector2(0, -28), 0.7, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v)
				for i in 9:
					var t := dir.angle() + rng.randf_range(-half_ang, half_ang)
					var d := Vector2(cos(t), sin(t) * 0.55).normalized()
					var st := length_px * clampf(k * 1.6 - rng.randf() * 0.4, 0.0, 1.0) * 0.6
					ElemArt.gust(n, d * st, d, length_px * rng.randf_range(0.25, 0.5), n.t, i * 1.9, rng.randf_range(2.5, 5.0), 1.0 - k, 0.4))
			debris(parent, pos + Vector2(dir.x, dir.y * 0.55) * length_px * 0.5, "folha", 8, 80.0, 0.9, 80.0)
			cloud(parent, pos + Vector2(dir.x, dir.y * 0.55) * length_px * 0.6, 30.0, Color(0.72, 0.66, 0.56, 0.3), 5, 0.8)
		"natureza":  # Chicote de cipós espinhentos pelo cone
			fxn(parent, pos, 1.1, func(n: DrawFx, k: float):
				var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
				for i in 5:
					var t := dir.angle() - half_ang + 2.0 * half_ang * (i + 0.5) / 5.0
					var d2 := Vector2(cos(t), sin(t) * 0.55)
					var lp := PackedVector2Array()
					for j in 14:
						var f := j / 13.0
						lp.append(d2 * length_px * f + Vector2(-d2.y, d2.x) * sin(f * 8.0 + i + n.t * 9.0) * 10.0 * f + Vector2(0, -8 - f * 18))
					ElemArt.vine(n, lp, minf(1.0, k * 2.5), 4.0, i * 31, a))
			debris(parent, pos + Vector2(dir.x, dir.y * 0.55) * length_px * 0.6, "folha", 8, 90.0, 1.0, 100.0)
		_:
			_cone_old(parent, pos, dir, length_px, half_ang, el)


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
	var d := b - a
	_rastro(parent, a, d, el, [0.3, 0.55, 0.8, 1.0])
	if AnimeArt.tem(el):
		AnimeArt.linha(parent, a, b, el)
		if el == "raio":
			impact(parent, b, "raio")
		return
	match el:
		"raio":  # Corrente Elétrica: raio principal com galhos e um segundo raio tremendo
			fx(parent, Vector2.ZERO, 0.45, func(n: DrawFx, k: float):
				ElemArt.bolt(n, a + Vector2(0, -44), b + Vector2(0, -40), n.seed_v + int(n.t * 20.0), 2.0, 1.0 - k)
				ElemArt.bolt(n, a + Vector2(0, -44), b + Vector2(0, -40), n.seed_v + 99 + int(n.t * 26.0), 1.0, 0.6 * (1.0 - k)))
			impact(parent, b, "raio")
		"terra":  # Fenda: o chão racha e estacas de pedra sobem uma atrás da outra
			shake(parent, 3.0, 0.35)
			fxn(parent, a, 1.5, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 3.0)
				var al := 1.0 - maxf(0, k - 0.65) / 0.35
				var nrm := Vector2(-d.normalized().y, d.normalized().x)
				var rng := _rs(n.seed_v)
				var pts := PackedVector2Array()
				for i in 16:
					var f := i / 15.0 * g
					pts.append(d * f + nrm * rng.randf_range(-5, 5))
				ElemArt.ribbon(n, pts, 4.5, 1.0, Color(0.06, 0.04, 0.03, al))
				for i in 8:
					var f := (i + 0.5) / 8.0
					if f <= g:
						var p := d * f + nrm * rng.randf_range(-10, 10)
						var h := rng.randf_range(18, 36) * minf(1.0, (g - f) * 6.0)
						ElemArt.shard(n, p, h, rng.randf_range(4, 8), rng.randf_range(-0.4, 0.4), al, Color(0.5, 0.42, 0.34)))
			for i in 4:
				var p := a + d * (i + 1) / 4.0
				parent.get_tree().create_timer(i * 0.12).timeout.connect(func():
					debris(parent, p, "pedra", 4, 60.0, 0.7, 200.0)
					cloud(parent, p, 20.0, Color(0.55, 0.46, 0.36, 0.4), 3, 0.9))
		_:
			_line_old(parent, a, b, el)
