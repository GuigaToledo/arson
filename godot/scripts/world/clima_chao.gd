extends Node2D
## O que o clima deixa no chão: com chuva o chão escurece e junta poças; com neve ela vai
## acumulando em manchas. Seca e derrete aos poucos depois. Um nó só, desenhando apenas o que
## está na tela, e redesenhado só quando a câmera anda ou o chão muda. É só visual.
## Sem class_name: quem usa faz preload.

const LightKit := preload("res://scripts/world/light_kit.gd")

const Vento := preload("res://scripts/world/vento_arvores.gd")
const CEL := 150.0                 # um sorteio de poça/neve a cada tantos pixels
const TERRENO := ".,:fjngr"        # chão ao ar livre (fora água, piso de casa, lava e parede)
const SECA := 110.0                # segundos para uma poça cheia secar
const DERRETE := 45.0              # segundos para a neve sumir quando esquenta

var map: WorldMap
var weather: Weather
var molhado := 0.0  # 0..1
var nevado := 0.0   # 0..1
var _desenhado := Vector3(-1, -1, 0)  # molhado, nevado e célula do último desenho
var _celula := Vector2i(1 << 20, 0)
var _t := 0.0


func _ready() -> void:
	z_index = -2
	z_as_relative = false


func _process(delta: float) -> void:
	if weather == null:
		return
	Vento.definir(weather.vento if weather.bioma != Weather.B.INTERIOR else 0.0)
	if weather.chuva > 0.1:
		molhado = minf(1.0, molhado + delta * weather.chuva / 22.0)
	else:
		molhado = maxf(0.0, molhado - delta / SECA)
	if weather.neve > 0.05:
		nevado = minf(1.0, nevado + delta * weather.neve / 35.0)
		molhado = maxf(0.0, molhado - delta / 20.0)  # a neve cobre as poças
	else:
		var antes := nevado
		nevado = maxf(0.0, nevado - delta / (DERRETE if weather.temperatura > 2.0 else DERRETE * 4.0))
		molhado = minf(1.0, molhado + (antes - nevado) * 0.5)  # neve derretida vira poça
	visible = weather.bioma != Weather.B.INTERIOR and Settings.level_now >= 3 and (molhado > 0.02 or nevado > 0.02)
	_t -= delta
	if not visible or _t > 0.0:
		return
	_t = 0.2
	var centro := get_viewport().get_canvas_transform().affine_inverse() * (get_viewport().get_visible_rect().size * 0.5)
	var c := Vector2i(floori(centro.x / (CEL * 2.0)), floori(centro.y / (CEL * 2.0)))
	if c != _celula or absf(molhado - _desenhado.x) > 0.03 or absf(nevado - _desenhado.y) > 0.03:
		_celula = c
		_desenhado = Vector3(molhado, nevado, 0)
		queue_redraw()


func _draw() -> void:
	if map == null:
		return
	var vt := get_viewport().get_canvas_transform().affine_inverse()
	var tela := get_viewport().get_visible_rect().size
	var area := Rect2(vt * Vector2.ZERO, vt.basis_xform(tela)).grow(CEL * 2.5)  # folga para a câmera andar
	var macio := LightKit.radial()
	for iy in range(floori(area.position.y / CEL), ceili(area.end.y / CEL)):
		for ix in range(floori(area.position.x / CEL), ceili(area.end.x / CEL)):
			for k in 2:
				var p := Vector2(ix + Weather._u(ix, iy, 11 + k), iy + Weather._u(ix, iy, 23 + k)) * CEL
				var g := Iso.to_grid(p)
				if not TERRENO.contains(map.at(int(floor(g.x)), int(floor(g.y)))):
					continue
				var sorte := Weather._u(ix, iy, 37 + k)
				if molhado > 0.02:
					if k == 0:  # terra encharcada, mais escura
						var w := CEL * 2.1
						draw_texture_rect(macio, Rect2(p - Vector2(w, w * 0.6) * 0.5, Vector2(w, w * 0.6)), false, Color(0.02, 0.03, 0.07, 0.4 * molhado))
					if sorte < 0.34 and molhado > 0.25:
						_poca(p, (16.0 + 100.0 * sorte) * sqrt(molhado), ix * 7 + iy * 13 + k, clampf((molhado - 0.25) * 1.6, 0.0, 1.0))
				if nevado > 0.02:
					# manchas que crescem e se juntam conforme neva
					var w := (150.0 + 150.0 * sorte) * (0.4 + 0.6 * nevado)
					var q := p + Vector2(Weather._u(ix, iy, 51 + k) - 0.5, Weather._u(ix, iy, 63 + k) - 0.5) * 60.0
					var virada := Vector2(-1.0 if sorte > 0.5 else 1.0, 1.0)
					draw_set_transform(q, 0.0, virada)
					draw_texture_rect(_neve(int(sorte * 97.0) % 3), Rect2(-Vector2(w, w * 0.56) * 0.5, Vector2(w, w * 0.56)), false, Color(1, 1, 1, clampf(nevado * 1.1, 0.0, 0.92)))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static var _texturas_neve: Array = [null, null, null]


## Mancha de neve: miolo cheio, beirada recortada por ruído e grãos soltos em volta.
static func _neve(i: int) -> Texture2D:
	if _texturas_neve[i] == null:
		var forma := FastNoiseLite.new()
		forma.seed = 71 + i * 13
		forma.frequency = 0.045
		forma.fractal_octaves = 4
		var grao := FastNoiseLite.new()
		grao.seed = 5 + i
		grao.frequency = 0.28
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				var r := forma.get_noise_2d(x, y)
				var g := grao.get_noise_2d(x, y)
				var a := clampf((0.62 - d + r * 0.75 + g * 0.16) * 3.2, 0.0, 1.0) * clampf((1.0 - d) * 5.0, 0.0, 1.0)
				var sombra := clampf(0.5 - r * 0.9 + g * 0.3, 0.0, 1.0)
				var cor := Color(0.95, 0.97, 1.0).lerp(Color(0.66, 0.73, 0.86), sombra)
				cor.a = a * (0.82 + 0.18 * clampf(1.0 - d * 1.4, 0.0, 1.0))
				im.set_pixel(x, y, cor)
		_texturas_neve[i] = ImageTexture.create_from_image(im)
	return _texturas_neve[i]


## Contorno irregular achatado (visto em perspectiva).
func _contorno(p: Vector2, r: float, semente: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		var rr := r * (0.75 + 0.4 * Weather._u(semente, i, 5))
		pts.append(p + Vector2(cos(a) * rr, sin(a) * rr * 0.46))
	return pts


## Água parada: fundo escuro azulado, margem e um reflexo do céu.
func _poca(p: Vector2, r: float, semente: int, a: float) -> void:
	var pts := _contorno(p, r, semente)
	draw_colored_polygon(pts, Color(0.12, 0.18, 0.28, 0.68 * a))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.55, 0.66, 0.82, 0.28 * a), 1.2, true)
	draw_arc(p + Vector2(-r * 0.18, -r * 0.06), r * 0.42, PI * 1.05, PI * 1.55, 8, Color(0.82, 0.9, 1.0, 0.5 * a), 1.6, true)
