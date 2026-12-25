extends RefCounted
## Cenário do mundo feito em 3D (ferramentas/predios3d/cenario.py): pedras, maciços de rocha, árvores e mato.
## A colisão de cada peça é a pegada do próprio modelo (data/cenario.json), por isso bate com o desenho.
## Sem class_name: quem usa faz preload.

const DIR := "res://assets/cenario/"
const BLOCO := 12  # as rochas são repartidas em quadrados deste tamanho, sempre do mesmo jeito
const VIZ: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
## Que pedra combina com o chão de cada letra do mapa.
const PEDRA_DO_CHAO := {"n": "neve", "v": "cinza", "w": "cinza", "l": "cinza", "g": "cinza", "k": "cinza", ":": "terra", ",": "terra", "y": "terra", ".": "verde", "f": "verde", "j": "verde"}

## Peças da cidade que não são quadradas: número = raio em tiles de uma peça redonda; lista = contorno a partir do canto da caixa.
const FORMAS := {"fonte": 2.0, "moinho": 1.45, "poco_pedra": 0.6,
	"barco": [[0.0, 0.15], [1.9, 0.0], [2.75, 0.55], [1.9, 1.1], [0.0, 0.95]], "barco_vela": [[0.0, 0.15], [2.6, 0.0], [3.7, 0.55], [2.6, 1.1], [0.0, 0.95]],
	"barraca_frutas": [[0, 0], [2, 0], [2, 1.05], [1.9, 1.5], [1.35, 1.5], [1.2, 1.35], [0, 1.35]], "barraca_paes": [[0, 0], [2, 0], [2, 1.05], [1.9, 1.5], [1.4, 1.5], [1.0, 1.35], [0, 1.35]],
	"barraca_armas": [[0, 0], [2, 0], [2, 1.15], [0, 1.15]], "barraca_peixe": [[0, 0], [2, 0], [2, 1.05], [0.55, 1.05], [0.55, 1.55], [0, 1.55]], "barraca_pocoes": [[0, 0], [2, 0], [2, 1.05], [1.6, 1.5], [1.2, 1.5], [1.0, 1.05], [0, 1.05]]}

## Nomes de pedra usados no mapa e o desenho que os representa no editor.
const EXEMPLO := {"pedra": "pedra1_verde", "pedra2": "pedra2_verde", "pedregulho": "pedra3_verde"}

static var _dados := {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var p = JSON.parse_string(FileAccess.get_file_as_string("res://data/cenario.json"))
		_dados = p if p is Dictionary else {"_": []}
	return _dados


## Pedra da região: olha o chão em volta, do mais perto para o mais longe.
static func bioma(map: WorldMap, x: int, y: int) -> String:
	for r in [0, 1, 2, 3, 5, 7, 10]:
		for d in VIZ:
			var b: String = PEDRA_DO_CHAO.get(map.at(x + d.x * r, y + d.y * r), "")
			if b != "":
				return b
			if r == 0:
				break
	return "verde"


## Nome do desenho novo para os nomes antigos de pedra; os outros nomes ficam como estão.
static func nome(map: WorldMap, nm: String, og: Vector2) -> String:
	var k := 0
	match nm:
		"pedra":
			k = 1
		"pedra2":
			k = 2
		"pedregulho":
			k = 3 + absi(int(og.x * 31.0) ^ int(og.y * 57.0)) % 2
		_:
			return nm
	return "pedra%d_%s" % [k, bioma(map, floori(og.x), floori(og.y))]


## Pegada em tiles, a partir do ponto `og`, já com o espelho e o tamanho.
static func pegada(nm: String, flip: bool, sc: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var d: Array = dados().get(nm, [])
	if d.size() > 4:
		for p: Array in d[4]:
			pts.append(Vector2(p[1], p[0]) * sc if flip else Vector2(p[0], p[1]) * sc)
	return pts


## Contorno (na grade do mapa) de uma peça de FORMAS que ocupa a caixa dada; vazio = é a caixa mesmo.
static func forma(nm: String, pos: Vector2, tam: Vector2, flip: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var f = FORMAS.get(nm)
	if f is float:
		for i in 12:
			pts.append(pos + tam * 0.5 + Vector2.from_angle(i * TAU / 12.0) * float(f))
	elif f is Array:
		for p: Array in f:
			pts.append(pos + (Vector2(p[1], p[0]) if flip else Vector2(p[0], p[1])))
	return pts


static func caixa(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r


## Reparte as rochas ("R") de um quadrado do mapa em maciços de 1 a 4 tiles de lado: Vector3i(x, y, lado).
## Todo tile de rocha fica coberto; na beira os maciços são menores, no miolo são montanhas.
static func rochas(map: WorldMap, area: Rect2i, livre := Callable()) -> Array[Vector3i]:
	var res: Array[Vector3i] = []
	var usado := {}
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var t := Vector2i(x, y)
			if usado.has(t) or map.enfeite(x, y) != "R" or (livre.is_valid() and not livre.call(t)):
				continue
			var lado := 4
			for d in VIZ:
				if map.walkable_grid(Vector2(x + d.x + 0.5, y + d.y + 0.5)):
					lado = 2
					break
			var r := map.tile_rand(x, y, 23)
			if r < 0.3:
				lado -= 1
			while lado > 1 and not _cabe(map, area, usado, t, lado, livre):
				lado -= 1
			for dy in lado:
				for dx in lado:
					usado[t + Vector2i(dx, dy)] = true
			res.append(Vector3i(x, y, lado))
	return res


static func _cabe(map: WorldMap, area: Rect2i, usado: Dictionary, t: Vector2i, lado: int, livre: Callable) -> bool:
	if t.x + lado > area.end.x or t.y + lado > area.end.y:
		return false
	for dy in lado:
		for dx in lado:
			var q := t + Vector2i(dx, dy)
			if usado.has(q) or map.enfeite(q.x, q.y) != "R" or (livre.is_valid() and not livre.call(q)):
				return false
	return true


## Desenho do maciço que começa em (x, y) com `lado` tiles.
static func macico(map: WorldMap, m: Vector3i) -> String:
	var quantos := 3 if m.z < 3 else 2
	return "macico%d%s_%s" % [m.z, "abc"[int(map.tile_rand(m.x, m.y, 24) * quantos) % quantos], bioma(map, m.x + m.z / 2, m.y + m.z / 2)]
