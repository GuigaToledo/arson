class_name Gate
extends Node2D
## Portão da muralha: duas folhas de madeira com ferro que abrem para dentro da cidade quando
## o jogador chega perto, e viga de pedra por cima. Fechado, bloqueia a passagem.

const PX_M := 46.0
const LEAF_H := 3.55   # metros
const ARCO := 1.2     # quanto o topo do vão desce nos pilares (arco)
## Madeira com ferragens (ferramentas/hunyuan/aplicar_cenario.py). A pedra de cima, com as ameias
## e o arco, é uma imagem feita junto com as muralhas (ferramentas/predios3d/pecas.py).
const FOLHA := preload("res://assets/objetos/portao_folha.png")
const ARCO_X := preload("res://assets/objetos/portao_arco_x.png")
const ARCO_Y := preload("res://assets/objetos/portao_arco_y.png")

var rect := Rect2()         # vão em tiles (4x1 ou 1x4)
var inward := Vector2(0, 1) # direção para dentro da cidade
var isl: Node2D
var open := 0.0
var _body: StaticBody2D
var _cp: CollisionPolygon2D
var horiz := true
var _center := Vector2.ZERO


func build(island: Node2D, ents: Node2D) -> void:
	isl = island
	_acender.call_deferred()
	horiz = rect.size.x > rect.size.y
	_center = rect.position + rect.size * 0.5
	position = Iso.to_screen(_center)
	name = "Portao"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ents.add_child(self)
	_body = StaticBody2D.new()
	_cp = CollisionPolygon2D.new()
	var r := rect.grow_individual(0, 0, 0, 0)
	if horiz:
		r = Rect2(rect.position.x, _center.y - 0.15, rect.size.x, 0.3)
	else:
		r = Rect2(_center.x - 0.15, rect.position.y, 0.3, rect.size.y)
	_cp.polygon = PackedVector2Array([Iso.to_screen(r.position), Iso.to_screen(Vector2(r.end.x, r.position.y)), Iso.to_screen(r.end), Iso.to_screen(Vector2(r.position.x, r.end.y))])
	_body.add_child(_cp)
	_body.add_to_group("portao")  # o caminho do mapa atravessa: abre quando o jogador chega
	island.add_child(_body)


## Os lampiões do arco e o brasão, acesos à noite.
func _acender() -> void:
	var nome := "portao_arco_x" if horiz else "portao_arco_y"
	var a: Array = isl.anchors.get(nome, [0, 0])
	Prop.acender(self, nome, Vector2.ZERO, Rect2(Iso.to_screen(rect.position) - position - Vector2(a[0], a[1]) * 0.5, (ARCO_X if horiz else ARCO_Y).get_size() * 0.5))


func _p(g: Vector2, z: float) -> Vector2:
	return Iso.to_screen(g) - position + Vector2(0, -z * PX_M)


## altura do topo arredondado em u (0..1 ao longo do vão): mais baixo nos pilares, mais alto no meio
func _arco(u: float) -> float:
	var x := 2.0 * u - 1.0
	return LEAF_H - ARCO * (1.0 - sqrt(maxf(1.0 - x * x, 0.0)))


func _leaf(hinge: Vector2, along: Vector2, sw: Vector2, u0: float) -> void:
	var lw := maxf(rect.size.x, rect.size.y) * 0.5  # cada folha cobre metade do vão
	var a := open * 1.5
	var tip := hinge + along * lw * cos(a) + sw * lw * sin(a)
	var sh := 0.8 + 0.2 * cos(a)
	var q := PackedVector2Array([_p(hinge, 0), _p(tip, 0)])
	# a textura acompanha a folha: x = da dobradiça à ponta, y = de cima (0) ao chão (1)
	var uv := PackedVector2Array([Vector2(0, 1), Vector2(1, 1)])
	var n := 8
	for i in range(n + 1):  # topo arredondado: u vai do pilar (hinge) ao meio do portão
		var t := float(i) / n
		var uu := (0.5 * (1.0 - t)) if u0 < 0.5 else (1.0 - 0.5 * (1.0 - t))
		q.append(_p(tip.lerp(hinge, t), _arco(uu)))
		uv.append(Vector2(1.0 - t, 1.0 - _arco(uu) / LEAF_H))
	draw_colored_polygon(q, Color(sh, sh, sh), uv, FOLHA)
	var cont := q.duplicate()
	cont.append(q[0])
	draw_polyline(cont, Color(0.1, 0.06, 0.03), 2.0)


## Pedra de cima (ameias e arco): o mesmo desenho das muralhas, ancorado no canto do vão.
func _lintel() -> void:
	var nome := "portao_arco_x" if horiz else "portao_arco_y"
	var tex: Texture2D = ARCO_X if horiz else ARCO_Y
	var a: Array = isl.anchors.get(nome, [0, 0])
	var canto := Iso.to_screen(rect.position) - position - Vector2(a[0], a[1]) * 0.5
	draw_texture_rect(tex, Rect2(canto, tex.get_size() * 0.5), false)


func _draw() -> void:
	if horiz:
		var yc := _center.y
		var s := Vector2(0, inward.y)
		_leaf(Vector2(rect.position.x, yc), Vector2(1, 0), s, 0.0)
		_leaf(Vector2(rect.end.x, yc), Vector2(-1, 0), s, 1.0)
	else:
		var xc := _center.x
		var s2 := Vector2(inward.x, 0)
		_leaf(Vector2(xc, rect.position.y), Vector2(0, 1), s2, 0.0)
		_leaf(Vector2(xc, rect.end.y), Vector2(0, -1), s2, 1.0)
	_lintel()


func _process(delta: float) -> void:
	var pl = isl.get("player")
	if pl == null or not is_instance_valid(pl):
		return
	var gp: Vector2 = Iso.to_grid(pl.global_position)
	var near := gp.distance_to(_center) < 4.2
	var o := move_toward(open, 1.0 if near else 0.0, delta * 1.6)
	if o != open:
		open = o
		_cp.set_deferred("disabled", open > 0.55)
		queue_redraw()
