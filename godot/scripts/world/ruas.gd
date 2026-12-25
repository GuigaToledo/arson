extends RefCounted
## Caminhos dos moradores dentro da cidade: prefere a rua calçada, depois a de terra, e desvia de casa, muro, água e enfeite.
## Os pontos entram e saem em tiles. Sem class_name: quem usa faz preload.

const PESO := {"#": 1.0, "=": 1.0, ":": 1.25, ",": 2.0}
static var _grade: AStarGrid2D
static var _de := 0           # a ilha para quem a grade foi montada


static func _montar(isl: Node2D) -> void:
	_de = isl.get_instance_id()
	_grade = AStarGrid2D.new()
	_grade.region = Rect2i(isl.CIDADE).merge(isl.PORTO).merge(isl.FAZENDAS).grow(2)
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grade.update()
	var r := _grade.region
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var t := Vector2i(x, y)
			var ch: String = isl.map.at(x, y)
			if ch == "I" or not isl.map.walkable_grid(Vector2(t) + Vector2(0.5, 0.5)):
				_grade.set_point_solid(t)
			else:
				_grade.set_point_weight_scale(t, PESO.get(ch, 3.5))
	for o: Dictionary in CityData.lista("objetos"):
		if o.get("chao", false):
			continue
		var c := Rect2(float(o.cx), float(o.cy), float(o.w), float(o.h)).grow(0.18)
		for y in range(floori(c.position.y), ceili(c.end.y)):
			for x in range(floori(c.position.x), ceili(c.end.x)):
				var parte := c.intersection(Rect2(x, y, 1, 1))
				if parte.get_area() > 0.2 and _grade.is_in_bounds(x, y):
					_grade.set_point_solid(Vector2i(x, y))


## Pontos da rua de `de` até `ate` (sem o primeiro, com o último exato). Vazio = não há caminho.
static func caminho(isl: Node2D, de: Vector2, ate: Vector2) -> Array:
	if _grade == null or _de != isl.get_instance_id():
		_montar(isl)
	var a := _solto(Vector2i(de.floor()))
	var b := _solto(Vector2i(ate.floor()))
	if a.x < 0 or b.x < 0:
		return []
	var ids := _grade.get_id_path(a, b)
	var out := []
	for i in ids.size():
		if i > 0 and i < ids.size() - 1 and ids[i] - ids[i - 1] == ids[i + 1] - ids[i]:
			continue                                  # segue reto: só as viradas viram ponto
		if i > 0:
			out.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	if out.is_empty():
		return [ate] if a == b else []
	if Vector2i(ate.floor()) == b:
		out[out.size() - 1] = ate
	return out


## O tile livre mais perto (a porta pode cair num vaso, por exemplo).
static func _solto(t: Vector2i) -> Vector2i:
	for r in 6:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := t + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and _grade.is_in_boundsv(q) and not _grade.is_point_solid(q):
					return q
	return Vector2i(-1, -1)
