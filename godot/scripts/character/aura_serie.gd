extends Node2D
## Aura de quem veste um conjunto por nível completo: nasce discreta no conjunto 50 e vai
## ganhando anel no chão, fagulhas subindo e luzes orbitando conforme o nível. Só desenho.
## Usado com preload (sem class_name).

const Series := preload("res://scripts/equipment/item_series.gd")
const MINIMA := 5  # primeiro conjunto com aura (nível 50)

var ordem := 0
var cor := Color.WHITE
var cor2 := Color.WHITE
var _t := 0.0
var _d := 0.0


func definir(o: int, classe: String) -> void:
	ordem = o
	cor = Series.CLASSE[classe].cor
	cor2 = Series.MATERIAIS[o - 1][2]
	queue_redraw()


func _ready() -> void:
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = soma


func _process(delta: float) -> void:
	_t += delta
	_d -= delta
	if _d <= 0.0 and is_visible_in_tree():
		_d = 0.066
		queue_redraw()


func _draw() -> void:
	if ordem < MINIMA:
		return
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
