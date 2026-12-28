extends Control
## Personagem ou monstro vivo dentro de uma moldura: toca a animação parada do corpo, do peito para cima ou inteiro.
## Sem class_name: quem usa faz preload.

const Moldura := preload("res://scripts/ui/moldura.gd")
var corpo: EquipmentItem
var tinta := Color.WHITE
## true = moldura em arco com a caveira (quem conversa); false = o corpo inteiro num quadro simples (alvo da missão)
var arco := true
var _t := 0.0
var _q := 0
var _total := Rect2()


func preparar(json: String, com_arco := true, cor := Color.WHITE) -> Control:
	arco = com_arco
	tinta = cor
	if json.ends_with(".json"):
		corpo = Actor.sprite_body(json)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	return self


func _process(d: float) -> void:
	_t += d
	var q := int(_t * 8.0)
	if q != _q and is_visible_in_tree():
		_q = q
		queue_redraw()


## Só o retângulo de dentro aparece: recorta o quadro do sprite na conta, sem precisar de máscara.
func _corpo(dentro: Rect2, k: float, pe: Vector2) -> void:
	if corpo == null:
		return
	var sf := corpo.sprite_frames
	var nome := "idle_S" if sf.has_animation("idle_S") else str(sf.get_animation_names()[0])
	var at := sf.get_frame_texture(nome, _q % maxi(1, sf.get_frame_count(nome))) as AtlasTexture
	if at == null:
		return
	var quadro := at.get_size()  # quadro virtual com a margem
	var origem := pe - (quadro * 0.5 - corpo.anchor) * k  # canto do quadro virtual, com o pé em "pe"
	var alvo := Rect2(origem + at.margin.position * k, at.region.size * k)
	var v := alvo.intersection(dentro)
	if v.size.x <= 0.0 or v.size.y <= 0.0:
		return
	draw_texture_rect_region(at.atlas, v, Rect2(at.region.position + (v.position - alvo.position) / k, v.size / k), tinta)


## Parte pintada do quadro (o resto é folga transparente).
static func _visivel(a: AtlasTexture) -> Rect2:
	if a == null:
		return Rect2()
	var cheio := Rect2(a.margin.position, a.region.size)
	if a.atlas != null and a.atlas.has_meta("hd"):
		return cheio      # folha em alta: o recorte já é justo no corpo
	var img := a.atlas.get_image() if a.atlas != null else null
	if img == null or (img.is_compressed() and img.decompress() != OK):
		return cheio
	var usado := img.get_region(Rect2i(a.region)).get_used_rect()
	return cheio if usado.size == Vector2i.ZERO else Rect2(a.margin.position + Vector2(usado.position), usado.size)


## O bicho inteiro, enquadrado pelo próprio desenho (serve para rato, aranha e dragão).
func _inteiro(d: Rect2) -> void:
	if corpo == null:
		return
	var sf := corpo.sprite_frames
	var nome := "idle_S"
	for n: String in ["idle_SE", "idle_S"]:
		if sf.has_animation(n):
			nome = n
			break
	if not sf.has_animation(nome):
		nome = str(sf.get_animation_names()[0])
	if _total.size == Vector2.ZERO:
		_total = _visivel(sf.get_frame_texture(nome, 0) as AtlasTexture)
	var total := _total
	var at := sf.get_frame_texture(nome, _q % maxi(1, sf.get_frame_count(nome))) as AtlasTexture
	if at == null or total.size == Vector2.ZERO:
		return
	var k := minf(d.size.x / total.size.x, d.size.y / total.size.y) * 0.9
	var canto := d.get_center() - (total.position + total.size * 0.5) * k
	draw_texture_rect_region(at.atlas, Rect2(canto + at.margin.position * k, at.region.size * k), at.region, tinta)


## Altura do desenho parado, em pontos do quadro virtual.
func _altura() -> float:
	return float(corpo.get_meta("topo", 80.0)) / corpo.sprite_scale if corpo != null else 160.0


func _draw() -> void:
	if arco:
		var k := size.x / 256.0
		var dentro := Rect2(24 * k, 60 * k, 208 * k, 236 * k)
		var pts := PackedVector2Array([Vector2(26, 292) * k])
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append(Vector2(128 + cos(a) * 102, 96 + sin(a) * 68) * k)
		pts.append(Vector2(230, 292) * k)
		var cores := PackedColorArray()
		for p in pts:
			cores.append(Color(0.024, 0.026, 0.055).lerp(Color(0.17, 0.13, 0.36), clampf(p.y / size.y, 0.0, 1.0)))
		draw_polygon(pts, cores)
		var e := 150.0 * k * 2.2 / maxf(60.0, _altura())
		_corpo(dentro, e, Vector2(size.x * 0.5, 82.0 * k + _altura() * e))
		draw_texture_rect(Moldura.tex("retrato"), Rect2(Vector2.ZERO, Vector2(256, 320) * k), false)
	else:
		draw_style_box(UiKit.quadro(), Rect2(Vector2.ZERO, size))
		var d := Rect2(Vector2.ZERO, size).grow(-7.0)
		_inteiro(d)
