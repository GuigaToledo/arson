extends RefCounted
## O Cemitério Velho, encostado na muralha oeste da cidade: as covas que o Necromancer cava à noite (cova.gd) e os três altares
## dele (sangue, osso e sombra). Outro lugar: cidade.json "cemiterio": [x, y]. Sem class_name: quem usa faz preload.

const MEIO := Vector2(256.5, 322.0)
const MEIA := Vector2(6.0, 7.0)
## Covas, em quadrados a partir do meio.
const COVAS := [[-4.6, -3.4], [-2.6, -3.6], [2.4, -3.5], [4.5, -3.3], [-4.4, -0.9], [-2.3, -1.1], [2.5, -0.9], [4.6, -1.1], [-4.6, 1.6], [-2.5, 1.4], [2.4, 1.6], [4.4, 1.5],
	[-4.5, 4.1], [-2.4, 4.3], [-0.2, 3.4], [2.3, 4.2], [4.6, 4.0], [0.1, 5.8]]
const ALTARES := {"sangue": [-2.3, -6.0], "osso": [0.0, -5.2], "sombra": [2.4, -6.0]}
const ENFEITES := [["arvore_morta", -5.7, -5.6], ["arvore_morta", 5.7, 5.7], ["arvore_morta", -5.8, 6.2], ["lapide_cruz", 5.9, -5.2], ["cruz", -6.0, 0.4], ["lapide", 6.0, 0.3], ["cruz", 1.2, 0.3],
	["lapide", -1.2, -2.2], ["ossos", 0.4, -1.6], ["ossos", -3.5, 2.9], ["ossos", 3.6, 2.8], ["cruz", 5.9, 2.9], ["lapide_cruz", -5.9, 3.0]]


static func meio() -> Vector2:
	var a = CityData.tudo().get("cemiterio")
	return CityData.v(a) if a is Array and a.size() >= 2 else MEIO


static func dentro(g: Vector2, folga := 0.0) -> bool:
	var d := (g - meio()).abs()
	return d.x <= MEIA.x + folga and d.y <= MEIA.y + folga


static func montar(isl: Node2D) -> void:
	var c := meio()
	load("res://scripts/world/continent_decor.gd").clareiras.append(Vector3(c.x, c.y, MEIA.y + 1.0))
	for o in isl.entities.get_children():      # o mato que já nasceu ali sai
		if o is Prop and dentro(Iso.to_grid(o.global_position), 0.5):
			o.queue_free()
	for i in COVAS.size():
		var cova = load("res://scripts/world/cova.gd").new()
		cova.n = i
		cova.position = Iso.to_screen(c + Vector2(COVAS[i][0], COVAS[i][1]))
		isl.entities.add_child(cova)
	for el: String in ALTARES:
		var o = load("res://scripts/world/oficina.gd").new()
		o.tipo = "runa"
		o.elemento = el
		o.position = Iso.to_screen(c + Vector2(ALTARES[el][0], ALTARES[el][1]))
		isl.entities.add_child(o)
	for e in ENFEITES:
		var g := c + Vector2(e[1], e[2])
		var p: Prop = isl.piece(e[0], g, g - Vector2(0.15, 0.1), Vector2(0.3, 0.2), int(g.x) % 2 == 0, false)
		p.fade_when_behind = str(e[0]).begins_with("arvore")
