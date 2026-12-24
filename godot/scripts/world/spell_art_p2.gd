## Parte 2 de 6 de spell_art.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/spell_art_p1.gd"


static func cor(el: String) -> Color:
	return Spellbook.ELEMENTS[el].cor if Spellbook.ELEMENTS.has(el) else Color.WHITE


# ------------------------------------------------------------ fogo e lava animados
## Uma chama: língua com base arredondada, corpo que ondula e ponta que dança, em 4 camadas
## (vermelho escuro por fora, laranja, amarelo e um miolo quase branco perto da base).
## Cada chama tem o próprio ritmo (sd): altura pulsa irregular, inclina com o "vento" e
## às vezes solta um fiapo de fogo que sobe e some. Desenhada em triângulos (nunca falha).
static func flame(n: CanvasItem, base: Vector2, h: float, w: float, t: float, sd: float, a := 1.0) -> void:
	if h < 2.0 or a <= 0.01:
		return
	var f1 := 4.7 + fmod(absf(sd) * 1.37, 3.0)
	var hh := h * (0.8 + 0.14 * sin(t * f1 + sd) + 0.08 * sin(t * 13.3 + sd * 2.1) + 0.05 * sin(t * 23.0 + sd * 4.0))
	var lean := sin(t * 1.9 + sd) * 0.22 + sin(t * 6.1 + sd * 3.0) * 0.1
	var cols := [Color(0.7, 0.08, 0.02, 0.42 * a), Color(1.0, 0.36, 0.05, 0.62 * a), Color(1.0, 0.7, 0.18, 0.8 * a), Color(1.0, 0.95, 0.72, 0.9 * a)]
	var ks := [1.0, 0.8, 0.56, 0.32]
	for layer in 4:
		var k: float = ks[layer]
		var lh := hh * (k if layer < 3 else 0.4)
		var lw := w * (k * 0.9 + 0.1)
		var col: Color = cols[layer]
		var L := PackedVector2Array()
		var R := PackedVector2Array()
		for i in 10:
			var f := i / 9.0
			var wig := sin(f * 4.2 - t * 9.0 + sd) * lw * 0.28 * f
			var cx := lean * lh * f * f + wig
			var hw := lw * pow(sin(pow(f, 0.62) * PI), 0.85) * (1.0 - 0.3 * f)
			if f < 0.12:
				hw = lerpf(lw * 0.55, hw, f / 0.12)
			var y := -lh * f
			L.append(base + Vector2(cx - hw, y))
			R.append(base + Vector2(cx + hw, y))
		# base arredondada (leque) + corpo (faixa), tudo numa chamada só de triângulos
		var pts := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 10:
			pts.append(L[i])
			pts.append(R[i])
		for i in 9:
			var o := i * 2
			idx.append_array(PackedInt32Array([o, o + 2, o + 3, o, o + 3, o + 1]))
		var c0 := pts.size()
		pts.append(base)
		var bc := base + Vector2(0, lw * 0.12)
		for j in 5:
			var an := PI * j / 4.0
			pts.append(bc + Vector2(cos(an) * lw * 0.55, sin(an) * lw * 0.22))
		for j in 4:
			idx.append_array(PackedInt32Array([c0, c0 + 1 + j, c0 + 2 + j]))
		var cols_v := PackedColorArray()
		cols_v.resize(pts.size())
		cols_v.fill(col)
		ElemArt.emit(n, idx, pts, cols_v)
	# fiapo que se solta da ponta e sobe
	var ph := fmod(t * (1.3 + fmod(absf(sd), 0.7)) + absf(sd) * 0.31, 1.0)
	if ph > 0.35:
		var q := (ph - 0.35) / 0.65
		var wp := base + Vector2(lean * hh + sin(t * 5.0 + sd) * w * 0.3, -hh * (0.85 + q * 0.8))
		var ws := w * 0.45 * (1.0 - q)
		var wc := Color(1, 0.5 + 0.3 * (1.0 - q), 0.1, 0.7 * a * (1.0 - q))
		var wcs := PackedColorArray([wc, wc, wc])
		n.draw_primitive(PackedVector2Array([wp + Vector2(-ws, 0), wp + Vector2(0, -ws * 2.4), wp + Vector2(ws, 0)]), wcs, PackedVector2Array())
		n.draw_primitive(PackedVector2Array([wp + Vector2(-ws, 0), wp + Vector2(ws, 0), wp + Vector2(0, ws * 0.8)]), wcs, PackedVector2Array())


## Polígono de pedra irregular (mesmo formato para a mesma semente).
static func rock(n: CanvasItem, c: Vector2, r: float, col: Color, sd: int, rot := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 7:
		var a := TAU * i / 7.0 + rot
		var h := fposmod(sin(float(sd) * 12.9898 + i * 78.233) * 43758.5453, 1.0)
		pts.append(c + Vector2(cos(a), sin(a)) * r * (0.7 + h * 0.35))
	SpellArt.poly(n, pts, col)
	ElemArt.polyline(n, pts + PackedVector2Array([pts[0]]), col.darkened(0.45), 1.2, SpellArt.AA)
	n.draw_line(c + Vector2(-r * 0.3, -r * 0.4), c + Vector2(r * 0.25, -r * 0.5), col.lightened(0.35), 1.2)


## Respingo de lava: gotas em arco que caem e deixam pingos no chão.
static func lava_splash(parent: Node, pos: Vector2, count: int, spread: float) -> void:
	var drops := []
	for i in count:
		drops.append([Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * spread, randf_range(30, 80), randf_range(2.5, 5.0)])
	fxn(parent, pos, 0.7, func(n: DrawFx, k: float):
		for d in drops:
			var p: Vector2 = d[0] * k + Vector2(0, -sin(k * PI) * d[1] - 30.0 * (1.0 - k))
			ElemArt.circle(n, p, d[2], Color(0.95, 0.35, 0.05))
			ElemArt.circle(n, p + Vector2(-1, -1), d[2] * 0.5, Color(1, 0.85, 0.4)))
	parent.get_tree().create_timer(0.7).timeout.connect(func():
		if not is_instance_valid(parent):
			return
		for d in drops:
			var at: Vector2 = pos + d[0]
			var sz: float = d[2]
			fxg(parent, at, 2.5, func(n: DrawFx, k: float):
				n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
				ElemArt.circle(n, Vector2.ZERO, sz * 1.6, Color(0.15, 0.05, 0.03, 0.8 * (1.0 - k)))
				ElemArt.circle(n, Vector2.ZERO, sz * 1.1, Color(1, 0.4 * (1.0 - k) + 0.1, 0.05, 1.0 - k))
				n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)))


## Fogo de verdade num pedaço de chão: mistura chamas altas e finas, médias, baixas e largas,
## fiapos e faíscas, cada uma com seu ritmo, de trás para a frente (as da frente por cima).
## g = quanto já cresceu (0..1), rx = raio em px.
static func flames_in(n: CanvasItem, rx: float, count: int, h: float, t: float, g: float, a: float, sd: int) -> void:
	if Settings.legado() <= 3:
		count = maxi(2, int(count * 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var arr := []
	var tot := count + int(count * 0.6) + 2
	for i in tot:
		var ang := rng.randf() * TAU
		var r := sqrt(rng.randf()) * rx
		var kind := rng.randi() % 3
		var hk: float = [rng.randf_range(1.1, 1.5), rng.randf_range(0.7, 0.95), rng.randf_range(0.35, 0.55)][kind]
		var wk: float = [rng.randf_range(4.5, 6.5), rng.randf_range(7.0, 10.0), rng.randf_range(11.0, 16.0)][kind]
		# mais altas no meio, mais baixas na borda
		hk *= 1.0 - 0.45 * (r / maxf(1.0, rx))
		arr.append([Vector2(cos(ang) * r, sin(ang) * r * 0.5), hk, wk, rng.randf() * 20.0, rng.randf_range(0.0, 0.6)])
	arr.sort_custom(func(p, q): return p[0].y < q[0].y)
	for e in arr:
		# cada chama nasce num tempo diferente (o fogo "pega" aos poucos)
		var gg := clampf((g - float(e[4]) * 0.5) / 0.5, 0.0, 1.0) if g < 1.0 else 1.0
		flame(n, e[0], h * float(e[1]) * gg, float(e[2]) * (0.6 + 0.4 * gg), t, float(e[3]), a)
	# faíscas subindo em zigue-zague
	for i in int(count * 0.8) + 2:
		var f := fmod(t * rng.randf_range(0.6, 1.1) + rng.randf(), 1.0)
		var p0 := Vector2(rng.randf_range(-1, 1) * rx * 0.8, rng.randf_range(-0.4, 0.4) * rx)
		var p := p0 + Vector2(sin(t * 7.0 + i) * 5.0, -h * (0.6 + f * 1.4))
		var sc := Color(1, 0.8, 0.35, a * (1.0 - f))
		n.draw_line(p, p + Vector2(sin(t * 9.0 + i) * 2.0, 3.5), sc, 1.4)


## Chão pegando fogo por um tempo.
static func fire_patch(parent: Node, pos: Vector2, rx: float, dur: float, count := 6) -> void:
	fx(parent, pos, dur, func(n: DrawFx, k: float):
		var g := minf(1.0, k * 6.0)
		var a := 1.0 - maxf(0.0, k - 0.65) / 0.35
		_no(n, Vector2.ZERO, rx * 1.1, Color(1, 0.3, 0.05, 0.12 * a))
		flames_in(n, rx, count, 34.0, n.t, g, a, n.seed_v))
	parts(parent, pos + Vector2(0, -10), int(6 + rx * 0.1), 30.0, 1.3, 0.04, Color(1, 0.75, 0.3), Color(0.6, 0.1, 0.0), -70.0, 40.0)


## Impacto no alvo, na cara do elemento.
static func _impact_old(parent: Node, pos: Vector2, el: String, big := false) -> void:
	var c := cor(el)
	var s := 1.6 if big else 1.0
	match el:
		"fogo":
			parts(parent, pos + Vector2(0, -40), int(30 * s), 120.0, 0.6, 0.07, Color(1, 0.85, 0.4), Color(0.8, 0.1, 0.0), -80.0)
			fire_patch(parent, pos, 26.0 * s, 0.9, int(4 * s))
		"lava":
			parts(parent, pos + Vector2(0, -36), int(14 * s), 150.0, 0.8, 0.05, Color(1, 0.6, 0.15), Color(0.4, 0.05, 0.0), 420.0, 70.0)
			lava_splash(parent, pos, int(7 * s), 40.0 * s)
		"agua":
			parts(parent, pos + Vector2(0, -36), int(30 * s), 160.0, 0.7, 0.045, Color(0.8, 0.95, 1), Color(0.2, 0.45, 1), 520.0, 70.0)
			fx(parent, pos, 0.5, func(n: DrawFx, k: float): _no(n, Vector2.ZERO, 10 + 30 * k * s, Color(0.6, 0.85, 1, 1.0 - k), false, 2.0))
		"gelo": parts(parent, pos + Vector2(0, -36), int(24 * s), 130.0, 0.7, 0.05, Color(1, 1, 1), Color(0.6, 0.85, 1), 380.0, 90.0)
		"vento": fx(parent, pos + Vector2(0, -36), 0.4, func(n: DrawFx, k: float):
			for i in 3:
				ElemArt.arc(n, Vector2.ZERO, (10 + i * 8) * (0.5 + k) * s, k * 6 + i, k * 6 + i + 2.2, 14, Color(0.85, 1, 0.95, 1.0 - k), 2.0, SpellArt.AA))
		"terra":
			parts(parent, pos + Vector2(0, -30), int(20 * s), 150.0, 0.7, 0.06, Color(0.6, 0.5, 0.4), Color(0.35, 0.3, 0.25), 520.0, 80.0, Vector2.UP, false)
			for i in int(4 * s):
				var off := Vector2(randf_range(-14, 14), 0)
				var sd := randi()
				fxn(parent, pos + off, 0.7, func(n: DrawFx, k: float):
					var h := sin(k * PI) * 26.0
					rock(n, Vector2(off.x * k * 2.0, -h - 6), 3.5, Color(0.45, 0.38, 0.3), sd, k * 9.0))
		"natureza": parts(parent, pos + Vector2(0, -36), int(16 * s), 110.0, 0.6, 0.05, Color(0.6, 0.9, 0.35), Color(0.2, 0.45, 0.1), 300.0)
		"raio": parts(parent, pos + Vector2(0, -40), int(26 * s), 200.0, 0.3, 0.04, Color(1, 1, 0.9), Color(0.5, 0.5, 1), 0.0)
	_no(parent, pos + Vector2(0, -36), c, 1.4 * s, 0.9 * s, 0.4)


# ================================================================ efeitos novos dos elementos
# Mesma ideia do fogo: vários formatos, tamanhos e ritmos somados, sem marcas no chão.
# Fogo e lava continuam nas versões _old (já refeitas).

static func _rs(sd: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	return r


## Respingo em coroa: gotas de tamanhos diferentes em arco, com gravidade.
static func splash(parent: Node, pos: Vector2, count: int, spread: float, col := Color(0.6, 0.85, 1.0, 0.9), h := 30.0, life := 0.65) -> void:
	if Settings.legado() <= 3:
		count = maxi(3, int(count * 0.6))
	fxn(parent, pos, life, func(n: DrawFx, k: float):
		var rng := _rs(n.seed_v)
		var tt := k * life
		for i in count:
			var v := Vector2(rng.randf_range(-1, 1) * spread, rng.randf_range(-0.4, 0.4) * spread * 0.5 - rng.randf_range(120, 260))
			var p0 := Vector2(rng.randf_range(-6, 6), -h)
			var g := 620.0
			var p := p0 + v * tt + Vector2(0, 0.5 * g * tt * tt)
			if p.y > 4.0:
				continue
			ElemArt.drop(n, p, v + Vector2(0, g * tt), rng.randf_range(1.6, 3.6), Color(col, col.a * (1.0 - k * 0.6)))
		if k < 0.35:
			var q := k / 0.35
			for i in 10:
				var a := TAU * i / 10.0
				var b := Vector2(cos(a), sin(a) * 0.5) * (10.0 + 18.0 * q)
				ElemArt.ribbon(n, PackedVector2Array([b, b + Vector2(cos(a) * 4.0, -16.0 * (1.0 - q) - 4.0)]), 2.2, 0.4, Color(0.75, 0.92, 1.0, 0.7 * (1.0 - q))))


static func _debris_draw(n: DrawFx, k: float, kind: String, count: int, spread: float, life: float, up: float) -> void:
	var rng := _rs(n.seed_v)
	var tt := k * life
	for i in count:
		var v := Vector2(rng.randf_range(-1, 1) * spread, -rng.randf_range(up * 0.5, up))
		var g := 120.0 if kind == "folha" else 640.0
		var p := Vector2(0, -30) + v * tt + Vector2(0, 0.5 * g * tt * tt)
		if kind == "folha":
			p.x += sin(tt * 7.0 + i) * 14.0
		if p.y > 2.0:
			p.y = 2.0
		var rot := rng.randf() * TAU + tt * rng.randf_range(-12, 12)
		var sz := rng.randf_range(0.6, 1.4)
		var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
		match kind:
			"gelo":
				ElemArt.shard(n, p, 10.0 * sz, 3.0 * sz, rot, a)
			"pedra":
				ElemArt.boulder(n, p, 4.5 * sz, rng.randi(), rot, Color(0.46, 0.39, 0.31), a)
			"folha":
				ElemArt.leaf(n, p, Vector2.from_angle(rot), 4.5 * sz, Color(0.32, 0.62, 0.2, a).lerp(Color(0.62, 0.72, 0.22, a), rng.randf()))
			"lasca":
				ElemArt.fan(n, PackedVector2Array([p, p + Vector2.from_angle(rot) * 7.0 * sz, p + Vector2.from_angle(rot + 2.4) * 3.0 * sz]), Color(0.55, 0.45, 0.28, a))


## Pedaços que voam e caem (gelo, pedra, folhas, lascas).
static func debris(parent: Node, pos: Vector2, kind: String, count: int, spread: float, life := 0.9, up := 220.0) -> void:
	if Settings.legado() <= 3:
		count = maxi(2, int(count * 0.6))
	fxn(parent, pos, life, func(n: DrawFx, k: float): _debris_draw(n, k, kind, count, spread, life, up))


## Nuvem de poeira, névoa ou vapor que se espalha e some.
static func cloud(parent: Node, pos: Vector2, rx: float, col: Color, count := 7, life := 1.2, rise := 18.0) -> void:
	if Settings.legado() <= 3:
		count = maxi(2, count / 2)
	fxn(parent, pos, life, func(n: DrawFx, k: float):
		var rng := _rs(n.seed_v)
		for i in count:
			var p := Vector2(rng.randf_range(-1, 1) * rx, rng.randf_range(-0.45, 0.45) * rx) * (0.5 + k * 0.7) + Vector2(0, -rise * k - 8.0)
			var r := rng.randf_range(10, 20) * (0.6 + k * 0.9)
			ElemArt.puff(n, p, r, Color(col, col.a * sin(minf(1.0, k * 1.4) * PI))))


static func impact(parent: Node, pos: Vector2, el: String, big := false) -> void:
	if el == "morte" or el == "lasca":      # o desenho do impacto já vem com a lança
		return
	if el == "raio":
		preload("res://scripts/world/raio_fx.gd").impacto(parent, pos, big)
		return
	if el == "vento":
		preload("res://scripts/world/vento_fx.gd").explosao(parent, pos, big)
		return
	if el == "gelo":
		preload("res://scripts/world/gelo_fx.gd").explosao(parent, pos, big)
		return
	if el == "agua":
		preload("res://scripts/world/agua_fx.gd").explosao(parent, pos, big)
		return
	if el == "lava":
		preload("res://scripts/world/lava_fx.gd").explosao(parent, pos, big)
		return
	if el == "fogo":
		preload("res://scripts/world/fogo_fx.gd").explosao(parent, pos, big)
		return
	var s := 1.6 if big else 1.0
	if Spellbook.ELEMENTS.has(el):
		MagiaFx.clarao(parent, pos, el, 1.45 if big else 0.8)
		if big:
			MagiaFx.marca(parent, pos, el, 52.0, 4.0)
	match el:
		"fogo", "lava":
			_impact_old(parent, pos, el, big)
		"agua":
			splash(parent, pos, int(14 * s), 110.0 * s)
			cloud(parent, pos, 16.0 * s, Color(0.85, 0.93, 1.0, 0.25), 4, 0.7)
		"gelo":
			debris(parent, pos, "gelo", int(9 * s), 120.0 * s, 0.8, 200.0)
			cloud(parent, pos + Vector2(0, -20), 18.0 * s, Color(0.9, 0.97, 1.0, 0.35), 5, 0.9)
			fx(parent, pos + Vector2(0, -36), 0.6, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v)
				for i in 8:
					var a := rng.randf() * TAU
					ElemArt.flake(n, Vector2(cos(a), sin(a)) * (8.0 + 30.0 * k) * s, rng.randf_range(2.5, 4.5), a + k * 3.0, Color(1, 1, 1, 1.0 - k)))
		"vento":
			fx(parent, pos + Vector2(0, -36), 0.5, func(n: DrawFx, k: float):
				for i in 4:
					var a := i * TAU / 4.0 + k * 4.0
					ElemArt.gust(n, Vector2.from_angle(a) * 6.0, Vector2.from_angle(a + 1.3), 40.0 * s * (0.4 + k), n.t, i * 1.7, 3.5 * s, 1.0 - k))
			debris(parent, pos, "folha", int(5 * s), 140.0, 0.8, 120.0)
			cloud(parent, pos, 14.0 * s, Color(0.75, 0.7, 0.6, 0.25), 4, 0.6)
		"terra":
			debris(parent, pos, "pedra", int(6 * s), 110.0 * s, 0.85, 240.0)
			cloud(parent, pos, 22.0 * s, Color(0.55, 0.46, 0.36, 0.45), 6, 1.0)
		"natureza":
			debris(parent, pos, "folha", int(9 * s), 120.0 * s, 1.1, 160.0)
			debris(parent, pos, "lasca", int(4 * s), 90.0, 0.6, 140.0)
		"raio":
			fx(parent, pos + Vector2(0, -40), 0.28, func(n: DrawFx, k: float):
				for i in 4:
					var a := n.seed_v % 7 + i * TAU / 4.0
					ElemArt.bolt(n, Vector2.ZERO, Vector2.from_angle(a) * (24.0 + 20.0 * s), n.seed_v + i, 1.4, 1.0 - k))
			parts(parent, pos + Vector2(0, -40), int(14 * s), 220.0, 0.25, 0.03, Color(1, 1, 0.95), Color(0.6, 0.6, 1), 0.0)
		_:
			fx(parent, pos + Vector2(0, -40), 0.6, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v)
				for i in 7:
					var a := rng.randf() * TAU
					ElemArt.star(n, Vector2.from_angle(a) * 26.0 * k * s, rng.randf_range(3, 7) * (1.0 - k), Color(1, 0.95, 0.7, 1.0 - k), k * 3.0))


## Algo caindo do céu (bola de fogo, granizo) com explosão.
static func _fall(parent: Node, p: Vector2, col: Color, dur: float, el: String) -> void:
	var f: DrawFx = fx(parent, p, dur, func(n: DrawFx, k: float):
		var q := Vector2(60, -380) * (1.0 - k)
		if el == "fogo":
			n.draw_set_transform(q, Vector2(60, -380).angle() + PI * 0.5, Vector2.ONE)
			for j in 3:
				flame(n, Vector2((j - 1) * 4.0, 2.0), 30.0 - absf(j - 1) * 9.0, 7.0, n.t, j * 1.7)
			n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		n.draw_line(q + Vector2(30, -190) * 0.2, q, Color(col, 0.4), 6.0, SpellArt.AA)
		ElemArt.circle(n, q, 7, col)
		ElemArt.circle(n, q, 3.5, Color(1, 1, 0.9)))
	f.tree_exited.connect(func():
		if is_instance_valid(parent):
			impact(parent, p, el))


## Raiz/trepadeira crescendo: curva de `base` até altura h (k = quanto já cresceu).
static func root(n: CanvasItem, base: Vector2, h: float, bend: float, k: float, col: Color, w := 3.0) -> void:
	var pts := PackedVector2Array()
	var steps := 8
	for i in steps + 1:
		var f := float(i) / steps * k
		pts.append(base + Vector2(sin(f * 3.0) * bend * f, -h * f))
	if pts.size() > 1:
		ElemArt.polyline(n, pts, col.darkened(0.3), w + 1.5, SpellArt.AA)
		ElemArt.polyline(n, pts, col, w, SpellArt.AA)
		for i in range(2, pts.size(), 2):
			thorn(n, pts[i], pts[i] + Vector2(5 if i % 4 == 0 else -5, -2), 1.3, col.lightened(0.25))


## Lava: crosta escura rachada por cima de magma que se mexe, veios brilhando e bolhas estourando.
static func lava(n: CanvasItem, c: Vector2, rx: float, t: float, sd: int, a := 1.0, ry_k := 0.5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var edge := PackedVector2Array()
	var molten := PackedVector2Array()
	var ph := rng.randf() * TAU
	# poças grandes: mais recortadas e com mais detalhes (sem virar uma placa lisa)
	var grande := clampf(rx / 60.0, 1.0, 1.6 if MOBILE else 2.1)
	var lados := clampi(int(rx / 6.0), 20, 34)
	for i in lados:
		var ang := TAU * i / lados
		var wob := 1.0 + 0.1 * sin(ang * 3.0 + ph) + 0.06 * sin(ang * 7.0 + ph * 2.0) + (0.05 * sin(ang * 13.0 + ph * 3.0) if lados > 30 else 0.0)
		edge.append(c + Vector2(cos(ang), sin(ang) * ry_k) * rx * wob)
		var mw := wob * (0.82 + 0.05 * sin(t * 2.0 + ang * 4.0) + 0.03 * sin(ang * 11.0 - t))
		molten.append(c + Vector2(cos(ang), sin(ang) * ry_k) * rx * mw)
	ElemArt.poly(n, edge, Color(0.13, 0.04, 0.025, 0.92 * a))
	ElemArt.poly(n, molten, Color(0.72, 0.15, 0.015, 0.95 * a))
	# manchas de magma mais quente deslizando (luz macia, sem contorno duro)
	var macio := LightKit.radial()
	for i in int(7 * grande):
		var ang := rng.randf() * TAU + t * (0.25 + rng.randf() * 0.3)
		var r := sqrt(rng.randf()) * 0.62 * rx
		var p := c + Vector2(cos(ang) * r, sin(ang) * r * ry_k)
		var rr := rx * rng.randf_range(0.2, 0.34) / sqrt(grande)
		n.draw_texture_rect(macio, Rect2(p - Vector2(rr, rr * ry_k), Vector2(rr, rr * ry_k) * 2.0), false, Color(1, 0.55 + 0.2 * sin(t * 3.0 + i), 0.08, 0.95 * a))
	# placas de crosta boiando
	for i in int(5 * grande * 1.8):
		var ang := rng.randf() * TAU + t * 0.15
		var r := sqrt(rng.randf()) * 0.74 * rx
		var p := c + Vector2(cos(ang) * r, sin(ang) * r * ry_k)
		var sz := rx * rng.randf_range(0.07, 0.15) / sqrt(grande)
		var pl := PackedVector2Array()
		for j in 5:
			var b := TAU * j / 5.0 + rng.randf() * 0.6
			pl.append(p + Vector2(cos(b), sin(b) * ry_k) * sz * rng.randf_range(0.7, 1.2))
		ElemArt.poly(n, pl, Color(0.22, 0.07, 0.04, 0.9 * a))
	# veios brilhando
	for i in int(4 * grande * 1.5):
		var p0 := c + Vector2(rng.randf_range(-0.6, 0.6) * rx, rng.randf_range(-0.25, 0.25) * rx)
		var pts := PackedVector2Array([p0])
		for j in 3:
			p0 += Vector2(rng.randf_range(-0.25, 0.25) * rx, rng.randf_range(-0.1, 0.1) * rx) / sqrt(grande)
			pts.append(p0)
		ElemArt.polyline(n, pts, Color(1, 0.9, 0.45, (0.5 + 0.5 * sin(t * 4.0 + i)) * a), 2.0)
	# bolhas que incham e estouram
	for i in 5:
		var p := c + Vector2(rng.randf_range(-0.55, 0.55) * rx, rng.randf_range(-0.22, 0.22) * rx)
		var b := fmod(t * (0.8 + rng.randf() * 0.6) + rng.randf(), 1.0)
		if b < 0.75:
			ElemArt.circle(n, p + Vector2(0, -b * 4.0), 2.0 + b * 6.0, Color(1, 0.55 + b * 0.35, 0.15, a))
			ElemArt.arc(n, p + Vector2(-1, -b * 4.0 - 1), 1.5 + b * 4.0, PI * 1.1, PI * 1.6, 6, Color(1, 1, 0.8, 0.7 * a), 1.2)
		else:
			var q := (b - 0.75) / 0.25
			for j in 4:
				var d := Vector2(cos(j * 1.6 + i), -1.0).normalized() * q * 14.0
				ElemArt.circle(n, p + d + Vector2(0, q * q * 10.0), 1.8 * (1.0 - q), Color(1, 0.7, 0.2, a))
