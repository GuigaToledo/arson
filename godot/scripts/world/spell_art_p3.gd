## Parte 3 de 6 de spell_art.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/spell_art_p2.gd"


# ------------------------------------------------------------ controle de grupo (magia 2)
static func _cc_old(parent: Node, center: Vector2, radius: float, el: String) -> void:
	var rx := radius * RX
	var c := cor(el)
	match el:
		"fogo":  # Marca Ardente: o chão pega fogo
			# a runa acende e o chão pega fogo: chamas na borda e no meio
			fx(parent, center, 1.6, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 5.0)
				var a := 1.0 - maxf(0.0, k - 0.6) / 0.4
				for i in 14:
					var t := TAU * i / 14.0
					flame(n, Vector2(cos(t), sin(t) * 0.5) * rx, (34.0 + 12.0 * sin(i * 1.7)) * g, 9.0, n.t, i * 1.3, a)
				flames_in(n, rx * 0.6, 7, 46.0, n.t, g, a, n.seed_v))
			parts(parent, center, 40, 40.0, 1.2, 0.06, Color(1, 0.8, 0.3), Color(0.8, 0.1, 0), -90.0, 180.0)
		"lava":  # Poça de Lava borbulhando: magma de verdade, bolhas, fumaça e calor
			fxg(parent, center, 3.0, func(n: DrawFx, k: float):
				var a := minf(1.0, k * 6.0) * (1.0 - maxf(0.0, k - 0.8) / 0.2)
				var g := minf(1.0, k * 5.0)
				lava(n, Vector2.ZERO, rx * (0.55 + 0.45 * g), n.t, n.seed_v, a))
			fx(parent, center, 3.0, func(n: DrawFx, k: float):
				var a := minf(1.0, k * 6.0) * (1.0 - maxf(0.0, k - 0.8) / 0.2)
				_no(n, Vector2.ZERO, rx * 1.15, Color(1, 0.35, 0.05, 0.14 * a))
				flames_in(n, rx * 0.7, 4, 22.0, n.t, 1.0, a * 0.6, n.seed_v))
			parts(parent, center, 30, 30.0, 2.5, 0.04, Color(1, 0.7, 0.25), Color(0.5, 0.08, 0.0), -60.0, 180.0)
			parts(parent, center + Vector2(0, -20), 14, 18.0, 2.5, 0.16, Color(0.25, 0.22, 0.2, 0.35), Color(0.1, 0.1, 0.1, 0.0), -40.0, 30.0, Vector2.UP, false)
		"agua":  # Maré Sufocante: redemoinho
			fx(parent, center, 1.6, func(n: DrawFx, k: float):
				var a := 1.0 - k
				for i in 4:
					var r := rx * (0.3 + i * 0.22)
					var pts := PackedVector2Array()
					for j in 20:
						var t := k * 9.0 + i + j * 0.25
						pts.append(Vector2(cos(t) * r * (j / 20.0 + 0.3), sin(t) * r * 0.5 * (j / 20.0 + 0.3)))
					ElemArt.polyline(n, pts, Color(0.5, 0.8, 1, a * 0.8), 3.0, SpellArt.AA))
			parts(parent, center + Vector2(0, -10), 40, 120.0, 0.9, 0.045, Color(0.8, 0.95, 1), Color(0.2, 0.45, 1), 420.0, 60.0)
		"gelo":  # Congelar: cristais de gelo saem do chão
			fx(parent, center, 1.6, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 5.0)
				var a := 1.0 - maxf(0.0, k - 0.7) / 0.3
				var rng := RandomNumberGenerator.new()
				rng.seed = n.seed_v
				for i in 12:
					var p := Vector2(rng.randf_range(-1, 1) * rx * 0.8, rng.randf_range(-0.4, 0.4) * rx)
					var h := rng.randf_range(18, 40) * g
					poly(n, PackedVector2Array([p + Vector2(-5, 0), p + Vector2(0, -h), p + Vector2(5, 0)]), Color(0.75, 0.92, 1, 0.85 * a))
					n.draw_line(p, p + Vector2(0, -h), Color(1, 1, 1, a), 1.0)
				_no(n, Vector2.ZERO, rx, Color(0.8, 0.95, 1, 0.15 * a)))
		"vento":  # Rajada: lufadas para fora
			fx(parent, center, 0.7, func(n: DrawFx, k: float):
				for i in 12:
					var t := TAU * i / 12.0
					var d := Vector2(cos(t), sin(t) * 0.5)
					n.draw_line(d * rx * k * 0.6, d * rx * (0.3 + k), Color(0.85, 1, 0.95, 1.0 - k), 2.5, SpellArt.AA))
			parts(parent, center, 40, 260.0, 0.6, 0.05, Color(0.75, 0.7, 0.6), Color(0.5, 0.45, 0.4), 0.0, 180.0, Vector2.UP, false)
		"raio":  # Paralisia: campo elétrico que estala
			fx(parent, center, 1.2, func(n: DrawFx, k: float):
				_no(n, Vector2.ZERO, rx, Color(0.6, 0.6, 1, 0.12 * (1.0 - k)))
				for i in 6:
					var t := randf() * TAU
					var r := randf() * rx
					var p := Vector2(cos(t) * r, sin(t) * r * 0.5)
					jag(n, p, p + Vector2(randf_range(-20, 20), -randf_range(20, 50)), Color(0.85, 0.85, 1, 1.0 - k), 1.5, 4, 6.0))
		"terra":  # Tremor: rachaduras e pedras pulando
			shake(parent, 4.0, 0.4)
			fxg(parent, center, 1.2, func(n: DrawFx, k: float):
				var a := 1.0 - maxf(0.0, k - 0.6) / 0.4
				var rng := RandomNumberGenerator.new()
				rng.seed = n.seed_v
				for i in 8:
					var t := TAU * i / 8.0 + rng.randf() * 0.4
					var p := Vector2.ZERO
					var pts := PackedVector2Array([p])
					for j in 4:
						t += rng.randf_range(-0.5, 0.5)
						p += Vector2(cos(t), sin(t) * 0.5) * rx * 0.28 * minf(1.0, k * 4.0)
						pts.append(p)
					ElemArt.polyline(n, pts, Color(0.08, 0.06, 0.04, a), 3.0, SpellArt.AA))
			impact(parent, center, "terra", true)
		"natureza":  # Raízes brotam do chão
			fxn(parent, center, 3.0, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 4.0)
				var a := 1.0 - maxf(0.0, k - 0.85) / 0.15
				var rng := RandomNumberGenerator.new()
				rng.seed = n.seed_v
				for i in 10:
					var p := Vector2(rng.randf_range(-1, 1) * rx * 0.8, rng.randf_range(-0.4, 0.4) * rx)
					root(n, p, rng.randf_range(45, 80), rng.randf_range(-16, 16), g, Color(0.35, 0.25, 0.12, a).lerp(Color(0.3, 0.55, 0.18, a), rng.randf()), 5.0))
			parts(parent, center, 25, 70.0, 0.7, 0.05, Color(0.5, 0.4, 0.3), Color(0.3, 0.25, 0.2), 300.0, 60.0, Vector2.UP, false)
	_no(parent, center + Vector2(0, -20), c, 1.6, 1.0 + radius * 0.6, 0.6)


static func cc(parent: Node, center: Vector2, radius: float, el: String) -> void:
	if el == "natureza":
		preload("res://scripts/world/natureza_fx.gd").raizes(parent, center, radius)
		return
	if el == "raio":
		preload("res://scripts/world/raio_fx.gd").paralisia(parent, center, radius)
		return
	if el == "vento":
		preload("res://scripts/world/vento_fx.gd").rajada(parent, center, radius)
		return
	if el == "gelo":
		preload("res://scripts/world/gelo_fx.gd").congelar(parent, center, radius)
		return
	if el == "agua":
		preload("res://scripts/world/agua_fx.gd").mare(parent, center, radius)
		return
	if el == "lava":
		preload("res://scripts/world/lava_fx.gd").lago(parent, center, radius)
		return
	var rx := radius * RX
	MagiaFx.circulo(parent, center, rx, [el], 1.4)
	MagiaFx.marca(parent, center, el, rx * 0.75, 4.5)
	MagiaFx.clarao(parent, center, el, 1.2, 10.0)
	if AnimeArt.tem(el):
		AnimeArt.controle(parent, center, rx, el)  # desenho anime (world/anime_art.gd)
		return
	match el:
		"fogo", "lava":
			_cc_old(parent, center, radius, el)
		"agua":  # Maré Sufocante: redemoinho de água subindo e prendendo
			fxn(parent, center, 1.8, func(n: DrawFx, k: float):
				var a := minf(1.0, k * 4.0) * (1.0 - maxf(0.0, k - 0.75) / 0.25)
				for i in 5:
					var lp := PackedVector2Array()
					for j in 22:
						var f := j / 21.0
						var ang := n.t * (3.0 + i * 0.4) + f * 5.5 + i * 1.25
						var r := rx * (0.15 + f * 0.85) * (0.85 + 0.1 * i)
						lp.append(Vector2(cos(ang) * r, sin(ang) * r * 0.5 - (1.0 - f) * 26.0 * a))
					ElemArt.ribbon(n, lp, 1.0, 5.0 - i * 0.6, Color(0.25 + i * 0.1, 0.55 + i * 0.07, 1.0, 0.55 * a))
				for i in 12:
					var ang := n.t * 4.0 + i * 0.9
					var r := rx * (0.3 + 0.6 * fmod(i * 0.37, 1.0))
					ElemArt.circle(n, Vector2(cos(ang) * r, sin(ang) * r * 0.5 - 6.0), 2.0, Color(0.95, 1, 1, 0.8 * a)))
			for i in 4:
				var p := center + Vector2(randf_range(-1, 1) * rx * 0.6, randf_range(-0.3, 0.3) * rx)
				parent.get_tree().create_timer(0.2 + i * 0.25).timeout.connect(func(): splash(parent, p, 8, 70.0, Color(0.6, 0.85, 1.0, 0.9), 10.0))
		"gelo":  # Congelar: cristais de vários tamanhos brotando, névoa fria e flocos
			fxn(parent, center, 2.0, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 4.0)
				var a := 1.0 - maxf(0.0, k - 0.75) / 0.25
				var rng := _rs(n.seed_v)
				var arr := []
				for i in 18:
					var ang := rng.randf() * TAU
					var r := sqrt(rng.randf()) * rx * 0.9
					arr.append([Vector2(cos(ang) * r, sin(ang) * r * 0.5), rng.randf_range(10, 46) * (1.0 - r / rx * 0.5), rng.randf_range(3, 8), rng.randf_range(-0.55, 0.55), rng.randf() * 0.5])
				arr.sort_custom(func(p, q): return p[0].y < q[0].y)
				for e in arr:
					var gg := clampf((g - float(e[4])) / 0.5, 0.0, 1.0)
					ElemArt.shard(n, e[0], float(e[1]) * gg, float(e[2]), float(e[3]), a))
			cloud(parent, center, rx * 0.8, Color(0.88, 0.96, 1.0, 0.35), 8, 1.8, 10.0)
			fx(parent, center, 1.8, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v)
				for i in 14:
					var p := Vector2(rng.randf_range(-1, 1) * rx, -rng.randf_range(10, 70) + fmod(k * 60.0 + i * 13.0, 60.0))
					ElemArt.flake(n, p, rng.randf_range(2, 4), k * 4.0 + i, Color(1, 1, 1, 0.8 * (1.0 - k))))
		"vento":  # Rajada: fitas de vento girando para fora, levando poeira e folhas
			fx(parent, center, 0.9, func(n: DrawFx, k: float):
				var a := 1.0 - maxf(0.0, k - 0.5) / 0.5
				for i in 10:
					var ang := TAU * i / 10.0 + k * 1.5
					var d := Vector2(cos(ang), sin(ang) * 0.5).normalized()
					ElemArt.gust(n, d * rx * k * 0.5 + Vector2(0, -20), d.rotated(0.5), rx * (0.4 + k * 0.6), n.t, i * 2.3, 4.0, a, 1.0))
			debris(parent, center, "folha", 10, rx * 1.6, 1.0, 100.0)
			cloud(parent, center, rx * 0.7, Color(0.72, 0.66, 0.56, 0.35), 8, 0.9, 6.0)
		"raio":  # Paralisia: raios pulando entre pontos do chão e subindo, faíscas
			fx(parent, center, 1.3, func(n: DrawFx, k: float):
				var rng := _rs(n.seed_v + int(n.t * 14.0))
				for i in 4:
					var a := Vector2(rng.randf_range(-1, 1) * rx * 0.8, rng.randf_range(-0.4, 0.4) * rx)
					var b := a + Vector2(rng.randf_range(-40, 40), -rng.randf_range(20, 60))
					if i % 2 == 0:
						b = Vector2(rng.randf_range(-1, 1) * rx * 0.8, rng.randf_range(-0.4, 0.4) * rx)
					ElemArt.bolt(n, a, b, rng.randi(), 1.2, 1.0 - k * 0.7)
				for i in 6:
					ElemArt.star(n, Vector2(rng.randf_range(-1, 1) * rx, rng.randf_range(-0.5, 0.2) * rx), rng.randf_range(2, 5), Color(0.9, 0.9, 1, 1.0 - k), rng.randf() * TAU))
		"terra":  # Tremor: rachaduras fundas, estacas de pedra e poeira
			shake(parent, 4.0, 0.4)
			fxn(parent, center, 1.5, func(n: DrawFx, k: float):
				var a := 1.0 - maxf(0.0, k - 0.65) / 0.35
				var rng := _rs(n.seed_v)
				var g := minf(1.0, k * 4.0)
				for i in 7:
					var ang := TAU * i / 7.0 + rng.randf() * 0.4
					var p := Vector2.ZERO
					var pts := PackedVector2Array([p])
					for j in 5:
						ang += rng.randf_range(-0.5, 0.5)
						p += Vector2(cos(ang), sin(ang) * 0.5) * rx * 0.22 * g
						pts.append(p)
					ElemArt.ribbon(n, pts, 3.5, 0.5, Color(0.06, 0.04, 0.03, a))
					ElemArt.polyline(n, pts, Color(0.62, 0.52, 0.4, 0.5 * a), 1.0)
				var arr := []
				for i in 9:
					var ang := rng.randf() * TAU
					var r := sqrt(rng.randf()) * rx * 0.8
					arr.append([Vector2(cos(ang) * r, sin(ang) * r * 0.5), rng.randf_range(14, 34), rng.randf_range(4, 8), rng.randf_range(-0.4, 0.4)])
				arr.sort_custom(func(p, q): return p[0].y < q[0].y)
				for e in arr:
					ElemArt.shard(n, e[0], float(e[1]) * sin(minf(1.0, k * 3.0) * PI * 0.5), float(e[2]), float(e[3]), a, Color(0.5, 0.42, 0.34)))
			debris(parent, center, "pedra", 10, rx * 1.2, 1.0, 260.0)
			cloud(parent, center, rx * 0.9, Color(0.55, 0.46, 0.36, 0.45), 9, 1.4)
		"natureza":  # Raízes e cipós brotando, enrolando e soltando folhas
			fxn(parent, center, 3.0, func(n: DrawFx, k: float):
				var g := minf(1.0, k * 3.0)
				var a := 1.0 - maxf(0.0, k - 0.85) / 0.15
				var rng := _rs(n.seed_v)
				var arr := []
				for i in 9:
					var ang := rng.randf() * TAU
					var r := sqrt(rng.randf()) * rx * 0.8
					arr.append([Vector2(cos(ang) * r, sin(ang) * r * 0.5), rng.randf_range(40, 80), rng.randf_range(-1, 1), rng.randi()])
				arr.sort_custom(func(p, q): return p[0].y < q[0].y)
				for e in arr:
					var lp := PackedVector2Array()
					var b: Vector2 = e[0]
					for j in 12:
						var f := j / 11.0
						lp.append(b + Vector2(sin(f * 5.0 + float(e[2]) * 3.0 + n.t * 2.0) * 9.0 * f + float(e[2]) * f * 16.0, -float(e[1]) * f))
					ElemArt.vine(n, lp, g, 4.5, int(e[3]), a))
			debris(parent, center, "folha", 8, rx, 1.6, 90.0)
			cloud(parent, center, rx * 0.6, Color(0.45, 0.36, 0.25, 0.35), 5, 0.9)
		_:
			_cc_old(parent, center, radius, el)


# ------------------------------------------------------------ área (magia 6 e fusão 8)
## Desenha a área e chama on_impact quando o dano acontece (algumas caem do céu primeiro).
static func _area_old(parent: Node, center: Vector2, radius: float, el: String, on_impact: Callable, els := []) -> void:
	var rx := radius * RX
	var tree := parent.get_tree()
	var c := cor(el)
	var fused := els.size() > 1
	match el if not fused else "fus_" + str(els[0]):
		"fogo":  # Chuva de Fogo: várias bolas caem
			for i in 9:
				var p := center + Vector2(randf_range(-1, 1) * rx * 0.8, randf_range(-0.4, 0.4) * rx)
				var dl := randf_range(0.0, 0.5)
				tree.create_timer(dl).timeout.connect(func(): _fall(parent, p, Color(1, 0.55, 0.1), 0.35, "fogo"))
			tree.create_timer(0.6).timeout.connect(on_impact)
		"lava", "fus_fogo":  # Meteoro / Erupção
			if fused:
				# Erupção: gêiseres de lava saem do chão
				for i in 6:
					var p := center + Vector2(randf_range(-1, 1) * rx * 0.7, randf_range(-0.35, 0.35) * rx)
					tree.create_timer(i * 0.08).timeout.connect(func():
						parts(parent, p, 40, 380.0, 1.1, 0.07, Color(1, 0.75, 0.25), Color(0.5, 0.05, 0), 600.0, 15.0)
						_no(parent, p + Vector2(0, -30), Color(1, 0.45, 0.1), 2.0, 1.2, 0.6))
				cc(parent, center, radius, "lava")
				shake(parent, 6.0, 0.6)
				tree.create_timer(0.3).timeout.connect(on_impact)
			else:
				var hit := func():
					impact(parent, center, "lava", true)
					cc(parent, center, radius * 0.8, "lava")
					shake(parent, 6.0, 0.4)
					on_impact.call()
				SpellFx.meteor(parent, center, 0.6, radius, hit, Color(1, 0.4, 0.08))
		"agua":  # Dilúvio: chuva forte e poças
			fx(parent, center, 1.2, func(n: DrawFx, k: float):
				for i in 40:
					var p := Vector2(randf_range(-1, 1) * rx, randf_range(-0.5, 0.5) * rx)
					var y := -200 + fmod(k * 900 + i * 37, 200)
					n.draw_line(p + Vector2(4, y - 14), p + Vector2(0, y), Color(0.6, 0.8, 1, 0.6), 1.5)
				_no(n, Vector2.ZERO, rx, Color(0.3, 0.55, 1, 0.15 * k)))
			tree.create_timer(0.4).timeout.connect(func():
				for i in 6:
					impact(parent, center + Vector2(randf_range(-1, 1) * rx * 0.7, randf_range(-0.35, 0.35) * rx), "agua")
				on_impact.call())
		"gelo", "fus_agua":  # Nevasca / Tempestade de Granizo
			fx(parent, center, 1.5, func(n: DrawFx, k: float):
				for i in 45:
					var p := Vector2(randf_range(-1, 1) * rx, randf_range(-0.5, 0.5) * rx)
					var y := -180 + fmod(k * 500 + i * 41, 180)
					ElemArt.circle(n, p + Vector2(sin(k * 10 + i) * 6, y), 2.0 if not fused else 3.5, Color(1, 1, 1, 0.85))
				_no(n, Vector2.ZERO, rx, Color(0.85, 0.95, 1, 0.22 * k)))
			if fused:
				for i in 8:
					var p := center + Vector2(randf_range(-1, 1) * rx * 0.8, randf_range(-0.4, 0.4) * rx)
					tree.create_timer(randf_range(0, 0.6)).timeout.connect(func(): _fall(parent, p, Color(0.85, 0.95, 1), 0.3, "gelo"))
			tree.create_timer(0.5).timeout.connect(func():
				cc(parent, center, radius * 0.8, "gelo")
				on_impact.call())
		"vento", "fus_vento":  # Tornado / Furacão Elétrico
			fx(parent, center, 1.6, func(n: DrawFx, k: float):
				var a := minf(1.0, k * 5.0) * (1.0 - maxf(0, k - 0.75) / 0.25)
				for i in 14:
					var y := -i * 11.0
					var r := rx * (0.25 + i * 0.05)
					var t := k * 22.0 + i * 0.7
					ElemArt.arc(n, Vector2(sin(k * 6 + i * 0.3) * 6, y), r, t, t + 4.0, 20, Color(0.85, 1, 0.95, 0.55 * a), 2.5, SpellArt.AA)
					if fused and i % 4 == 0:
						jag(n, Vector2(cos(t) * r, y), Vector2(cos(t + 1) * r, y - 14), Color(0.8, 0.8, 1, a), 1.5, 3, 5.0))
			parts(parent, center, 50, 200.0, 1.2, 0.05, Color(0.75, 0.7, 0.6), Color(0.5, 0.45, 0.4), -60.0, 180.0, Vector2.UP, false)
			tree.create_timer(0.5).timeout.connect(on_impact)
		"raio":  # Tempestade de Raios caindo do céu
			for i in 7:
				var p := center + Vector2(randf_range(-1, 1) * rx * 0.8, randf_range(-0.4, 0.4) * rx)
				tree.create_timer(i * 0.09).timeout.connect(func():
					fx(parent, Vector2.ZERO, 0.3, func(n: DrawFx, k: float): jag(n, p + Vector2(randf_range(-40, 40), -420), p, Color(0.9, 0.9, 1, 1.0 - k), 3.0, 10, 18.0))
					_no(parent, p, Color(0.7, 0.7, 1), 2.5, 1.2, 0.3)
					parts(parent, p, 16, 150.0, 0.3, 0.04, Color(1, 1, 0.9), Color(0.5, 0.5, 1), 0.0))
			tree.create_timer(0.35).timeout.connect(on_impact)
		"terra", "fus_terra":  # Terremoto / Floresta Petrificada
			shake(parent, 9.0, 0.8)
			cc(parent, center, radius, "terra")
			if fused:
				fxn(parent, center, 2.2, func(n: DrawFx, k: float):
					var g := minf(1.0, k * 4.0)
					var al := 1.0 - maxf(0, k - 0.8) / 0.2
					var rng := RandomNumberGenerator.new()
					rng.seed = n.seed_v
					for i in 7:
						var p := Vector2(rng.randf_range(-1, 1) * rx * 0.75, rng.randf_range(-0.38, 0.38) * rx)
						var h := rng.randf_range(40, 70) * g
						n.draw_line(p, p + Vector2(0, -h), Color(0.45, 0.42, 0.4, al), 6.0, SpellArt.AA)
						for j in 3:
							n.draw_line(p + Vector2(0, -h * (0.5 + j * 0.2)), p + Vector2((j % 2 * 2 - 1) * 14 * g, -h * (0.7 + j * 0.15)), Color(0.5, 0.47, 0.44, al), 3.0, SpellArt.AA)
						ellipse(n, p + Vector2(0, -h), 12 * g, Color(0.35, 0.5, 0.25, 0.8 * al)))
			tree.create_timer(0.25).timeout.connect(on_impact)
		"natureza":  # Chuva de Espinhos
			fxn(parent, center, 1.0, func(n: DrawFx, k: float):
				for i in 24:
					var p := Vector2(randf_range(-1, 1) * rx, randf_range(-0.5, 0.5) * rx)
					var y := -220 + fmod(k * 700 + i * 53, 220)
					thorn(n, p + Vector2(3, y - 16), p + Vector2(0, y), 2.0, Color(0.3, 0.55, 0.18)))
			tree.create_timer(0.45).timeout.connect(func():
				cc(parent, center, radius * 0.7, "natureza")
				on_impact.call())
		_:
			impact(parent, center, el, true)
			on_impact.call()


static func area(parent: Node, center: Vector2, radius: float, el: String, on_impact: Callable, els := [], estagio: int = 1) -> void:
	on_impact = seguro(on_impact)
	var rx := radius * RX
	var tree := parent.get_tree()
	var fused := els.size() > 1
	if el == "fogo" and not fused:
		# Chuva de Fogo no visual novo; o dano continua em 0,6 s
		preload("res://scripts/world/fogo_fx.gd").chuva(parent, center, radius)
		tree.create_timer(0.6).timeout.connect(on_impact)
		return
	if el == "lava" and not fused:
		# Meteoro no visual novo; o dano continua em 0,6 s
		preload("res://scripts/world/lava_fx.gd").meteoro(parent, center, radius)
		tree.create_timer(0.6).timeout.connect(func():
			shake(parent, 7.0, 0.6)
			on_impact.call())
		return
	if el == "fogo" and fused:
		# Erupção: o cometa abre a cratera e o vulcão sobe; o dano continua em 0,6 s
		preload("res://scripts/world/magma_fx.gd").erupcao(parent, center, radius,
			func(forca: float, dur: float):
				if is_instance_valid(parent):
					shake(parent, forca, dur))
		tree.create_timer(0.6).timeout.connect(func():
			shake(parent, 9.0, 0.5)
			cc(parent, center, radius, "lava")
			on_impact.call())
		return
	if el == "agua" and fused:
		# Tempestade de Granizo: o dano vem quando a tromba congelada explode
		var granizo := preload("res://scripts/world/granizo_fx.gd")
		granizo.tempestade(parent, center, radius,
			func(forca: float, dur: float):
				if is_instance_valid(parent):
					shake(parent, forca, dur))
		tree.create_timer(granizo.BUM).timeout.connect(on_impact)
		return
	if el == "natureza" and not fused:
		# Espinhos Demoníacos no visual novo; o dano continua em 0,45 s
		preload("res://scripts/world/natureza_fx.gd").demoniacos(parent, center, radius)
		tree.create_timer(0.45).timeout.connect(on_impact)
		return
	if el == "terra" and fused:
		# Floresta Petrificada: o dano vem quando a floresta de pedra se parte
		var floresta := preload("res://scripts/world/floresta_fx.gd")
		floresta.floresta(parent, center, radius,
			func(forca: float, dur: float):
				if is_instance_valid(parent):
					shake(parent, forca, dur))
		tree.create_timer(floresta.BUM).timeout.connect(on_impact)
		return
	if el == "terra" and not fused:
		# Palmas da Terra: o dano vem quando as mãos batem
		var terra := preload("res://scripts/world/terra_fx.gd")
		terra.palmas(parent, center, radius)
		tree.create_timer(terra.GOLPE_PALMAS).timeout.connect(func():
			shake(parent, 9.0, 0.7)
			on_impact.call())
		return
	if el == "raio" and not fused:
		# Tempestade no visual novo; o dano continua em 0,35 s
		preload("res://scripts/world/raio_fx.gd").tempestade(parent, center, radius)
		tree.create_timer(0.35).timeout.connect(on_impact)
		return
	if el == "vento" and fused:
		# Furacão Elétrico: o dano vem com o raio gigante
		var tempestade := preload("res://scripts/world/tempestade_fx.gd")
		tempestade.furacao(parent, center, radius,
			func(forca: float, dur: float):
				if is_instance_valid(parent):
					shake(parent, forca, dur))
		tree.create_timer(tempestade.BUM).timeout.connect(on_impact)
		return
	if el == "vento" and not fused:
		# Tornado no visual novo; o dano continua em 0,5 s
		preload("res://scripts/world/vento_fx.gd").tornado(parent, center, radius)
		tree.create_timer(0.5).timeout.connect(on_impact)
		return
	if el == "gelo" and not fused:
		# Nevasca no visual novo; o dano continua em 0,5 s
		preload("res://scripts/world/gelo_fx.gd").nevasca(parent, center, radius)
		tree.create_timer(0.5).timeout.connect(on_impact)
		return
	if el == "agua" and not fused:
		# Dilúvio no visual novo; o dano continua em 0,4 s
		preload("res://scripts/world/agua_fx.gd").diluvio(parent, center, radius)
		tree.create_timer(0.4).timeout.connect(func():
			shake(parent, 6.0, 0.6)
			on_impact.call())
		return
	MagiaFx.area(parent, center, rx, els if not els.is_empty() else [el], boost)
	# Estágio visual da área (B3): acompanha o tamanho da área
	estagio_overlay(parent, center, el, estagio)
	if not AnimeArt.tem(el):
		_area_old(parent, center, radius, el, on_impact, els)
		return
	# desenho anime (world/anime_art.gd); nas misturas vale o elemento forte do pilar, somado ao segundo
	var art := el
	var fase0 := 0.0
	if fused:
		match el:
			"fogo":
				art = "lava"  # Erupção: a lava já sai do chão, sem meteoro caindo
				fase0 = 0.42
			"agua":
				art = "gelo"  # Tempestade de Granizo
			"vento":
				AnimeArt.area(parent, center, rx, "raio", estagio)  # Furacão Elétrico
			"natureza", "terra":
				art = "terra"
				AnimeArt.area(parent, center, rx, "natureza", estagio)  # Floresta Petrificada
	AnimeArt.area(parent, center, rx, art, estagio, fase0)
	# tempos de impacto (os mesmos de antes; o dano não muda)
	match art:
		"fogo":
			tree.create_timer(0.6).timeout.connect(on_impact)
		"lava":
			if fused:
				cc(parent, center, radius, "lava")
				tree.create_timer(0.3).timeout.connect(on_impact)
			else:
				tree.create_timer(0.6).timeout.connect(func():
					impact(parent, center, "lava", true)
					cc(parent, center, radius * 0.8, "lava")
					on_impact.call())
		"agua":
			tree.create_timer(0.4).timeout.connect(on_impact)
		"gelo":
			tree.create_timer(0.5).timeout.connect(func():
				cc(parent, center, radius * 0.8, "gelo")
				on_impact.call())
		"vento":
			tree.create_timer(0.5).timeout.connect(on_impact)
		"raio":
			tree.create_timer(0.35).timeout.connect(on_impact)
		"terra":
			cc(parent, center, radius, "terra")
			tree.create_timer(0.25).timeout.connect(on_impact)
		"natureza":
			tree.create_timer(0.45).timeout.connect(func():
				cc(parent, center, radius * 0.7, "natureza")
				on_impact.call())


## Polígono seguro: pula os sem área (ex.: espinho com altura 0) e conserta os torcidos (capa de lado).
static func poly(n: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	var area := 0.0
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		area += a.x * b.y - b.x * a.y
	if absf(area) < 1.0:
		return
	if pts.size() > 3 and not _convex(pts) and Geometry2D.triangulate_polygon(pts).is_empty():
		pts = Geometry2D.convex_hull(pts)
		if pts.size() < 4:
			return
	ElemArt.poly(n, pts, col)


## Chamado pelo Perf a cada medição: quanto mais lento o jogo, mais espaçado o redesenho.
static func adaptar(fps: float) -> void:
	PASSO = PASSO_BASE * (1.0 if fps >= 45.0 else (1.5 if fps >= 30.0 else (2.2 if fps >= 18.0 else 3.2)))
