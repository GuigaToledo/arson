extends RefCounted
## Camadas que dão corpo às magias: energia juntando em quem conjura e na ponta do cajado, clarão do impacto, marca no chão e
## o golpe de área. O desenho é o do golpes_fx.gd (pintado e em 3D); aqui ficam as portas de entrada e as cores.
## Só desenho. É chamado de dentro do SpellArt, então vale também para os amigos. Sem class_name: o SpellArt usa com preload.

const Golpes := preload("res://scripts/world/golpes_fx.gd")
const MAX_MARCAS := 12
const MAX_CLAROES := 4
const CLARO := {"fogo": Color(1.0, 0.72, 0.28), "lava": Color(1.0, 0.55, 0.12), "agua": Color(0.55, 0.82, 1.0),
	"gelo": Color(0.85, 0.97, 1.0), "vento": Color(0.82, 1.0, 0.92), "raio": Color(0.82, 0.76, 1.0),
	"terra": Color(0.92, 0.72, 0.42), "natureza": Color(0.62, 1.0, 0.38), "luz": Color(1.0, 0.94, 0.62),
	"trevas": Color(0.72, 0.42, 1.0), "gosma": Color(0.6, 1.0, 0.35)}

static var _marcas := 0
static var _claroes := 0


static func cor(el: String) -> Color:
	return CLARO.get(el, Color(0.9, 0.9, 1.0))


static func brilho(n: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	n.draw_texture_rect(LightKit.radial(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


static func _dupla(els: Array) -> Array:
	var a: Array = Golpes.cores(str(els[0]))
	var b: Array = Golpes.cores(str(els[els.size() - 1]))
	return [a[1], a[2] if els.size() < 2 else b[1]]


## Quem conjura uma magia grande: a energia sobe do chão em espiral e se junta na frente do corpo.
static func conjurar(parent: Node, pos: Vector2, r: float, els: Array) -> void:
	if parent == null or els.is_empty() or SpellArt.cheio():
		return
	var c := _dupla(els)
	Golpes.cena(parent, pos, r, "conjura", c[0], c[1], true, 0.95)


## Energia correndo para a ponta do cajado antes do disparo.
static func carga(parent: Node, at: Vector2, els: Array, s := 1.0) -> void:
	if parent == null or els.is_empty() or SpellArt.cheio():
		return
	var c := _dupla(els)
	Golpes.cena(parent, at + Vector2(0, -44), 34.0 * s, "carga", c[0], c[1], true, 0.30, Vector2.ZERO, "", 5)


## Clarão do impacto e a luz dele.
static func clarao(parent: Node, pos: Vector2, el: String, s := 1.0, altura := 36.0) -> void:
	if parent == null or SpellArt.cheio():
		return
	var e: Array = Golpes.cores(el)
	Golpes.cena(parent, pos, 40.0 * s, "toque", e[1], e[2], true, 0.7, Vector2.ZERO, "clarao")
	if _claroes < MAX_CLAROES and not SpellArt.MOBILE:
		_claroes += 1
		var luz := LightKit.make(cor(el), 1.3 * s, 1.1 * s, false, 0.0)
		luz.position = pos + Vector2(0, -altura)
		parent.add_child(luz)
		var tw := luz.create_tween()
		tw.tween_method(func(v: float): luz.base_energy = v; luz.energy = v, 1.3 * s, 0.0, 0.4)
		tw.tween_callback(luz.queue_free)
		luz.tree_exited.connect(func(): _claroes = maxi(0, _claroes - 1))


## Marca que fica no chão por alguns segundos.
static func marca(parent: Node, pos: Vector2, el: String, r: float, dur := 4.0) -> void:
	if parent == null or _marcas >= MAX_MARCAS:
		return
	var antes := parent.get_child_count()
	Golpes.marca(parent, pos, el, r, dur)
	if parent.get_child_count() > antes:
		_marcas += 1
		parent.get_child(-1).tree_exited.connect(func(): _marcas = maxi(0, _marcas - 1))


## Magia de área: o golpe do elemento e, nas fundidas, o segundo elemento por dentro logo depois.
static func area(parent: Node, centro: Vector2, raio_px: float, els: Array) -> void:
	if parent == null or not parent.is_inside_tree() or els.is_empty():
		return
	Golpes.area(parent, centro, raio_px, str(els[0]))
	if els.size() > 1:
		parent.get_tree().create_timer(0.22).timeout.connect(func():
			if is_instance_valid(parent):
				Golpes.area(parent, centro, raio_px * 0.62, str(els[1]), true))
	SpellArt.shake(parent, 7.0 if els.size() > 1 else 4.0, 0.45)
