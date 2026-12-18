class_name GroundDecals
extends Node2D
const Settings := preload("res://scripts/game/settings.gd")
## Visual Factory, vegetação e detalhes do chão: tufos de grama, florzinhas, folhas caídas,
## gravetos, pedrinhas, musgo, raízes e grama seca, espalhados conforme o tipo de chão.
## Nada vai em cima de casas, portas ou no meio das estradas (só nas beiras).
## Um nó por pedaço do mapa (não processa nada por quadro). Cada pedaço vira uma malha única,
## montada uma vez: um desenho por pedaço, em vez de milhares de peças soltas.

const CHUNK := 6  # pedaços menores: o que está fora da tela não é desenhado
const AREA := Rect2i(260, 290, 60, 90)
var map: WorldMap
var cx := 0
var cy := 0
var dens := 1.0
var _malha: ArrayMesh
var _vs := PackedVector2Array()
var _cs := PackedColorArray()


static func build(parent: Node, m: WorldMap) -> Node2D:
	var root := Node2D.new()
	root.name = "DetalhesDoChao"
	root.z_index = -2
	root.z_as_relative = false
	parent.add_child(root)
	# no celular os detalhes ficam sempre escondidos (on_quality): nem monta, poupa memória e carga
	if Settings.is_mobile():
		return root
	var d := 1.0
	# detalhes soltos só dentro da cidade (no mundo aberto a vegetação já cobre o chão)
	for y in range(AREA.position.y, AREA.end.y, CHUNK):
		for x in range(AREA.position.x, AREA.end.x, CHUNK):
			var g := GroundDecals.new()
			g.map = m
			g.cx = x
			g.cy = y
			g.dens = d
			# só as luzes principais (aura do herói, lampiões, fogueira) iluminam os detalhes do chão:
			# com todas as luzes decorativas, cada luz redesenhava milhares de detalhes (no celular caía pela metade)
			g.light_mask = 2
			root.add_child(g)
	return root


func _draw() -> void:
	if _malha == null:
		for y in range(cy, mini(cy + CHUNK, map.h)):
			for x in range(cx, mini(cx + CHUNK, map.base_w)):
				_tile(x, y)
		_malha = ArrayMesh.new()
		if not _vs.is_empty():
			var dados := []
			dados.resize(Mesh.ARRAY_MAX)
			dados[Mesh.ARRAY_VERTEX] = _vs
			dados[Mesh.ARRAY_COLOR] = _cs
			_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
		_vs = PackedVector2Array()
		_cs = PackedColorArray()
	if _malha.get_surface_count() > 0:
		draw_mesh(_malha, null)


func _r(x: int, y: int, k: int) -> float:
	return map.tile_rand(x, y, 300 + k)


func _p(x: int, y: int, k: int) -> Vector2:
	return Iso.to_screen(Vector2(x + 0.1 + _r(x, y, k) * 0.8, y + 0.1 + _r(x, y, k + 50) * 0.8))


func _edge_of_road(x: int, y: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if map.at(x + d.x, y + d.y) != ":":
			return true
	return false


func _tile(x: int, y: int) -> void:
	var ch := map.at(x, y)
	var n := 0
	match ch:
		".":
			n = 5
		"f", "j":
			n = 6
		"g":
			n = 4
		":":
			n = 2 if _edge_of_road(x, y) else 0
		"r", "k", "v", "w", "z":
			n = 3
		",":
			n = 1
		"b", "o", "y":
			n = 2
		_:
			n = 0
	n = int(round(n * dens))
	for i in n:
		var p := _p(x, y, i)
		var r := _r(x, y, 20 + i)
		match ch:
			".":
				if r < 0.62:
					tuft(p, 0.8 + _r(x, y, 40 + i) * 0.6, x * 7 + y + i, false)
				elif r < 0.72:
					flowers(p, x * 3 + y * 5 + i)
				elif r < 0.8:
					pebbles(p, x + y * 11 + i)
				else:
					moss(p, 10.0 + r * 8.0)
			"f", "j":
				if r < 0.35:
					leaves(p, x * 5 + y + i, ch == "f")
				elif r < 0.6:
					tuft(p, 0.9 + _r(x, y, 40 + i) * 0.7, x * 7 + y + i, false)
				elif r < 0.75:
					twigs(p, x + y * 3 + i)
				elif r < 0.88:
					moss(p, 12.0 + r * 10.0)
				else:
					small_mush(p, x * 13 + y + i)
			"g":
				if r < 0.5:
					tuft(p, 0.7 + _r(x, y, 40 + i) * 0.5, x * 7 + y + i, true)
				elif r < 0.8:
					leaves(p, x * 5 + y + i, true)
				else:
					twigs(p, x + y * 3 + i)
			":", "b", "o", "y":
				if r < 0.6:
					pebbles(p, x + y * 11 + i)
				else:
					tuft(p, 0.6, x * 7 + y + i, r > 0.85)
			"r", "k", "v", "w", "z":
				pebbles(p, x + y * 11 + i)
			",":
				pebbles(p, x + y * 11 + i)


# ---------------------------------------------------------------- peças
func tuft(p: Vector2, s: float, sd: int, dry: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var k := rng.randi_range(4, 7)
	var base := Color(0.14, 0.2, 0.08) if not dry else Color(0.34, 0.29, 0.17)
	var tip := Color(0.32, 0.4, 0.17) if not dry else Color(0.52, 0.45, 0.28)
	for i in k:
		var a := lerpf(-1.0, 1.0, (i + rng.randf() * 0.6) / k)
		var h := rng.randf_range(7.0, 14.0) * s * (1.0 - absf(a) * 0.35)
		var b := p + Vector2(a * 4.0 * s, 0)
		var t := b + Vector2(a * h * 0.55 + rng.randf_range(-1.5, 1.5), -h)
		var c := base.lerp(tip, rng.randf())
		_fan(PackedVector2Array([b + Vector2(-1.1 * s, 0), t, b + Vector2(1.1 * s, 0)]), c)


func flowers(p: Vector2, sd: int) -> void:
	tuft(p, 0.7, sd, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var cols := [Color(0.85, 0.8, 0.55), Color(0.7, 0.55, 0.75), Color(0.8, 0.45, 0.35)]
	var c: Color = cols[sd % cols.size()]
	for i in rng.randi_range(2, 4):
		var q := p + Vector2(rng.randf_range(-6, 6), -rng.randf_range(6, 11))
		_disco(q, 1.6, c)
		_disco(q, 0.7, Color(0.95, 0.85, 0.4))


func pebbles(p: Vector2, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in rng.randi_range(1, 3):
		var q := p + Vector2(rng.randf_range(-9, 9), rng.randf_range(-4, 4))
		var r := rng.randf_range(1.2, 3.2)
		if r > 2.0:
			_disco(q + Vector2(0.8, 0.8), r * 1.1, Color(0, 0, 0, 0.25), 0.6)
		_pedra(q, r, rng.randi(), rng.randf() * TAU, Color(0.3, 0.28, 0.25).lerp(Color(0.4, 0.36, 0.3), rng.randf()))


func leaves(p: Vector2, sd: int, autumn: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in rng.randi_range(3, 6):
		var q := p + Vector2(rng.randf_range(-12, 12), rng.randf_range(-6, 6))
		var c := Color(0.45, 0.3, 0.14) if autumn else Color(0.3, 0.38, 0.16)
		c = c.lerp(Color(0.55, 0.42, 0.2) if autumn else Color(0.4, 0.45, 0.2), rng.randf())
		_folha(q, Vector2.from_angle(rng.randf() * TAU) * Vector2(1, 0.55), rng.randf_range(2.5, 4.0), c)


func twigs(p: Vector2, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in rng.randi_range(1, 3):
		var a := rng.randf() * TAU
		var d := Vector2(cos(a), sin(a) * 0.5) * rng.randf_range(6, 12)
		var q := p + Vector2(rng.randf_range(-5, 5), rng.randf_range(-3, 3))
		_linha(q - d, q + d, Color(0.28, 0.2, 0.13), 1.4)
		_linha(q + d * 0.3, q + d * 0.3 + d.rotated(0.8) * 0.4, Color(0.28, 0.2, 0.13), 1.0)


func moss(p: Vector2, r: float) -> void:
	_disco(p, r, Color(0.12, 0.18, 0.07, 0.22), 0.5)
	_disco(p + Vector2(r * 0.3, -r * 0.1), r * 0.6, Color(0.16, 0.24, 0.09, 0.2), 0.5)


func small_mush(p: Vector2, sd: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in rng.randi_range(1, 3):
		var q := p + Vector2(rng.randf_range(-6, 6), rng.randf_range(-3, 3))
		var h := rng.randf_range(3, 6)
		_linha(q, q + Vector2(0, -h), Color(0.85, 0.8, 0.7), 1.4)
		var cap := q + Vector2(0, -h)
		_fan(PackedVector2Array([cap, cap + Vector2(-3.5, 1), cap + Vector2(-2, -2.5), cap + Vector2(2, -2.5), cap + Vector2(3.5, 1)]), Color(0.55, 0.3, 0.18))


# ---------------------------------------------------------------- malha
func _fan(pts: PackedVector2Array, col: Color) -> void:
	for i in range(1, pts.size() - 1):
		_vs.append(pts[0])
		_vs.append(pts[i])
		_vs.append(pts[i + 1])
		_cs.append(col)
		_cs.append(col)
		_cs.append(col)


func _linha(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var lado := (b - a).orthogonal().normalized() * w * 0.5
	_fan(PackedVector2Array([a + lado, b + lado, b - lado, a - lado]), col)


func _disco(p: Vector2, r: float, col: Color, sy := 1.0) -> void:
	var lados := 5 if r < 2.5 else 8
	var pts := PackedVector2Array()
	for i in lados:
		var a := TAU * i / lados
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * sy))
	_fan(pts, col)


func _folha(p: Vector2, d: Vector2, s: float, col: Color) -> void:
	var q := Vector2(-d.y, d.x)
	var tip := p + d * s * 2.0
	var pts := PackedVector2Array([p])
	for i in 2:
		var f := (i + 1) / 3.0
		pts.append(p.lerp(tip, f) + q * sin(f * PI) * s * 0.55)
	pts.append(tip)
	for i in range(1, -1, -1):
		var f := (i + 1) / 3.0
		pts.append(p.lerp(tip, f) - q * sin(f * PI) * s * 0.55)
	_fan(pts, col)
	if s > 3.4:
		_linha(p, tip, Color(col.darkened(0.4), col.a), 0.8)


## Pedra facetada: forma irregular, topo claro e uma rachadinha (como ElemArt.boulder).
func _pedra(c: Vector2, r: float, sd: int, rot: float, col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var k := rng.randi_range(5, 7)
	var anel := PackedVector2Array()
	for i in k:
		var ang := rot + TAU * i / k
		anel.append(c + Vector2(cos(ang), sin(ang) * 0.82) * r * rng.randf_range(0.72, 1.12))
	anel.append(anel[0])
	var pts := PackedVector2Array([c])
	pts.append_array(anel)
	_fan(pts, col)
	var topo := PackedVector2Array([c + Vector2(0, -r * 0.2)])
	for p in anel:
		if p.y < c.y + r * 0.1:
			topo.append(c + Vector2(0, -r * 0.2) + (p - c) * 0.78)
	if topo.size() >= 3:
		_fan(topo, col.lightened(0.28))
	if r > 2.4:
		_linha(c + Vector2(-r * 0.3, -r * 0.1), c + Vector2(r * 0.05, r * 0.35), Color(col.darkened(0.5), 0.7), 1.2)
