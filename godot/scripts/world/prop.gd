class_name Prop
extends StaticBody2D
const Vento := preload("res://scripts/world/vento_arvores.gd")
## Objeto do cenário em perspectiva isométrica (mesa, banco, barril, balcão,
## pilar, lareira). ARTE PROVISÓRIA desenhada por formas; a colisão, a sombra
## (LightOccluder2D) e a transparência quando o jogador passa atrás já são as finais.

var kind := "box"
var gpos := Vector2.ZERO
var gsize := Vector2.ONE
var height := 40.0
var color := Color(0.3, 0.2, 0.12)
var casts_shadow := false
var fade_when_behind := false
## Imagem da peça (arte final). Se vazio, desenha a forma provisória.
var tex: Texture2D
var tex_scale := 1.0
var tex_flip := false
## Onde fica o "pé" da imagem (base, centro embaixo), relativo à origem da peça.
var tex_foot := Vector2.ZERO
## Pixel da imagem que encosta no chão (origem da peça). Negativo = centro da base.
var tex_anchor := Vector2(-1, -1)

var A: Vector2
var B: Vector2
var C: Vector2
var D: Vector2
## Colisão tirada do modelo 3D (pontos na grade do mapa); vazia = o losango de gpos e gsize.
var pegada := PackedVector2Array()
## Maciço de rocha: só fica transparente com o jogador do lado de trás dele.
var bloco := false
var _bounds: Rect2
var _player: Node2D
var _fade := 1.0
## Árvores: só a copa fica transparente; o tronco continua sólido (antes o tronco virava um
## fantasma escuro no chão, parecendo uma coluna/retângulo).
var trunk_solid := false


func with_image(path: String, sc: float, foot := Vector2.ZERO, flip := false, anchor := Vector2(-1, -1)) -> Prop:
	if ResourceLoader.exists(path):
		tex = load(path)
		tex_anchor = anchor
		tex_scale = sc
		tex_foot = foot
		tex_flip = flip
		var sz := tex.get_size() * sc
		height = sz.y
		fade_when_behind = sz.y > 90.0
	return self


## Peças com luz própria (lampião, tocha, janela de torre): <nome>_luz.png aparece por cima quando escurece.
const BRILHA := ["lampiao", "placa_rua", "arena_x", "arena_y", "portao_arco_x", "portao_arco_y", "torre_cidade", "torre_castelo", "moinho", "fonte", "mural"]


class Aceso extends Node2D:
	var tex: Texture2D
	var dst := Rect2()
	var espelho := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0:
			_t = 0.7
			modulate.a = DayNight.escuro()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1) if espelho else Vector2.ONE)
		draw_texture_rect(tex, dst, false)


## Põe a camada acesa em `pai`, com a imagem no retângulo `dst` (relativo a `onde`).
static func acender(pai: Node2D, nome: String, onde: Vector2, dst: Rect2, espelho := false) -> void:
	var t: Texture2D = load("res://assets/objetos/%s_luz.png" % nome)
	if t == null:
		return
	var a := Aceso.new()
	a.tex = t
	a.dst = dst
	a.espelho = espelho
	a.position = onde
	a.material = DayNight.aceso()
	a.modulate.a = 0.0
	pai.add_child(a)


func setup(k: String, gp: Vector2, gs: Vector2, h: float, col: Color) -> Prop:
	kind = k
	gpos = gp
	gsize = gs
	height = h
	color = col
	casts_shadow = h > 50.0
	fade_when_behind = h > 90.0
	return self


func _ready() -> void:
	add_to_group("cenario")  # o Perf esconde as peças longe da tela
	if trunk_solid and tex != null:
		material = Vento.material()
	# corpo estático: só serve para ser atingido (camada 1); com a máscara ligada, milhares de
	# props pareavam entre si e custavam ~12 ms por passo de física
	collision_mask = 0
	position = Iso.to_screen(gpos + gsize * 0.5)
	A = Iso.to_screen(gpos) - position
	B = Iso.to_screen(gpos + Vector2(gsize.x, 0)) - position
	C = Iso.to_screen(gpos + gsize) - position
	D = Iso.to_screen(gpos + Vector2(0, gsize.y)) - position
	var foot := PackedVector2Array([A, B, C, D])
	var cp := CollisionPolygon2D.new()
	cp.polygon = foot
	if not pegada.is_empty():
		var pts := PackedVector2Array()
		for q in pegada:
			pts.append(Iso.to_screen(q) - position)
		cp.polygon = pts
	add_child(cp)
	if casts_shadow and false:  # oclusores davam faixas de sombra; agora a sombra é a mancha macia
		var occ := LightOccluder2D.new()
		var op := OccluderPolygon2D.new()
		op.polygon = foot
		occ.occluder = op
		add_child(occ)
	_bounds = Rect2(Vector2(D.x, A.y - height), Vector2(B.x - D.x, C.y - A.y + height))
	if tex:
		_bounds = _tex_rect()
		if tex_flip:
			_bounds.position.x = -_bounds.position.x - _bounds.size.x
		_bounds.position += tex_foot
		_bounds = _bounds.grow(-_bounds.size.x * 0.08)
	if (tex != null or height > 20.0) and not bloco:
		_add_ground_shadow()
	set_process(false)
	if fade_when_behind or tex != null:
		var k := _cell(global_position)
		if not _cells.has(k):
			_cells[k] = []
		_cells[k].append(self)


## Transparência central: só as peças perto do jogador são testadas a cada quadro
## (antes cada árvore rodava o próprio _process, pesado com o mapa grande).
static var _cells := {}
const CELL := 512.0


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


## Árvores (de pé, com imagem) a até `tiles` quadrados do ponto.
static func arvores_perto(pos: Vector2, tiles: float) -> Array:
	var res: Array = []
	var c := _cell(pos)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var arr = _cells.get(c + Vector2i(dx, dy))
			if arr == null:
				continue
			for pr in arr:
				if is_instance_valid(pr) and pr.trunk_solid and pr.tex != null and pr.is_inside_tree() and Rules.gdist(pos, pr.global_position) <= tiles:
					res.append(pr)
	return res


static func update_fades(pl: Node2D, delta: float) -> void:
	if pl == null or not is_instance_valid(pl):
		return
	var c := _cell(pl.global_position)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var arr = _cells.get(c + Vector2i(dx, dy))
			if arr == null:
				continue
			for pr in arr:
				if is_instance_valid(pr) and pr.fade_when_behind:
					pr._fade_step(pl, delta)


func _exit_tree() -> void:
	var arr = _cells.get(_cell(global_position))
	if arr != null:
		arr.erase(self)


func _fade_step(pl: Node2D, delta: float) -> void:
	var lp := pl.global_position - global_position
	var behind := lp.y < 0.0 and _bounds.grow(6).has_point(lp + Vector2(0, -35))
	if behind and bloco:
		var g := Iso.to_grid(pl.global_position)
		behind = g.x < gpos.x + gsize.x and g.y < gpos.y + gsize.y
	var f := move_toward(_fade, (0.28 if trunk_solid else 0.35) if behind else 1.0, delta * 3.0)
	if f == _fade:
		return
	_fade = f
	if trunk_solid:
		queue_redraw()
	else:
		modulate.a = _fade


## Onde a copa termina e sobra só o tronco (medido uma vez por imagem): a linha mais baixa
## em que a parte opaca é bem mais larga que o tronco.
static var _cuts := {}


static func trunk_cut(t: Texture2D) -> float:
	var key := t.resource_path
	if _cuts.has(key):
		return _cuts[key]
	var cut := 0.8
	var im := t.get_image()
	if im != null:
		if im.is_compressed():
			im.decompress()
		var w := im.get_width()
		var h := im.get_height()
		var wid := func(y: int) -> int:
			var n := 0
			for x in range(0, w, 2):
				if im.get_pixel(x, y).a > 0.5:
					n += 2
			return n
		var trunk: int = wid.call(h - 12)
		for y in range(h - 12, 0, -2):
			if wid.call(y) > maxi(int(trunk * 1.3) + 8, 24):
				cut = float(y + 6) / h
				break
	_cuts[key] = clampf(cut, 0.5, 0.95)
	return _cuts[key]


## Copa transparente e tronco sólido, com uma passagem suave entre os dois.
func _draw_split(r: Rect2) -> void:
	var ts := tex.get_size()
	var cut := trunk_cut(tex)  # daqui para baixo é só tronco (fração da altura da imagem)
	var band := 0.06
	var top := cut
	cut = minf(0.98, cut + band)
	draw_texture_rect_region(tex, Rect2(r.position, Vector2(r.size.x, r.size.y * top)), Rect2(0, 0, ts.x, ts.y * top), Color(1, 1, 1, _fade))
	var n := 5
	for i in n:
		var a := top + band * i / n
		var b := top + band * (i + 1) / n
		var al := lerpf(_fade, 1.0, (i + 0.5) / n)
		draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, r.size.y * a), Vector2(r.size.x, r.size.y * (b - a))), Rect2(0, ts.y * a, ts.x, ts.y * (b - a)), Color(1, 1, 1, al))
	draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, r.size.y * cut), Vector2(r.size.x, r.size.y * (1.0 - cut))), Rect2(0, ts.y * cut, ts.x, ts.y * (1.0 - cut)), Color.WHITE)


## Retângulo da imagem relativo ao ponto de apoio (antes do espelhamento).
func _tex_rect() -> Rect2:
	var sz := tex.get_size() * tex_scale
	var an := Vector2(sz.x * 0.5, sz.y) if tex_anchor.x < 0 else tex_anchor * tex_scale
	return Rect2(-an, sz)


func up(p: Vector2, h: float) -> Vector2:
	return p + Vector2(0, -h)


func box(a: Vector2, b: Vector2, c: Vector2, d: Vector2, h0: float, h1: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([up(d, h0), up(c, h0), up(c, h1), up(d, h1)]), col)
	draw_colored_polygon(PackedVector2Array([up(c, h0), up(b, h0), up(b, h1), up(c, h1)]), col.darkened(0.35))
	draw_colored_polygon(PackedVector2Array([up(a, h1), up(b, h1), up(c, h1), up(d, h1)]), col.lightened(0.12))


func inset(k: float) -> Array:
	var ctr := (A + C) * 0.5
	return [A.lerp(ctr, k), B.lerp(ctr, k), C.lerp(ctr, k), D.lerp(ctr, k)]


func _draw() -> void:
	if tex:
		draw_set_transform(tex_foot, 0.0, Vector2(-1, 1) if tex_flip else Vector2.ONE)
		if trunk_solid and _fade < 0.999:
			_draw_split(_tex_rect())
		else:
			draw_texture_rect(tex, _tex_rect(), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match kind:
		"table":
			var legs := inset(0.18)
			for i in [0, 1, 3, 2]:
				draw_line(legs[i], up(legs[i], height - 5), color.darkened(0.45), 3.0)
			box(A, B, C, D, height - 5, height, color)
			for i in 4:
				var t := 0.18 + 0.2 * i
				draw_line(up(A.lerp(D, t), height), up(B.lerp(C, t), height), color.darkened(0.12), 1.0)
			var mid := up((A + C) * 0.5, height)
			draw_rect(Rect2(mid + Vector2(-14, -7), Vector2(5, 7)), Color(0.55, 0.5, 0.42))
			draw_rect(Rect2(mid + Vector2(10, -6), Vector2(5, 6)), Color(0.45, 0.33, 0.2))
			draw_rect(Rect2(mid + Vector2(-1.5, -10), Vector2(3, 10)), Color(0.9, 0.86, 0.75))
			ElemArt.circle(self, mid + Vector2(0, -13), 2.5, Color(1, 0.75, 0.3))
		"bench":
			var legs := inset(0.12)
			for i in [0, 1, 3, 2]:
				draw_line(legs[i], up(legs[i], height - 4), color.darkened(0.45), 2.5)
			box(A, B, C, D, height - 4, height, color)
		"campfire":
			var ctr := (A + C) * 0.5
			for i in 8:
				var a := TAU * i / 8.0
				PlaceholderPainter.ellipse(self, ctr + Vector2(cos(a) * 16, sin(a) * 8), 4, 3, Color(0.32, 0.3, 0.28))
		"barrel":
			var ctr := (A + C) * 0.5
			var rx := (B.x - D.x) * 0.36
			var ry := rx * 0.5
			PlaceholderPainter.ellipse(self, ctr, rx, ry, color.darkened(0.2))
			draw_colored_polygon(PackedVector2Array([ctr + Vector2(-rx, 0), ctr + Vector2(rx, 0), ctr + Vector2(rx, -height), ctr + Vector2(-rx, -height)]), color)
			for k in [0.15, 0.85]:
				draw_line(ctr + Vector2(-rx, -height * k), ctr + Vector2(rx, -height * k), Color(0.18, 0.17, 0.16), 2.0)
			PlaceholderPainter.ellipse(self, ctr + Vector2(0, -height), rx, ry, color.lightened(0.1))
			PlaceholderPainter.ellipse(self, ctr + Vector2(0, -height), rx * 0.85, ry * 0.85, color.darkened(0.15))
		"fireplace":
			box(A, B, C, D, 0, height, color)
			var o0 := D.lerp(C, 0.22)
			var o1 := D.lerp(C, 0.78)
			var hole := PackedVector2Array([o0, o1, up(o1, height * 0.42)])
			for i in range(1, 8):
				var t := i / 8.0
				hole.append(up(o1.lerp(o0, t), height * 0.42 + sin(t * PI) * height * 0.12))
			hole.append(up(o0, height * 0.42))
			draw_colored_polygon(hole, Color(0.05, 0.03, 0.02))
			draw_line(up(D, height), up(C, height), color.lightened(0.2), 4.0)
			var mid := o0.lerp(o1, 0.5)
			draw_line(mid + Vector2(-12, -3), mid + Vector2(10, -6), Color(0.2, 0.12, 0.06), 4.0)
			draw_line(mid + Vector2(-8, -6), mid + Vector2(13, -2), Color(0.25, 0.14, 0.07), 4.0)
		"house":
			var wall := height * 0.55
			box(A, B, C, D, 0, wall, color)
			var roof := Color(0.2, 0.15, 0.12)
			var r1 := up((A + D) * 0.5, height)
			var r2 := up((B + C) * 0.5, height)
			draw_colored_polygon(PackedVector2Array([up(A, wall), up(B, wall), r2, r1]), roof.darkened(0.3))
			draw_colored_polygon(PackedVector2Array([up(C, wall), up(B, wall), r2]), color.darkened(0.45))
			draw_colored_polygon(PackedVector2Array([up(D, wall), up(C, wall), r2, r1]), roof)
			for k in [0.3, 0.7]:
				var wp := D.lerp(C, k)
				draw_rect(Rect2(up(wp, wall * 0.75) + Vector2(-6, 0), Vector2(12, wall * 0.3)), Color(1, 0.7, 0.35, 0.9))
			var door := D.lerp(C, 0.5)
			draw_colored_polygon(PackedVector2Array([door + Vector2(-9, -4), door + Vector2(9, 4), up(door + Vector2(9, 4), wall * 0.5), up(door + Vector2(-9, -4), wall * 0.5)]), Color(0.18, 0.11, 0.06))
		_:
			box(A, B, C, D, 0, height, color)
			if kind == "crate":
				draw_line(up(D, 0), up(C, height), color.darkened(0.3), 2.0)
				draw_line(up(C, 0), up(B, height), color.darkened(0.5), 2.0)


## Ponto central da abertura da lareira (para fogo e luz).
func hearth_point() -> Vector2:
	return D.lerp(C, 0.5) + Vector2(0, -8)



## Sombra macia no chão (Visual Factory): mancha escura com borda esfumada, do tamanho da
## base da peça, puxada para o lado oposto ao sol. Fica embaixo de tudo (z -1).
static var _shadow_tex: Texture2D


static func shadow_tex() -> Texture2D:
	if _shadow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.55))
		g.set_color(1, Color(0, 0, 0, 0.0))
		g.add_point(0.55, Color(0, 0, 0, 0.38))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		_shadow_tex = gt
	return _shadow_tex


func _add_ground_shadow() -> void:
	var w := maxf(B.x - D.x, 40.0)
	var h := maxf(C.y - A.y, 20.0)
	var tall := 1.0
	if tex:
		tall = clampf(_tex_rect().size.y / maxf(w, 1.0), 0.6, 2.2)
	var sh := Sprite2D.new()
	sh.texture = shadow_tex()
	sh.z_index = -1
	sh.z_as_relative = false
	sh.position = Vector2(w * 0.12 * tall, h * 0.1)
	sh.scale = Vector2(w * (1.05 + 0.25 * tall), h * (1.1 + 0.2 * tall)) / 128.0
	add_child(sh)
