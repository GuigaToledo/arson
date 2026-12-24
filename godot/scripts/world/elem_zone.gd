class_name ElemZone
extends Node2D
## Marcas que as magias deixam no chão e as reações entre elementos:
##   fogo/lava -> chão em chamas (queima quem pisa)     água -> poça (molha)    gelo -> gelo (lentidão)
##   fogo + poça/gelo (ou água + chamas) -> VAPOR: atordoa quem entra
##   raio em poça -> ÁGUA ELETRIZADA: choques e paralisia
##   terra/natureza em poça -> LODAÇAL: prende e atrasa
##   vento em chamas -> INCÊNDIO: as chamas crescem e queimam mais
## O dano e os efeitos são do jogador que criou a marca; as marcas dos outros jogadores
## aparecem sem dano, mas reagem com as suas magias (combos em dupla).

const FogoArvore := preload("res://scripts/world/fogo_arvore.gd")
const MAXIMO := 14
const DURA := {"chamas": 4.5, "poca": 9.0, "gelo": 6.0, "vapor": 5.0, "choque": 3.5, "lama": 8.0, "incendio": 6.0}
const NOMES := {"vapor": "VAPOR!", "choque": "ÁGUA ELETRIZADA!", "lama": "LODAÇAL!", "incendio": "INCÊNDIO!"}

var tipo := "chamas"
var raio := 1.0  # tiles
var vida := 4.0
var forca := 10.0
var dono: Node2D = null
var _t := 0.0
var _tick := 0.0
var _desenho := 0.0
var _tocados := {}
var _seed := 0.0


## Uma magia caiu em `pos`: reage com as marcas que houver ali e, se for o caso, deixa a sua.
static func atingir(parent: Node, pos: Vector2, r: float, els: Array, pw: float, quem: Node2D) -> void:
	if parent == null:
		return
	for el in els:
		var e := str(el)
		if e == "fogo" or e == "lava" or e == "raio":
			FogoArvore.atingir(parent, pos, r, e == "raio")
		var reagiu := false
		for z in parent.get_tree().get_nodes_in_group("zonas"):
			if z.is_queued_for_deletion() or Rules.gdist(pos, z.global_position) > r + z.raio * 0.8:
				continue
			var novo := _reacao(e, z.tipo)
			if novo != "":
				z._virar(novo, pw, quem)
				reagiu = true
		if reagiu:
			continue
		var marca := ""
		match e:
			"fogo", "lava": marca = "chamas"
			"agua": marca = "poca"
			"gelo": marca = "gelo"
		if marca != "":
			_criar(parent, pos, clampf(r, 0.8, 2.6), marca, pw, quem)


static func _reacao(el: String, marca: String) -> String:
	match el:
		"fogo", "lava":
			if marca == "poca" or marca == "gelo" or marca == "choque":
				return "vapor"
		"agua", "gelo":
			if marca == "chamas" or marca == "incendio":
				return "vapor"
		"raio":
			if marca == "poca":
				return "choque"
		"terra", "natureza":
			if marca == "poca":
				return "lama"
		"vento":
			if marca == "chamas":
				return "incendio"
	return ""


static func _criar(parent: Node, pos: Vector2, r: float, marca: String, pw: float, quem: Node2D) -> void:
	var todas := parent.get_tree().get_nodes_in_group("zonas")
	for z in todas:
		if z.tipo == marca and Rules.gdist(pos, z.global_position) < maxf(r, z.raio) * 0.7:
			# a mesma marca no mesmo lugar só se renova
			z.vida = DURA[marca]
			z.raio = maxf(z.raio, r)
			z.forca = maxf(z.forca, pw)
			if quem != null:
				z.dono = quem
			return
	if todas.size() >= MAXIMO:
		todas[0].queue_free()
	var n := ElemZone.new()
	n.tipo = marca
	n.raio = r
	n.vida = DURA[marca]
	n.forca = pw
	n.dono = quem
	n.position = pos
	parent.add_child(n)


func _virar(novo: String, pw: float, quem: Node2D) -> void:
	tipo = novo
	vida = DURA[novo]
	forca = maxf(forca, pw)
	dono = quem if quem != null else dono
	if novo == "incendio":
		raio = minf(3.2, raio * 1.6)
	elif novo == "vapor":
		raio = minf(3.0, raio * 1.2)
	_tocados.clear()
	_tick = 0.0
	CombatText.add(global_position + Vector2(0, -60), NOMES[novo], _cor().lightened(0.3), true)


func _ready() -> void:
	add_to_group("zonas")
	z_index = -4
	_seed = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta
	vida -= delta
	if vida <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_efeito()
	_desenho -= delta
	if _desenho <= 0.0:
		_desenho = 0.07
		queue_redraw()


func _efeito() -> void:
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.dead or Rules.gdist(global_position, m.global_position) > raio + 0.2:
			continue
		if tipo == "poca" or tipo == "choque":
			m.molhado_t = 5.0
		if dono == null or not is_instance_valid(dono):
			continue
		var novo := not _tocados.has(m.get_instance_id())
		_tocados[m.get_instance_id()] = true
		match tipo:
			"chamas":
				m.take_damage(maxi(1, int(forca * 0.07)), dono, false, ["fogo"])
			"incendio":
				m.take_damage(maxi(1, int(forca * 0.12)), dono, false, ["fogo"])
				if novo:
					m.apply_effect("fogo", forca, dono, false)
			"choque":
				m.take_damage(maxi(1, int(forca * 0.09)), dono, false, ["raio"])
				if novo:
					m.apply_effect("raio", forca, dono, true)
			"vapor":
				if novo:
					m.apply_effect("terra", forca, dono, true)  # atordoado pelo vapor
				m.take_damage(maxi(1, int(forca * 0.03)), dono)
			"lama":
				if novo:
					m.apply_effect("natureza", forca, dono, true)  # preso na lama
				m.apply_effect("gelo", forca, dono, false)  # lento
			"gelo":
				m.apply_effect("gelo", forca, dono, false)


func _cor() -> Color:
	match tipo:
		"chamas", "incendio": return Color(1.0, 0.45, 0.1)
		"poca": return Color(0.25, 0.5, 0.95)
		"gelo": return Color(0.7, 0.92, 1.0)
		"vapor": return Color(0.82, 0.85, 0.9)
		"choque": return Color(0.65, 0.6, 1.0)
	return Color(0.2, 0.12, 0.06)


## Ponto da marca (ângulo e distância do centro, em tiles) em coordenadas de tela.
func _p(ang: float, dist: float) -> Vector2:
	var c := Iso.to_grid(global_position)
	return Iso.to_screen(c + Vector2(cos(ang), sin(ang)) * dist) - global_position


## Mancha cheia no meio que some aos poucos até a beirada (sem corte reto no chão).
func _mancha(borda: PackedVector2Array, cor: Color) -> void:
	var n := borda.size()
	var pts := PackedVector2Array([Vector2.ZERO])
	var cores := PackedColorArray([cor])
	var tri := PackedInt32Array()
	for anel in [[0.5, 0.92], [0.75, 0.55], [0.92, 0.17], [1.08, 0.0]]:
		for p in borda:
			pts.append(p * float(anel[0]))
			cores.append(Color(cor, cor.a * float(anel[1])))
	for i in n:
		var j := (i + 1) % n
		tri.append_array([0, 1 + i, 1 + j])
		for k in 3:
			var a := 1 + k * n
			tri.append_array([a + i, a + n + i, a + j, a + j, a + n + i, a + n + j])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, pts, cores)


func _draw() -> void:
	var cor := _cor()
	var a := clampf(vida / 1.0, 0.0, 1.0) * clampf(_t / 0.25, 0.0, 1.0)
	var borda := PackedVector2Array()
	for i in 22:
		var an := TAU * i / 22.0
		borda.append(_p(an, raio * (0.9 + 0.14 * sin(an * 3.0 + _seed))))
	var base_a := {"chamas": 0.2, "incendio": 0.26, "poca": 0.32, "gelo": 0.34, "vapor": 0.1, "choque": 0.34, "lama": 0.6}
	_mancha(borda, Color(cor, float(base_a[tipo]) * a))
	var n := int(6 + raio * 5)
	for i in n:
		var f := fmod(i * 0.618 + _seed, 1.0)
		var an := TAU * fmod(i * 0.381 + _seed * 0.1, 1.0)
		var q := _p(an, raio * 0.85 * sqrt(f))
		var onda := fmod(_t * (0.7 + f * 0.6) + f, 1.0)
		match tipo:
			"chamas", "incendio":
				var h := (9.0 + 12.0 * f + (8.0 if tipo == "incendio" else 0.0)) * (0.7 + 0.3 * sin(_t * 11.0 + i))
				draw_colored_polygon(PackedVector2Array([q + Vector2(-4, 0), q + Vector2(sin(_t * 7.0 + i) * 3.0, -h), q + Vector2(4, 0), q + Vector2(0, 2)]), Color(1.0, 0.38 + 0.3 * f, 0.05, 0.85 * a))
				ElemArt.circle(self, q + Vector2(0, -h * 0.3), 2.2, Color(1.0, 0.85, 0.35, 0.9 * a))
			"poca":
				ElemArt.arc(self, q, 2.0 + 9.0 * onda, 0, TAU, 12, Color(0.75, 0.88, 1.0, 0.5 * (1.0 - onda) * a), 1.2)
			"gelo":
				draw_line(q + Vector2(-6, 2), q + Vector2(5, -3), Color(0.95, 1.0, 1.0, 0.75 * a), 1.4)
				draw_line(q + Vector2(-1, -4), q + Vector2(2, 3), Color(0.95, 1.0, 1.0, 0.55 * a), 1.0)
			"vapor":
				ElemArt.circle(self, q + Vector2(sin(_t + i) * 5.0, -48.0 * onda), 8.0 + 12.0 * onda, Color(0.86, 0.88, 0.92, 0.28 * (1.0 - onda) * a))
			"choque":
				if (int(_t * 14.0) + i) % 3 == 0:
					var m1 := q + Vector2(randf_range(-9, 9), randf_range(-16, -4))
					draw_polyline(PackedVector2Array([q, m1, m1 + Vector2(randf_range(-10, 10), randf_range(-8, 6))]), Color(0.85, 0.82, 1.0, 0.95 * a), 1.6)
			"lama":
				ElemArt.circle(self, q, 1.5 + 4.0 * onda, Color(0.28, 0.17, 0.08, 0.8 * (1.0 - onda * 0.6) * a))
