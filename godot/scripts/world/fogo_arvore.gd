extends Node2D
## Árvore em chamas: magias de fogo, lava ou raio que caem perto acendem a copa. Ela queima,
## fica tostada por um tempo e depois se recupera (o mapa nunca perde árvores). É só visual.
## Filho da própria árvore (Prop). Usado com preload (sem class_name).

const MAXIMO := 7  # árvores queimando ao mesmo tempo (cada uma custa centenas de desenhos por quadro)
const LUZES := 4
const PEGA := 0.7
const ARDE := 9.0
const APAGA := 2.0
const TOSTADA_DURA := 30.0
const VOLTA := 4.0
const TOSTADA := Color(0.3, 0.23, 0.2)

static var _pontos := {}  # textura -> pontos da copa (fração da imagem)

var arvore: Prop
var _t := 0.0
var _desenho := 0.0
var _chamas: Array = []  # [posição, tamanho, fase]
var _luz: PointLight2D
var _raio_t := 0.0
var _topo := Vector2.ZERO
var _fogo: Node2D  # as chamas somam luz (mistura aditiva)


## Uma magia de fogo ou raio caiu em `pos` com `r` quadrados de alcance.
static func atingir(parent: Node, pos: Vector2, r: float, raio_eletrico: bool) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var queimando := parent.get_tree().get_nodes_in_group("arvores_em_chamas").size()
	for p in Prop.arvores_perto(pos, r + 0.6):
		var f = p.get_meta("fogo") if p.has_meta("fogo") else null
		if f != null and is_instance_valid(f):
			f.reacender(raio_eletrico)
			continue
		if queimando >= MAXIMO:
			continue
		queimando += 1
		var n: Node2D = load("res://scripts/world/fogo_arvore.gd").new()
		n.arvore = p
		p.set_meta("fogo", n)
		p.add_child(n)
		if raio_eletrico:
			n._raio_t = 0.35


func reacender(raio_eletrico: bool) -> void:
	if _t > PEGA:
		# queimando: ganha mais tempo; já tostada: pega fogo outra vez
		_t = PEGA if _t < PEGA + ARDE else 0.25
		add_to_group("arvores_em_chamas")
	if raio_eletrico:
		_raio_t = 0.35


## 0 apagada .. 1 em plenas chamas.
func forca() -> float:
	if _t < PEGA:
		return _t / PEGA
	return clampf((PEGA + ARDE + APAGA - _t) / APAGA, 0.0, 1.0)


static func _copa(t: Texture2D) -> Array:
	var key := t.resource_path
	if _pontos.has(key):
		return _pontos[key]
	var lista: Array = []
	var im := t.get_image()
	if im != null:
		if im.is_compressed():
			im.decompress()
		var corte := Prop.trunk_cut(t)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var tent := 0
		while lista.size() < 30 and tent < 900:
			tent += 1
			var uv := Vector2(rng.randf_range(0.05, 0.95), rng.randf_range(0.08, corte))
			if im.get_pixel(int(uv.x * (im.get_width() - 1)), int(uv.y * (im.get_height() - 1))).a < 0.6:
				continue
			# espalhadas pela copa, sem amontoar
			if lista.any(func(o: Vector2): return o.distance_to(uv) < 0.075):
				continue
			lista.append(uv)
	if lista.is_empty():
		lista = [Vector2(0.5, 0.35), Vector2(0.38, 0.5), Vector2(0.62, 0.45)]
	_pontos[key] = lista
	return lista


func _ready() -> void:
	add_to_group("arvores_em_chamas")
	var r := arvore._tex_rect()
	var k := clampf(r.size.x / 110.0, 0.55, 1.5)
	var i := 0
	_topo = Vector2(0, 1e9)
	for uv: Vector2 in _copa(arvore.tex):
		var p := r.position + uv * r.size
		if arvore.tex_flip:
			p.x = -p.x
		p += arvore.tex_foot
		if p.y < _topo.y:
			_topo = p
		_chamas.append([p, k * randf_range(0.7, 1.25), i * 1.7 + randf() * 3.0])
		i += 1
	# poucas chamas, maiores: a árvore pega fogo do mesmo jeito e pesa 3x menos
	var poucas: Array = []
	for j in _chamas.size():
		if j % 3 == 0:
			_chamas[j][1] = float(_chamas[j][1]) * 1.45
			poucas.append(_chamas[j])
	_chamas = poucas
	# as de baixo por último, para ficarem na frente
	_chamas.sort_custom(func(a, b): return a[0].y < b[0].y)
	_fogo = Node2D.new()
	var soma := CanvasItemMaterial.new()
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	soma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_fogo.material = soma
	_fogo.draw.connect(_desenhar_chamas)
	add_child(_fogo)
	var acesas := 0
	for o in get_tree().get_nodes_in_group("arvores_em_chamas"):
		if o != self and o._luz != null:
			acesas += 1
	if acesas < LUZES:
		_luz = LightKit.make(Color(1.0, 0.5, 0.15), 0.0, 1.1, false, 0.35)
		_luz.position = arvore.tex_foot + Vector2(0, r.position.y * 0.55)
		add_child(_luz)


func _process(delta: float) -> void:
	_t += delta
	_raio_t -= delta
	var f := forca()
	var fim := PEGA + ARDE + APAGA
	var tostado := clampf(_t / (PEGA + ARDE * 0.6), 0.0, 1.0)
	if _t > fim + TOSTADA_DURA:
		tostado = 1.0 - (_t - fim - TOSTADA_DURA) / VOLTA
		if tostado <= 0.0:
			arvore.self_modulate = Color.WHITE
			arvore.remove_meta("fogo")
			queue_free()
			return
	arvore.self_modulate = Color.WHITE.lerp(TOSTADA, tostado)
	if f <= 0.0 and is_in_group("arvores_em_chamas"):
		remove_from_group("arvores_em_chamas")
	if _luz != null:
		_luz.base_energy = 1.1 * f
		_luz.visible = f > 0.01
	if _t > fim + 1.5 and _raio_t <= 0.0:
		# só a árvore tostada: nada mais a desenhar
		if _desenho > -100.0:
			_desenho = -1000.0
			queue_redraw()
			_fogo.queue_redraw()
		return
	_desenho -= delta
	if _desenho <= 0.0:
		_desenho = 0.08
		queue_redraw()
		_fogo.queue_redraw()


## Fumaça por baixo (mistura normal) e brilho do raio.
func _draw() -> void:
	var fim := PEGA + ARDE + APAGA
	var macio := LightKit.radial()
	# fumaça subindo, que continua um instante depois das chamas
	var fumo := clampf((fim + 1.5 - _t) / 1.5, 0.0, 1.0) * clampf(_t / 1.0, 0.0, 1.0)
	if fumo > 0.0:
		for i in range(0, _chamas.size(), 2):
			var c: Array = _chamas[i]
			var o := fmod(_t * 0.4 + c[2] * 0.31, 1.0)
			var p: Vector2 = c[0] + Vector2(sin(_t * 1.3 + c[2]) * 9.0 + o * 24.0, -16.0 - o * 90.0)
			var tam: float = (22.0 + 40.0 * o) * c[1]
			draw_texture_rect(macio, Rect2(p - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), false, Color(0.1, 0.09, 0.09, 0.75 * sin(PI * o) * fumo))
	if _raio_t > 0.0:
		var pts := PackedVector2Array()
		for i in 8:
			var y := lerpf(-240.0, 0.0, i / 7.0)
			pts.append(_topo + Vector2(0.0 if i == 7 else randf_range(-14.0, 14.0), y))
		draw_polyline(pts, Color(0.6, 0.55, 1.0, 0.55), 7.0)
		draw_polyline(pts, Color(0.96, 0.96, 1.0), 2.2)
		ElemArt.circle(self, _topo, 14.0, Color(0.85, 0.85, 1.0, 0.7))


## Chamas: manchas de luz que nascem na copa, sobem afinando e passam do amarelo ao vermelho.
func _desenhar_chamas() -> void:
	var t0 := Prof.t()
	_desenhar_chamas_inner()
	Prof.add("arvores_fogo", t0)


func _desenhar_chamas_inner() -> void:
	var f := forca()
	if f <= 0.0:
		return
	var macio := LightKit.radial()
	for c: Array in _chamas:
		var s: float = c[1] * (0.4 + 0.6 * f)
		var fase: float = c[2]
		var p: Vector2 = c[0]
		# calor preso na folhagem
		var brilho := (34.0 + 5.0 * sin(_t * 7.0 + fase)) * s
		_fogo.draw_texture_rect(macio, Rect2(p - Vector2(brilho, brilho) * 0.5, Vector2(brilho, brilho)), false, Color(1.0, 0.25, 0.02, 0.5 * f))
		for k in 4:
			var o := fmod(_t * (1.25 + 0.2 * sin(fase)) + fase * 0.37 + k * 0.25, 1.0)
			var w := lerpf(25.0, 7.0, o) * s
			var h := w * (1.7 + 1.1 * o)
			var q := p + Vector2(sin(_t * 5.0 + fase + o * 4.0) * 8.0 * o, 4.0 - o * 52.0 * s)
			var cor := Color(1.0, 0.78, 0.28).lerp(Color(1.0, 0.32, 0.02), minf(1.0, o * 1.8)).lerp(Color(0.6, 0.06, 0.0), maxf(0.0, o * 2.0 - 1.0))
			cor.a = minf(1.0, o * 6.0) * (1.0 - o * o) * f
			var area := Rect2(q - Vector2(w * 0.5, h * 0.7), Vector2(w, h))
			_fogo.draw_texture_rect(macio, area, false, cor)
			if o < 0.55:
				# miolo claro da chama
				_fogo.draw_texture_rect(macio, area.grow_individual(-w * 0.22, -h * 0.18, -w * 0.22, -h * 0.1), false, Color(1.0, 0.82, 0.4, cor.a * (1.0 - o / 0.55)))
		# brasa que se solta
		var b := fmod(_t * 0.7 + fase * 0.47, 1.0)
		_fogo.draw_circle(p + Vector2(sin(fase + b * 7.0) * 16.0, -20.0 - b * 65.0), 1.4, Color(1.0, 0.65, 0.2, (1.0 - b) * f))
