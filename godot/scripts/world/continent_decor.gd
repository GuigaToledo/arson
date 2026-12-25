extends Node
## Vegetação e pedras do continente do sul, montadas só em volta do jogador (o continente é
## grande demais para criar tudo de uma vez: pesaria como o resto do mapa inteiro).
## Usado com preload (sem class_name).

const Cenario := preload("res://scripts/world/cenario.gd")
const PEDACO := Cenario.BLOCO
const RAIO := 2  # pedaços criados em volta do jogador
const SOLTA := 3  # além disso são apagados

var ilha: Node2D
var y0 := 160
var _feitos := {}  # Vector2i -> Array de nós
var _fila: Array[Vector2i] = []
var _t := 0.0


func _process(delta: float) -> void:
	var pl = ilha.get("player")
	if pl == null or not is_instance_valid(pl):
		return
	# um pedaço por quadro, para não engasgar
	if not _fila.is_empty():
		var c: Vector2i = _fila.pop_front()
		if not _feitos.has(c):
			_montar(c)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.35
	var g := Iso.to_grid(pl.global_position)
	var meu := Vector2i(floori(g.x / PEDACO), floori(g.y / PEDACO))
	var quer: Array[Vector2i] = []
	for dy in range(-RAIO, RAIO + 1):
		for dx in range(-RAIO, RAIO + 1):
			var c := meu + Vector2i(dx, dy)
			var tem: bool = (c.y + 1) * PEDACO > y0 or (c.x + 1) * PEDACO > ilha.map.base_w  # sul ou ilhas
			if tem and not _feitos.has(c):
				quer.append(c)
	quer.sort_custom(func(a, b): return Vector2(a - meu).length() < Vector2(b - meu).length())
	_fila = quer
	for c in _feitos.keys():
		if maxi(absi(c.x - meu.x), absi(c.y - meu.y)) > SOLTA:
			for n in _feitos[c]:
				if is_instance_valid(n):
					n.queue_free()
			_feitos.erase(c)


## Quantos objetos estão montados agora (testes).
func montados() -> int:
	var n := 0
	for c in _feitos:
		n += _feitos[c].size()
	return n


## Áreas sem vegetação: (x, y, raio) em tiles.
static var clareiras: Array[Vector3] = []


func _montar(c: Vector2i) -> void:
	var map: WorldMap = ilha.map
	var ents: Node = ilha.entities
	var antes := ents.get_child_count()
	var antes_ilha := ilha.get_child_count()
	for y in range(maxi(0, c.y * PEDACO), mini(map.h, (c.y + 1) * PEDACO)):
		for x in range(maxi(0, c.x * PEDACO), mini(map.w, (c.x + 1) * PEDACO)):
			if y >= y0 or x >= map.base_w:
				_tile(map, x, y)
	_rochas(map, c)
	var nos: Array = ents.get_children().slice(antes)
	nos.append_array(ilha.get_children().slice(antes_ilha))
	_feitos[c] = nos


## Maciços de rocha: a base de cada um enche os tiles bloqueados, sem vãos que parecem passagem.
func _rochas(map: WorldMap, c: Vector2i) -> void:
	var area := Rect2i(c * PEDACO, Vector2i(PEDACO, PEDACO)).intersection(Rect2i(0, 0, map.w, map.h))
	for m in Cenario.rochas(map, area, _livre):
		var meio := Vector2(m.x, m.y) + Vector2.ONE * m.z * 0.5
		ilha.piece(Cenario.macico(map, m), meio, meio - Vector2.ONE * m.z * 0.5, Vector2.ONE * m.z, false, false)


func _livre(t: Vector2i) -> bool:
	if t.y < y0 and t.x < ilha.map.base_w:
		return false
	for c: Vector3 in clareiras:
		if absf(t.x - c.x) < c.z and absf(t.y - c.y) < c.z:
			return false
	return not ilha.sem_mato(t)


func _arvore(nm: String, og: Vector2, flip: bool, sc: float, cor := Color.WHITE) -> void:
	var t: Node2D = ilha.piece(nm, og, og - Vector2(0.17, 0.17), Vector2(0.34, 0.34), flip, false, sc)
	t.fade_when_behind = true
	if cor != Color.WHITE:
		t.modulate = cor


func _tile(map: WorldMap, x: int, y: int) -> void:
	var ch := map.enfeite(x, y)
	if ch == "~" or ch == "=":
		return
	for c: Vector3 in clareiras:  # sem mato por cima do criadouro, das pedras e das colmeias
		if absf(x - c.x) < c.z and absf(y - c.y) < c.z:
			return
	# a cidade murada e o entorno da muralha têm as próprias peças
	if ilha.sem_mato(Vector2i(x, y)):
		return
	var r1 := map.tile_rand(x, y, 21)
	var r2 := map.tile_rand(x, y, 22)
	var og := Vector2(x, y) + Vector2(map.tile_rand(x, y, 1), map.tile_rand(x, y, 2)) * 0.6 + Vector2(0.2, 0.2)
	var flip := map.tile_rand(x, y, 4) > 0.5
	var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
	var rubro: bool = ilha.nome_regiao(Iso.to_screen(og)).contains("Carmesim")
	match ch:
		"f":
			if r1 < 0.13:
				if rubro:
					_arvore("arvore_outono", og, flip, sc, Color(1.15, 0.45, 0.4))
				else:
					_arvore(["arvore", "arvore_escura", "pinheiro"][int(r2 * 3.0)], og, flip, sc)
			elif r1 < 0.148:
				ilha.piece("arbusto", og, og, Vector2(0.05, 0.05), flip, false, sc)
		"j":
			if r1 < 0.12:
				_arvore(["arvore_selva", "arvore_selva2", "arvore_escura"][int(r2 * 3.0)], og, flip, sc)
			elif r1 < 0.18:
				ilha.piece("samambaia", og, og, Vector2(0.05, 0.05), flip, false, sc)
			elif r1 > 0.99:
				GlowProps.mushrooms(ents_(), Iso.to_screen(og), x * 131 + y * 7)
		".":
			if r1 < 0.025:
				_arvore(["arvore", "arvore_outono"][int(r2 * 2.0)], og, flip, sc)
			elif r1 < 0.04:
				ilha.piece("flores", og, og, Vector2(0.05, 0.05), flip, false, sc)
			elif r1 > 0.985:
				ilha.piece("pedra2", og, og - Vector2(0.25, 0.25), Vector2(0.5, 0.5), flip, false, 0.7)
		":", ",":
			if r1 > 0.988:
				ilha.piece("pedra" if flip else "ossos", og, og - Vector2(0.2, 0.2), Vector2(0.4, 0.4), flip, false, 0.8)
		"r", "k":
			if r1 < 0.07:
				ilha.piece("pedregulho", og, og - Vector2(0.4, 0.4), Vector2(0.8, 0.8), flip, false, sc)
			elif ch == "k" and r1 > 0.99:
				GlowProps.crystal(ents_(), Iso.to_screen(og), x * 17 + y * 3)
		"n":
			if r1 < 0.07:
				_arvore("pinheiro_neve", og, flip, sc)
			elif r1 > 0.985:
				ilha.piece("pedra2", og, og - Vector2(0.25, 0.25), Vector2(0.5, 0.5), flip, false, 0.9)
		"g":
			if r1 < 0.06:
				_arvore("arvore_morta", og, flip, sc)
			elif r1 < 0.075:
				ilha.piece("ossos", og, og, Vector2(0.05, 0.05), flip, false)
		"v", "w":
			if r1 < 0.035:
				_arvore("arvore_morta", og, flip, sc, Color(0.7, 0.55, 0.5))
			elif r1 > 0.97:
				ilha.piece("pedregulho", og, og - Vector2(0.4, 0.4), Vector2(0.8, 0.8), flip, false, sc * 0.8)
		"l":
			if r1 < 0.5:
				GlowProps.lava_pool(ents_(), Iso.to_screen(Vector2(x + 0.5, y + 0.5)), x * 7 + y * 13, 52.0 + r1 * 60.0)


## Meio lado (tiles) e centro da peça sólida que `_tile` põe neste tile: Vector3(x, y, meio); meio 0 = nada
## sólido. É o mesmo sorteio de `_tile`, sem criar nada: quem calcula rotas (game/rota.gd) desvia de
## árvores e pedras que ainda nem foram montadas. Mudou o sorteio lá, mude aqui (--teste-rota confere).
static func solido(map: WorldMap, x: int, y: int, ch: String) -> Vector3:
	if not "fj.:,rkngvw".contains(ch):
		return Vector3.ZERO
	var r1 := map.tile_rand(x, y, 21)
	var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
	var flip := map.tile_rand(x, y, 4) > 0.5
	var nm := ""
	match ch:
		"f":
			nm = "arvore" if r1 < 0.13 else ""
		"j":
			nm = "arvore_selva" if r1 < 0.12 else ""
		".":
			nm = "arvore" if r1 < 0.025 else ("pedra2" if r1 > 0.985 else "")
			sc = 0.7 if r1 > 0.985 else sc
		":", ",":
			nm = "pedra" if r1 > 0.988 and flip else ""
			sc = 0.8
		"r", "k":
			nm = "pedregulho" if r1 < 0.07 else ""
		"n":
			nm = "pinheiro_neve" if r1 < 0.07 else ("pedra2" if r1 > 0.985 else "")
			sc = 0.9 if r1 > 0.985 else sc
		"g":
			nm = "arvore_morta" if r1 < 0.06 else ""
		"v", "w":
			nm = "arvore_morta" if r1 < 0.035 else ("pedregulho" if r1 > 0.97 else "")
			sc *= 0.8 if r1 > 0.97 else 1.0
	if nm == "":
		return Vector3.ZERO
	for c: Vector3 in clareiras:
		if absf(x - c.x) < c.z and absf(y - c.y) < c.z:
			return Vector3.ZERO
	var og := Vector2(x + map.tile_rand(x, y, 1) * 0.6 + 0.2, y + map.tile_rand(x, y, 2) * 0.6 + 0.2)
	var peg := Cenario.pegada(Cenario.nome(map, nm, og), flip, sc)
	if peg.is_empty():
		return Vector3(og.x, og.y, 0.17)
	var cx := Cenario.caixa(peg)
	og += cx.get_center()
	return Vector3(og.x, og.y, maxf(cx.size.x, cx.size.y) * 0.5)


func ents_() -> Node2D:
	return ilha.entities
