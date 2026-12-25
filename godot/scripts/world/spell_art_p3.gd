## Parte 3 de 6 de spell_art.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/spell_art_p2.gd"


# ------------------------------------------------------------ controle de grupo (magia 2)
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
	preload("res://scripts/world/golpes_fx.gd").area(parent, center, radius * RX, el)


# ------------------------------------------------------------ área (magia 6 e fusão 8)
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
	MagiaFx.area(parent, center, rx, els if not els.is_empty() else [el])
	tree.create_timer(0.4).timeout.connect(on_impact)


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
