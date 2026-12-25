## Parte 3 de 3 de spell_tree.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
class_name SpellTree
extends "res://scripts/ui/spell_tree_p2.gd"


func _gui_input(e: InputEvent) -> void:
	var p := Vector2(-1, -1)
	if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed):
		p = e.position
	elif e is InputEventScreenTouch and e.pressed:
		p = e.position
	if p.x < 0:
		return
	var click: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch
	_hover = -1
	for i in _nodes.size():
		if (_nodes[i][0] as Rect2).grow(5).has_point(p):
			_hover = i
			if click:
				_sel_id = str(_nodes[i][1].id)
	if click:
		for ch in _chips:
			if (ch[0] as Rect2).grow(3).has_point(p) and _sel_id != "":
				player.escolher_variante(_sel_id, str(ch[1]))
				return
		for j in _slots.size():
			if (_slots[j] as Rect2).has_point(p) and _sel_id != "":
				player.set_bar(j, _sel_id)
				_sel_id = ""


## Ícone redondo (roda de magias do celular): fundo em círculo e o mesmo símbolo, sem moldura quadrada.
static func icon_round(n: CanvasItem, p: Vector2, rad: float, id: String, classe: String, ok: bool, t := 0.0) -> void:
	var parts := id.split(":")
	if parts.size() != 2:
		return
	var el := parts[0]
	var tier := int(parts[1])
	if el == "fus":
		medal(n, p, rad, id, classe, ok, t)
		return
	if el == "necro":
		ElemArt.circle(n, p, rad, Color(0.09, 0.05, 0.13))
		preload("res://scripts/game/necromante.gd").icone(n, Rect2(p - Vector2(rad, rad) * 0.85, Vector2(rad, rad) * 1.7), id, not ok)
		return
	if el == "mont":
		n.draw_texture_rect(_mont_icone(parts[1]), Rect2(p - Vector2(rad, rad) * 0.85, Vector2(rad, rad) * 1.7), false, Color.WHITE if ok else Color(0.42, 0.42, 0.45))
		return
	if el == "prim":
		_gray = not ok
		_prim_icone(n, Rect2(p - Vector2(rad, rad) * 0.81, Vector2(rad, rad) * 1.62), parts[1], classe, t)
		_gray = false
		return
	_gray = not ok
	var col: Color = Spellbook.ELEMENTS[el].cor if Spellbook.ELEMENTS.has(el) else Color.WHITE
	var s := rad * 1.62
	ElemArt.circle(n, p, rad, _g(col.darkened(0.8)))
	ElemArt.circle(n, p + Vector2(0, s * 0.06), rad * 0.85, _g(Color(col.darkened(0.45), 0.5)))
	if el == "luz":
		_luz_glyph(n, p, s, tier, col, t)
	else:
		_glyph(n, p, s, el, tier, col, t)
	_gray = false
