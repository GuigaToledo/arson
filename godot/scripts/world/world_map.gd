class_name WorldMap
extends RefCounted
## Mapa em texto (godot/data/maps/*.txt). Cada caractere é um tile.
## ~ água  , areia  . grama  : terra  # calçamento  f floresta  r rocha
## = ponte/píer  H construção  T templo  @ início do jogador
## g cemitério  j selva  k chão de caverna  R parede de caverna  b/o/y acampamentos
## Cidade murada: M muralha  Q torre  C salão do castelo  G guilda  L loja  F ferraria

const BLOCKED := "~HRMQl"
## Campo de testes, no canto do mapa: solos lado a lado, sem enfeites nem monstros. Só se chega pelo modo mestre.
## Em cima: grama, neve, terra, areia, calçada, floresta, rocha e cemitério; embaixo, um lago de lava e um de água.
const CAMPO := Rect2i(8, 8, 56, 42)
const CAMPO_MEIO := Vector2(36, 22)        # encontro de neve, terra, floresta e rocha
const SOLID := "HRMQ"  # bloqueiam a linha de visão

var rows: PackedStringArray = PackedStringArray()
var w := 0
var h := 0
## Largura do mapa principal; o que passa disto veio de anexar() (as ilhas).
var base_w := 0
var spawn := Vector2(1, 1)


static func load_file(path: String) -> WorldMap:
	var m := WorldMap.new()
	var txt := FileAccess.get_file_as_string(path)
	for line in txt.split("\n"):
		if line.strip_edges() != "":
			m.rows.append(line.trim_suffix("\r"))  # cópia no Windows vem com CRLF
	m.h = m.rows.size()
	for r in m.rows:
		m.w = maxi(m.w, r.length())
	m.base_w = m.w
	for y in m.h:
		var x := m.rows[y].find("@")
		if x >= 0:
			m.spawn = Vector2(x + 0.5, y + 0.5)
	# o jogo começa dentro do templo da cidade (no corredor da porta); sem "@" no mapa
	var tipos = JSON.parse_string(FileAccess.get_file_as_string("res://data/tipos_predio.json"))
	var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/predios.json"))
	if tipos is Dictionary and lista is Array:
		for b in lista:
			if str(b.get("id", "")) == "templo":
				var giro := bool(b.get("giro", false))
				var porta := float(tipos["tipos"].get(str(b.get("tipo", "")), {}).get("porta", float(b.h if giro else b.w) * 0.5))
				var atras := bool(b.get("atras", false))
				if giro:
					m.spawn = Vector2(float(b.x) + (1.5 if atras else float(b.w) - 1.5), float(b.y) + porta)
				else:
					m.spawn = Vector2(float(b.x) + porta, float(b.y) + (1.5 if atras else float(b.h) - 1.5))
	return m


## Encosta outro mapa em texto a partir da coluna x0, com mar no meio. Nada do mapa atual muda
## de lugar.
func anexar(path: String, x0: int) -> void:
	var extra := PackedStringArray()
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.strip_edges() != "":
			extra.append(line.strip_edges())
	if extra.is_empty() or x0 < w:
		push_error("não deu para anexar o mapa " + path)
		return
	while rows.size() < extra.size():
		rows.append("")
	h = rows.size()
	for y in h:
		var r := rows[y] + "~".repeat(x0 - rows[y].length())
		if y < extra.size():
			r += extra[y]
		rows[y] = r
		w = maxi(w, r.length())


func at(x: int, y: int) -> String:
	if y < 0 or y >= h or x < 0 or x >= rows[y].length():
		return "~"
	return rows[y][x]


## O mesmo que at(), para quem espalha árvores, enfeites e monstros: o campo de testes fica vazio.
func enfeite(x: int, y: int) -> String:
	return "~" if CAMPO.has_point(Vector2i(x, y)) else at(x, y)


## Número pseudoaleatório fixo por tile (para espalhar árvores sempre igual).
func tile_rand(x: int, y: int, k: int = 0) -> float:
	var h := (x * 73856093) ^ (y * 19349663) ^ (k * 83492791)
	return float(posmod(h, 10007)) / 10007.0


func walkable_grid(g: Vector2) -> bool:
	return not BLOCKED.contains(at(int(floor(g.x)), int(floor(g.y))))


## Linha de visão entre dois pontos da tela: falso se passar por parede (construção ou rocha).
## Água não bloqueia magia.
func line_clear(a: Vector2, b: Vector2) -> bool:
	var ga := Iso.to_grid(a)
	var gb := Iso.to_grid(b)
	var n := int(ceil(ga.distance_to(gb) / 0.3))
	var ta := Vector2i(floor(ga.x), floor(ga.y))
	var tb := Vector2i(floor(gb.x), floor(gb.y))
	for i in range(1, n):
		var q := ga.lerp(gb, float(i) / n)
		var t := Vector2i(floor(q.x), floor(q.y))
		if t == ta or t == tb:
			continue
		if SOLID.contains(at(t.x, t.y)):
			return false
	return true


func walkable(screen_pos: Vector2) -> bool:
	return walkable_grid(Iso.to_grid(screen_pos))


const PIER := Rect2i(300, 275, 14, 13)


## Texturas de peso para o shader do chão (uma cor por tipo de terreno).
func weight_textures() -> Array:
	var i0 := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var i1 := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var i2 := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := at(x, y)
			var a := Color(0, 0, 0, 0)
			var b := Color(0, 0, 0, 0)
			match c:
				".", "@": a.r = 1
				"n": a.r = 1  # neve: grama por baixo, coberta pela terceira textura
				":", "b", "o", "y": a.g = 1
				",": a.b = 1
				"=" when PIER.has_point(Vector2i(x, y)): b.b = 1   # píer: água por baixo das tábuas
				"#", "=", "H", "T", "M", "Q", "I": a.a = 1
				"f", "j": b.r = 1
				"r", "k", "R", "v", "w", "z", "l": b.g = 1
				"g": b.a = 1
				_: b.b = 1
			i0.set_pixel(x, y, a)
			i1.set_pixel(x, y, b)
	for y in h:
		for x in w:
			if at(x, y) == "n":
				i2.set_pixel(x, y, Color(1, 0, 0, 1))
	return [ImageTexture.create_from_image(i0), ImageTexture.create_from_image(i1), ImageTexture.create_from_image(i2)]


## Retângulos de construções (componentes conectados de um caractere).
func blocks(ch: String) -> Array:
	var seen := {}
	var out: Array = []
	for y in h:
		for x in w:
			if at(x, y) != ch or seen.has(Vector2i(x, y)):
				continue
			var stack := [Vector2i(x, y)]
			var mn := Vector2i(x, y)
			var mx := Vector2i(x, y)
			seen[Vector2i(x, y)] = true
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				mn = Vector2i(mini(mn.x, p.x), mini(mn.y, p.y))
				mx = Vector2i(maxi(mx.x, p.x), maxi(mx.y, p.y))
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + d
					if at(q.x, q.y) == ch and not seen.has(q):
						seen[q] = true
						stack.append(q)
			out.append(Rect2(Vector2(mn), Vector2(mx - mn + Vector2i.ONE)))
	return out
