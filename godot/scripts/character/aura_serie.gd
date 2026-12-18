extends Node2D
## Aura de quem veste um conjunto completo. Cada família de material tem o seu enfeite em volta do
## corpo (folhas, cacos de cristal, penas, engrenagens...), metade passando por trás e metade pela
## frente; nos conjuntos altos entram também a luz no chão, as fagulhas e as luzes em órbita.
## Só desenho. Usado com preload (sem class_name).

const LightKit := preload("res://scripts/world/light_kit.gd")

const Series := preload("res://scripts/equipment/item_series.gd")
const MINIMA := 5  # a partir do conjunto 5 (nível 50): luz no chão e fagulhas

## Família de cada um dos 50 materiais (mesma ordem de Series.MATERIAIS).
const FAMILIAS := ["runas", "faiscas", "faiscas", "folhas", "faiscas", "runas", "faiscas", "gelo", "runas", "cacos",
	"folhas", "gelo", "brasas", "fumaca", "penas", "estrelas", "brasas", "penas", "fumaca", "estrelas",
	"folhas", "runas", "penas", "caos", "penas", "runas", "runas", "runas", "runas", "caos",
	"cacos", "relogio", "relogio", "cacos", "estrelas", "fumaca", "fumaca", "fumaca", "fumaca", "estrelas",
	"faiscas", "gelo", "gelo", "brasas", "brasas", "caos", "caos", "caos", "caos", "caos"]
## Conjuntos com nome próprio (item_sets.gd).
const NOMEADOS := {"andarilho": "penas", "arcanista": "estrelas", "guardiao": "escudos", "cataclismo": "brasas"}

var ordem := 0
var cor := Color.WHITE
var cor2 := Color.WHITE
var forma := ""
var _t := 0.0
var _d := 0.0
## Metade dos enfeites que passa na frente do corpo. Quem cria a aura coloca este nó no
## personagem, depois das camadas de equipamento.
var frente := Node2D.new()


func definir(o: int, classe: String) -> void:
	ordem = o
	cor = Series.CLASSE[classe].cor
	cor2 = Series.MATERIAIS[o - 1][2]
	forma = FAMILIAS[o - 1]
	_redesenhar()


func definir_conjunto(chave: String, tom: Color) -> void:
	ordem = 0
	cor = tom
	cor2 = tom.lightened(0.55)
	forma = str(NOMEADOS.get(chave, "faiscas"))
	_redesenhar()


func _ready() -> void:
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = soma
	var fixo := CanvasItemMaterial.new()
	fixo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	frente.material = fixo
	frente.draw.connect(func(): _enfeites(frente, true))


func _redesenhar() -> void:
	queue_redraw()
	frente.queue_redraw()


## Tira a aura e a camada da frente.
func remover() -> void:
	frente.queue_free()
	queue_free()


func _process(delta: float) -> void:
	_t += delta
	_d -= delta
	if _d <= 0.0 and is_visible_in_tree():
		_d = 0.066
		_redesenhar()


func _draw() -> void:
	if ordem >= MINIMA:
		_luzes()
	_enfeites(self, false)


func _luzes() -> void:
	var f := float(ordem - MINIMA) / float(Series.QUANTOS - MINIMA)
	var macio := LightKit.radial()
	var pulso := 0.85 + 0.15 * sin(_t * 2.4)
	# luz no chão e anel
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	var r := 30.0 + 16.0 * f
	draw_texture_rect(macio, Rect2(Vector2(-r, -r) * 1.4, Vector2(r, r) * 2.8), false, Color(cor, (0.18 + 0.2 * f) * pulso))
	if ordem >= 9:
		for i in 3:
			var a := _t * 0.9 + i * TAU / 3.0
			draw_arc(Vector2.ZERO, r, a, a + 1.2 + f, 16, Color(cor2, 0.55), 1.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# fagulhas subindo
	var q := 3 + int(f * 9.0)
	for i in q:
		var o := fmod(_t * (0.35 + 0.04 * (i % 4)) + i * 0.618, 1.0)
		var p := Vector2(cos(i * 2.4 + _t * 0.7) * (14.0 + 14.0 * f), -4.0 - o * (62.0 + 30.0 * f) + sin(i * 2.4) * 6.0)
		var s := 3.0 + 4.0 * f * (1.0 - o)
		draw_texture_rect(macio, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(cor if i % 3 else cor2, sin(o * PI) * 0.9))
	# luzes orbitando nos conjuntos mais altos
	if ordem >= 15:
		var n := 2 if ordem < 21 else 3
		for i in n:
			for k in 5:
				var a := _t * 2.1 + i * TAU / n - k * 0.16
				var p := Vector2(cos(a) * 28.0, -46.0 + sin(a) * 11.0)
				var s := 7.0 - k * 1.1
				draw_texture_rect(macio, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(cor2, 0.8 - k * 0.15))


## Os enfeites da família: `frente` desenha só a metade que passa na frente do corpo.
func _enfeites(n: CanvasItem, frente: bool) -> void:
	if forma == "":
		return
	var f := clampf(float(ordem) / Series.QUANTOS, 0.0, 1.0) if ordem > 0 else 0.25
	var q := 4 + int(f * 5.0)
	var tom := cor2.lerp(cor, 0.25)
	for i in q:
		var a := _t * (0.9 if forma != "relogio" else -1.3) + i * TAU / q
		var p := Vector2(cos(a) * (30.0 + 8.0 * f), sin(a) * 12.0 - 24.0 - (i % 3) * 22.0)
		var opaco := 1.0
		match forma:
			"brasas", "fumaca":  # sobem e somem
				var o := fmod(_t * 0.4 + i * 0.618, 1.0)
				p.y = sin(a) * 9.0 - 6.0 - o * 84.0
				opaco = sin(o * PI)
			"penas", "folhas", "gelo":  # caem devagar, balançando
				var o := fmod(_t * 0.22 + i * 0.618, 1.0)
				p.y = sin(a) * 9.0 - 86.0 + o * 78.0
				p.x += sin(_t * 2.0 + i) * 5.0
				opaco = sin(o * PI)
			_:
				p.y += sin(_t * 2.2 + i * 1.7) * 4.0
		if (sin(a) > 0.0) != frente:
			continue
		motivo(n, forma, p, 3.2 + 1.6 * f, tom, cor, _t * 1.6 + i * 2.1, opaco * 0.82)
	# os conjuntos celestiais ganham uma auréola
	if forma == "penas" and ordem >= 20:
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI * i / 16.0 + (0.0 if frente else PI)
			pts.append(Vector2(cos(a) * 15.0, -96.0 + sin(a) * 5.0 + sin(_t * 2.0) * 1.5))
		n.draw_polyline(pts, Color(1.0, 0.9, 0.55, 0.9), 2.4)


static func _poli(n: CanvasItem, pts: Array, c: Color) -> void:
	var v := PackedVector2Array(pts)
	if c.a > 0.02 and not Geometry2D.triangulate_polygon(v).is_empty():
		n.draw_colored_polygon(v, c)


## Um enfeite com duas faces (clara e escura), para dar volume. Também serve de selo nos ícones.
static func motivo(n: CanvasItem, qual: String, p: Vector2, s: float, c: Color, detalhe: Color, giro: float, a := 1.0) -> void:
	var claro := Color(c.lightened(0.3), a)
	var escuro := Color(c.darkened(0.35), a)
	var u := Vector2(cos(giro), sin(giro))
	var v := Vector2(-u.y, u.x)
	match qual:
		"folhas":
			_poli(n, [p - u * s * 1.3, p + v * s * 0.62, p + u * s * 1.3], claro)
			_poli(n, [p - u * s * 1.3, p - v * s * 0.62, p + u * s * 1.3], escuro)
			n.draw_line(p - u * s * 1.5, p + u * s, Color(detalhe.darkened(0.3), a), 1.0)
		"penas":
			u = Vector2.from_angle(1.2 + sin(giro) * 0.5)
			v = Vector2(-u.y, u.x)
			_poli(n, [p - u * s * 1.6, p - u * s * 0.3 + v * s * 0.55, p + u * s * 1.5, p], claro)
			_poli(n, [p - u * s * 1.6, p - u * s * 0.3 - v * s * 0.55, p + u * s * 1.5, p], escuro)
			n.draw_line(p - u * s * 1.6, p + u * s * 1.9, Color(1, 1, 1, a * 0.8), 1.0)
		"cacos":
			_poli(n, [p + Vector2(0, -s * 1.5), p + Vector2(-s * 0.7, 0), p + Vector2(0, s * 1.1)], claro)
			_poli(n, [p + Vector2(0, -s * 1.5), p + Vector2(s * 0.7, 0), p + Vector2(0, s * 1.1)], escuro)
			n.draw_line(p + Vector2(0, -s * 1.5), p + Vector2(0, s * 1.1), Color(1, 1, 1, a * 0.85), 1.0)
		"gelo":
			for k in 3:
				var d := Vector2.from_angle(giro * 0.4 + k * PI / 3.0) * s * 1.15
				n.draw_line(p - d, p + d, claro, 1.6)
			n.draw_circle(p, s * 0.28, Color(1, 1, 1, a))
		"brasas":
			_poli(n, [p + Vector2(-s * 0.6, 0), p + Vector2(0, -s * 1.8), p + Vector2(s * 0.6, 0), p + Vector2(0, s * 0.6)], Color(detalhe, a))
			n.draw_circle(p, s * 0.42, Color(1.0, 0.92, 0.55, a))
		"fumaca":
			n.draw_circle(p, s * 1.2, Color(c.darkened(0.55), a * 0.55))
			n.draw_circle(p + Vector2(s * 0.7, -s * 0.5), s * 0.75, Color(c.darkened(0.3), a * 0.45))
			n.draw_circle(p + Vector2(-s * 0.3, 0), 1.2, Color(detalhe.lightened(0.5), a))
			n.draw_circle(p + Vector2(s * 0.4, 0), 1.2, Color(detalhe.lightened(0.5), a))
		"estrelas":
			var pts := []
			for k in 10:
				pts.append(p + Vector2.from_angle(TAU * k / 10.0 - PI / 2.0) * s * (1.35 if k % 2 == 0 else 0.55))
			_poli(n, pts, claro)
			n.draw_circle(p, s * 0.3, Color(1, 1, 1, a * (0.6 + 0.4 * sin(giro * 3.0))))
		"faiscas":
			_poli(n, [p + Vector2(0, -s * 1.5), p + Vector2(s * 0.3, -s * 0.3), p + Vector2(s * 1.1, 0), p + Vector2(s * 0.3, s * 0.3),
				p + Vector2(0, s * 1.5), p + Vector2(-s * 0.3, s * 0.3), p + Vector2(-s * 1.1, 0), p + Vector2(-s * 0.3, -s * 0.3)], claro)
			n.draw_circle(p, s * 0.26, Color(1, 1, 1, a))
		"runas":
			_poli(n, [p + Vector2(-s * 0.75, -s), p + Vector2(s * 0.75, -s * 1.15), p + Vector2(s * 0.85, s), p + Vector2(-s * 0.7, s * 1.1)], escuro)
			n.draw_polyline(PackedVector2Array([p + Vector2(-s * 0.3, -s * 0.5), p + Vector2(s * 0.3, -s * 0.1), p + Vector2(-s * 0.2, s * 0.6)]), Color(detalhe.lightened(0.6), a), 1.4)
			n.draw_line(p + Vector2(0, -s * 0.7), p + Vector2(0, s * 0.7), Color(detalhe.lightened(0.6), a), 1.2)
		"relogio":
			for k in 8:
				var d := Vector2.from_angle(giro + TAU * k / 8.0)
				n.draw_line(p + d * s * 0.7, p + d * s * 1.3, claro, 2.2)
			n.draw_arc(p, s * 0.75, 0, TAU, 14, claro, 2.4)
			n.draw_circle(p, s * 0.25, escuro)
		"escudos":
			_poli(n, [p + Vector2(-s, -s), p + Vector2(0, -s * 1.2), p + Vector2(0, s * 1.3), p + Vector2(-s * 0.9, s * 0.2)], claro)
			_poli(n, [p + Vector2(0, -s * 1.2), p + Vector2(s, -s), p + Vector2(s * 0.9, s * 0.2), p + Vector2(0, s * 1.3)], escuro)
			n.draw_line(p + Vector2(0, -s), p + Vector2(0, s), Color(1, 1, 1, a * 0.7), 1.2)
		"caos":
			var tom := Color.from_hsv(fmod(c.h + giro * 0.09, 1.0), 0.75, 1.0, a)
			_poli(n, [p - u * s * 1.4, p + v * s * 0.6, p + u * s * 0.5], tom)
			_poli(n, [p - u * s * 1.4, p - v * s * 0.6, p + u * s * 0.5], Color(tom.darkened(0.45), a))
			_poli(n, [p + u * s * 0.8 + v * s * 0.6, p + u * s * 1.6, p + u * s * 0.9 - v * s * 0.3], tom)
