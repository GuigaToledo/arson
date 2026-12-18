extends RefCounted
## Camadas que dão corpo às magias: círculo rúnico na conjuração, energia juntando na ponta do
## cajado, clarão com onda de choque no impacto, marca no chão e colunas do elemento nas magias
## de área. Só desenho. É chamado de dentro do SpellArt, então vale também para os amigos.
## Sem class_name: o SpellArt usa com preload.

const ElemArt := preload("res://scripts/world/elem_art.gd")
const SpellArt := preload("res://scripts/world/spell_art.gd")
const LightKit := preload("res://scripts/world/light_kit.gd")
const MAX_MARCAS := 12
const MAX_CLAROES := 4
const CLARO := {"fogo": Color(1.0, 0.72, 0.28), "lava": Color(1.0, 0.55, 0.12), "agua": Color(0.55, 0.82, 1.0),
	"gelo": Color(0.85, 0.97, 1.0), "vento": Color(0.82, 1.0, 0.92), "raio": Color(0.82, 0.76, 1.0),
	"terra": Color(0.92, 0.72, 0.42), "natureza": Color(0.62, 1.0, 0.38), "luz": Color(1.0, 0.94, 0.62),
	"trevas": Color(0.72, 0.42, 1.0), "gosma": Color(0.6, 1.0, 0.35)}

static var _marcas := 0
static var _claroes := 0


static func cor(el: String) -> Color:
	return CLARO.get(el, Color(0.9, 0.9, 1.0))


static func brilho(n: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	n.draw_texture_rect(LightKit.radial(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


static func _oval(r: float, a: float) -> Vector2:
	return Vector2(cos(a) * r, sin(a) * r * 0.5)


static func _anel(n: CanvasItem, r: float, c: Color, w: float, de := 0.0, ate := TAU, segs := 28) -> void:
	var pts := PackedVector2Array()
	for i in segs + 1:
		pts.append(_oval(r, lerpf(de, ate, float(i) / segs)))
	n.draw_polyline(pts, c, w, false)


## Desenho do elemento dentro do círculo (uma "runa" em volta do ponto p).
static func _runa(n: CanvasItem, el: String, p: Vector2, s: float, giro: float, c: Color) -> void:
	var pts := PackedVector2Array()
	match el:
		"fogo", "lava":
			pts = [p + Vector2(0, -s), p + Vector2(s * 0.7, s * 0.4), p + Vector2(-s * 0.7, s * 0.4), p + Vector2(0, -s)]
		"gelo":
			for i in 3:
				var d := _oval(s, giro + i * PI / 3.0)
				n.draw_line(p - d, p + d, c, 1.4, false)
			return
		"raio":
			pts = [p + Vector2(-s * 0.4, -s), p + Vector2(s * 0.3, -s * 0.2), p + Vector2(-s * 0.3, s * 0.1), p + Vector2(s * 0.4, s)]
		"terra":
			pts = [p + Vector2(0, -s * 0.8), p + Vector2(s, 0), p + Vector2(0, s * 0.8), p + Vector2(-s, 0), p + Vector2(0, -s * 0.8)]
		"natureza":
			for i in 9:
				var f := i / 8.0
				pts.append(p + Vector2(sin(f * TAU) * s * 0.7, s - f * s * 2.0))
		"agua":
			for i in 9:
				var f := i / 8.0
				pts.append(p + Vector2(f * s * 2.0 - s, sin(f * TAU) * s * 0.5))
		"vento":
			for i in 12:
				var f := i / 11.0
				pts.append(p + Vector2.from_angle(giro + f * 5.0) * s * (1.0 - f * 0.8))
		_:
			for i in 9:
				pts.append(p + Vector2.from_angle(giro + i * TAU / 8.0) * s * (1.0 if i % 2 == 0 else 0.45))
	n.draw_polyline(pts, c, 1.5, false)


## Círculo rúnico no chão: abre, gira e se apaga. Com dois elementos, os anéis alternam as cores.
static func circulo(parent: Node, pos: Vector2, r: float, els: Array, dur: float, forca := 1.0) -> void:
	if parent == null or els.is_empty() or SpellArt.cheio():
		return
	var e1 := str(els[0])
	var e2 := str(els[els.size() - 1])
	SpellArt.fx(parent, pos, dur, func(n, k: float):
		var a := minf(1.0, k * 5.0) * (1.0 - clampf((k - 0.65) / 0.35, 0.0, 1.0)) * forca * 0.72
		var rr := r * (0.55 + 0.45 * (1.0 - pow(1.0 - minf(1.0, k * 4.0), 3.0)))
		var c1 := Color(cor(e1), a)
		var c2 := Color(cor(e2), a)
		var giro: float = n.t * 1.6
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		brilho(n, Vector2.ZERO, rr * 1.15, Color(cor(e1), 0.28 * a))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_anel(n, rr, c1, 2.2)
		_anel(n, rr * 0.9, Color(c2, a * 0.6), 1.0)
		_anel(n, rr * 0.55, c2, 1.5)
		for i in 3:
			_anel(n, rr * 1.09, Color(c1, a * 0.8), 3.0, giro + i * TAU / 3.0, giro + i * TAU / 3.0 + 0.8, 10)
		var q := 6 if r < 90.0 else 9
		for i in q:
			var ang: float = -giro * 0.7 + i * TAU / q
			_runa(n, e1 if i % 2 == 0 else e2, _oval(rr * 0.725, ang), clampf(r * 0.085, 4.0, 12.0), giro + i, c1 if i % 2 == 0 else c2)
		# estrela interna girando ao contrário
		var estrela := PackedVector2Array()
		for i in 8:
			estrela.append(_oval(rr * 0.55, giro * 0.5 + i * TAU * 3.0 / 7.0))
		n.draw_polyline(estrela, Color(c1, a * 0.55), 1.0, false), true, -1)


## Energia correndo para a ponta do cajado antes do disparo.
static func carga(parent: Node, at: Vector2, els: Array, s := 1.0) -> void:
	if parent == null or els.is_empty():
		return
	var e1 := str(els[0])
	var e2 := str(els[els.size() - 1])
	SpellArt.fx(parent, at + Vector2(0, -44), 0.28, func(n, k: float):
		var q := 7 if SpellArt.MOBILE else 12
		for i in q:
			var ang: float = i * 2.39 + n.t * 5.0
			var d := Vector2.from_angle(ang) * (34.0 * s * (1.0 - k)) * (0.6 + 0.4 * fmod(i * 0.37, 1.0))
			var c := Color(cor(e1 if i % 2 == 0 else e2), 0.9 * (1.0 - k * 0.5))
			n.draw_line(d, d * 0.55, c, 1.8, false)
		brilho(n, Vector2.ZERO, (10.0 + 22.0 * k) * s, Color(cor(e1), 0.85 * sin(k * PI))))


## Clarão do impacto: miolo branco, halo do elemento, onda de choque no chão e luz.
static func clarao(parent: Node, pos: Vector2, el: String, s := 1.0, altura := 36.0) -> void:
	if parent == null or SpellArt.cheio():
		return
	var c := cor(el)
	SpellArt.fx(parent, pos, 0.34, func(n, k: float):
		var a := 1.0 - k
		brilho(n, Vector2(0, -altura), (16.0 + 40.0 * k) * s, Color(c, 0.55 * a))
		brilho(n, Vector2(0, -altura), (8.0 + 6.0 * k) * s, Color(1, 1, 1, 0.5 * a * a))
		_anel(n, (12.0 + 70.0 * (1.0 - a * a)) * s, Color(c, 0.45 * a), 2.6 * a + 0.4))
	if _claroes < MAX_CLAROES and not SpellArt.MOBILE:
		_claroes += 1
		var luz := LightKit.make(c, 1.3 * s, 1.1 * s, false, 0.0)
		luz.position = pos + Vector2(0, -altura)
		parent.add_child(luz)
		var tw := luz.create_tween()
		tw.tween_method(func(v: float): luz.base_energy = v; luz.energy = v, 1.3 * s, 0.0, 0.4)
		tw.tween_callback(luz.queue_free)
		luz.tree_exited.connect(func(): _claroes = maxi(0, _claroes - 1))


## Marca que fica no chão por alguns segundos.
static func marca(parent: Node, pos: Vector2, el: String, r: float, dur := 4.0) -> void:
	if parent == null or SpellArt.cheio() or _marcas >= (MAX_MARCAS / 2 if SpellArt.MOBILE else MAX_MARCAS):
		return
	_marcas += 1
	var quente := el == "fogo" or el == "lava"
	var desenho := func(n, k: float):
		var a := minf(1.0, k * 10.0) * (1.0 - clampf((k - 0.55) / 0.45, 0.0, 1.0))
		var rng := RandomNumberGenerator.new()
		rng.seed = n.seed_v
		var base := Color(0.03, 0.02, 0.015, 0.5 * a)
		match el:
			"gelo": base = Color(0.75, 0.9, 1.0, 0.3 * a)
			"agua": base = Color(0.2, 0.4, 0.75, 0.28 * a)
			"natureza": base = Color(0.1, 0.28, 0.06, 0.4 * a)
			"vento": base = Color(0.6, 0.56, 0.46, 0.16 * a)
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		for i in 5:
			n.draw_circle(Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * r, r * rng.randf_range(0.4, 0.65), Color(base, base.a * 0.55))
		n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		match el:
			"gelo":
				for i in 12:
					var p := _oval(r * rng.randf_range(0.15, 0.95), rng.randf() * TAU)
					ElemArt.shard(n, p, rng.randf_range(5, 15), rng.randf_range(2, 3.5), rng.randf_range(-0.6, 0.6), a * 0.9)
			"agua":
				for i in 3:
					var f := fmod(n.t * 0.9 + i / 3.0, 1.0)
					_anel(n, r * f, Color(0.75, 0.9, 1.0, 0.55 * (1.0 - f) * a), 1.4)
			"natureza":
				for i in 8:
					var lp := PackedVector2Array([Vector2.ZERO])
					var ang: float = i * TAU / 8.0 + rng.randf() * 0.4
					for j in range(1, 6):
						lp.append(_oval(r * j / 5.0, ang + sin(j * 1.7 + i) * 0.18))
					n.draw_polyline(lp, Color(0.28, 0.5, 0.14, a), 2.2, false)
					ElemArt.leaf(n, lp[5], Vector2.from_angle(ang), 4.0, Color(0.42, 0.7, 0.22, a))
			"vento":
				for i in 3:
					var ang: float = n.t * 3.0 + i * TAU / 3.0
					_anel(n, r * (0.35 + 0.2 * i), Color(0.88, 1.0, 0.95, 0.35 * a), 1.2, ang, ang + 2.4, 14)
			_:
				# rachaduras: brasa no fogo, faísca no raio, escuras na terra
				for i in 7:
					var ang: float = i * TAU / 7.0 + rng.randf() * 0.5
					var lp := PackedVector2Array([Vector2.ZERO])
					var dist := 0.0
					for j in 4:
						dist += r * rng.randf_range(0.18, 0.3)
						ang += rng.randf_range(-0.45, 0.45)
						lp.append(_oval(dist, ang))
					var linha := Color(0.05, 0.03, 0.02, 0.9 * a)
					if quente:
						linha = Color(1.0, 0.32 + 0.2 * sin(n.t * 6.0 + i), 0.03, a * (1.0 - k * 0.6))
					elif el == "raio":
						linha = Color(0.75, 0.68, 1.0, a * (0.35 + 0.65 * float(int(n.t * 12.0 + i) % 3 == 0)))
					n.draw_polyline(lp, linha, 2.0, false)
	var m := SpellArt.fx(parent, pos, dur, desenho, false, -1)
	m.passo = 1.0 / 10.5  # marca no chão: quase parada
	m.tree_exited.connect(func(): _marcas = maxi(0, _marcas - 1))


## Coluna do elemento brotando do chão.
static func coluna(parent: Node, pos: Vector2, el: String, h: float, r: float, dur := 0.75) -> void:
	if parent == null or not parent.is_inside_tree() or SpellArt.cheio():
		return
	var soma := el in ["fogo", "raio", "luz", "vento", "agua", "trevas"]
	var desenho := func(n, k: float):
		var sobe := 1.0 - pow(1.0 - minf(1.0, k * 3.2), 3.0)
		var a := 1.0 - clampf((k - 0.6) / 0.4, 0.0, 1.0)
		var alt := h * sobe
		var rng := RandomNumberGenerator.new()
		rng.seed = n.seed_v
		match el:
			"fogo", "lava", "trevas":
				var c := cor(el)
				for i in 14:
					var f := fmod(n.t * 1.9 + i / 14.0, 1.0)
					var p := Vector2(sin(i * 2.4 + n.t * 7.0) * r * 0.6 * (1.0 - f), -alt * f)
					brilho(n, p, r * (1.5 - f), Color(c.lerp(Color(0.75, 0.06, 0.0), f if el != "trevas" else 0.0), 0.75 * (1.0 - f * 0.7) * a))
				if el != "trevas":
					for i in 3:
						SpellArt.flame(n, Vector2((i - 1) * r * 0.6, 0), alt * (0.8 - 0.18 * absf(i - 1)), r * 0.75, n.t, i * 2.1, a)
				if el == "lava":
					for i in 5:
						var f := fmod(k * 1.4 + i * 0.2, 1.0)
						var p := Vector2((i - 2) * r * 0.55 * f, -alt * 1.1 * sin(f * PI))
						ElemArt.boulder(n, p, r * 0.22, i, n.t * 6.0, Color(0.28, 0.1, 0.05), a)
						brilho(n, p, r * 0.45, Color(1.0, 0.4, 0.05, 0.6 * a))
			"gelo":
				for i in 7:
					var p := _oval(r * (0.0 if i == 0 else 0.85), i * TAU / 6.0)
					ElemArt.shard(n, p, alt * (1.0 if i == 0 else rng.randf_range(0.35, 0.65)), r * (0.45 if i == 0 else 0.28), p.x / maxf(r, 1.0) * 0.45, a)
			"terra":
				for i in 6:
					var p := _oval(r * (0.0 if i == 0 else 0.9), i * TAU / 5.0)
					ElemArt.shard(n, p, alt * (0.85 if i == 0 else rng.randf_range(0.3, 0.55)), r * (0.55 if i == 0 else 0.34), p.x / maxf(r, 1.0) * 0.4, a, Color(0.5, 0.4, 0.3))
				for i in 6:
					var f := fmod(k * 1.2 + i / 6.0, 1.0)
					ElemArt.boulder(n, Vector2(cos(i * 2.2) * r * 1.6 * f, -h * 0.8 * sin(f * PI)), r * 0.16, i, n.t * 5.0, Color(0.45, 0.37, 0.28), a)
			"raio":
				var topo := Vector2(sin(n.seed_v % 100) * 40.0, -h * 3.0)
				ElemArt.bolt(n, topo, Vector2.ZERO, n.seed_v + int(n.t * 22.0), 3.2, a)
				ElemArt.bolt(n, topo + Vector2(30, 0), Vector2.ZERO, n.seed_v + 31 + int(n.t * 27.0), 1.2, a * 0.7)
				brilho(n, Vector2.ZERO, r * 2.2, Color(0.7, 0.62, 1.0, 0.7 * a))
				for i in 4:
					ElemArt.bolt(n, Vector2.ZERO, _oval(r * 2.0, i * TAU / 4.0 + n.t * 3.0), n.seed_v + i + int(n.t * 18.0), 1.0, a)
			"agua":
				for i in 16:
					var f := fmod(n.t * 1.6 + i / 16.0, 1.0)
					var p := Vector2(sin(i * 2.4) * r * (0.25 + f * 0.8), -alt * sin(f * PI * 0.62))
					brilho(n, p, r * (0.9 - f * 0.45), Color(0.35, 0.65, 1.0, 0.7 * (1.0 - f * 0.5) * a))
					ElemArt.circle(n, p, 2.0, Color(0.9, 0.97, 1.0, a))
				_anel(n, r * (0.6 + k * 1.6), Color(0.75, 0.9, 1.0, 0.7 * (1.0 - k)), 2.5)
			"natureza":
				for i in 5:
					var lp := PackedVector2Array()
					var base := _oval(r * 0.8, i * TAU / 5.0)
					for j in 10:
						var f := j / 9.0
						lp.append(base * (1.0 - f * 0.3) + Vector2(sin(f * 4.5 + i) * r * 0.55 * f, -alt * f * rng.randf_range(0.85, 1.0)))
					ElemArt.vine(n, lp, sobe, r * 0.22, i * 17 + n.seed_v % 31, a)
					SpellArt.thorn(n, lp[6], lp[6] + Vector2((i % 2 * 2 - 1) * r * 0.55, -r * 0.3), r * 0.2, Color(0.36, 0.5, 0.18, a))
			_:
				for i in 9:
					var y := -alt * i / 8.0
					var rr := r * (0.5 + i * 0.12)
					var t0: float = n.t * (11.0 - i * 0.4) + i
					var lp := PackedVector2Array()
					for j in 9:
						lp.append(Vector2(cos(t0 + j * 0.42) * rr, y + sin(t0 + j * 0.42) * rr * 0.3))
					n.draw_polyline(lp, Color(cor(el), 0.65 * a), 2.2, false)
				brilho(n, Vector2(0, -alt * 0.4), r * 1.8, Color(cor(el), 0.3 * a))
	SpellArt.fx(parent, pos, dur, desenho, soma)


## Magia de área: o círculo se abre, as colunas sobem em anel (alternando os elementos, nas
## fundidas) e a maior estoura no meio.
static func area(parent: Node, centro: Vector2, raio_px: float, els: Array, melhoria := 0) -> void:
	if parent == null or not parent.is_inside_tree() or els.is_empty():
		return
	var fundida := els.size() > 1
	circulo(parent, centro, raio_px, els, 1.9 if fundida else 1.5)
	if fundida:
		circulo(parent, centro, raio_px * 1.28, [els[1], els[0]], 1.7, 0.7)
	var tree := parent.get_tree()
	var q := (5 if SpellArt.MOBILE else 7) + melhoria / 2 + (2 if fundida else 0)
	var a0 := randf() * TAU
	for i in q:
		var el := str(els[i % els.size()])
		var p := centro + _oval(raio_px * randf_range(0.55, 0.85), a0 + i * TAU / q)
		tree.create_timer(0.32 + i * 0.065).timeout.connect(func():
			coluna(parent, p, el, randf_range(68.0, 96.0) * (1.15 if fundida else 1.0), 16.0)
			clarao(parent, p, el, 0.55, 8.0))
	tree.create_timer(0.42 + q * 0.065).timeout.connect(func():
		coluna(parent, centro, str(els[0]), 185.0 if fundida else 140.0, 34.0 if fundida else 26.0, 1.0)
		if fundida:
			coluna(parent, centro, str(els[1]), 150.0, 26.0, 1.0)
		for k in els.size():
			clarao(parent, centro, str(els[k]), 2.1 - 0.5 * k, 30.0 + 26.0 * k)
		marca(parent, centro, str(els[0]), raio_px * 0.8, 5.0)
		SpellArt.shake(parent, 7.0 if fundida else 4.0, 0.45))
