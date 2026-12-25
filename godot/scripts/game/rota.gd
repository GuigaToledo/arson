extends Node
## Buscador de rotas do mundo inteiro, para o andar sozinho (game/caminho.gd). Um nó só, filho da ilha.
## Regra do dono: a rota segue pela estrada; se um portal que o jogador já ativou encurta o tempo, vai por
## ele; perto do destino sai da estrada e corta reto pelo mapa.
##  - Mundo: uma grade de um ponto por tile. Terreno, árvores e pedras já entram bloqueados.
##  - Cidade: uma grade de meio tile feita com a física, porque as paredes ficam entre os tiles.
## Tudo que é pesado roda fora da linha principal; aqui só ficam fatias curtas. Sem class_name.

const Decor := preload("res://scripts/world/continent_decor.gd")

const ESTRADA := ":=#"       # estrada de terra, ponte e calçamento
const FORA := 3.0            # quanto custa cada passo fora da estrada (na estrada: 1)
const BEIRA := 1.2           # beirada da estrada: prefere andar no meio dela
const CASA := 4.0            # tiles de dentro das casas (a grade fina é que resolve as portas)
const PERTO := 28.0          # a esta distância do destino a estrada deixa de ser preferida
const FOLGA := 12.5          # raio (px) livre em volta de cada ponto da grade da cidade (o corpo tem 11)
const PEDACO_MIN := 150      # pedaço de terra menor que isto é um bolsão entre pedras, não um lugar
const ESPERA_PORTAL := 0.5   # segundos parado em cima do portal
const GANHO_MIN := 2.0       # o portal precisa poupar pelo menos isto (segundos)
const MAX_BUSCAS := 10
const FATIA_US := 900        # por passo de física, enquanto mede a cidade
const FATIA_PRESSA_US := 2500

var isl: Node2D
var _fase := 0               # 0 parado, 1 montando o mundo, 2 medindo a cidade, 3 fechando, 4 pronta
var _tarefa := -1
var _espera := 1.5
var _map: WorldMap
var _w := 0
var _h := 0
var _terra := PackedByteArray()
var _grade: AStarGrid2D
var _parte := PackedInt32Array()   # pedaço de terra de cada tile (0 = não se anda)
var _tam := {}
var _area := Rect2i()              # tiles cobertos pela grade fina
var _fw := 0
var _fh := 0
var _fino: AStarGrid2D
var _fino_ok := PackedByteArray()  # 0 bloqueado, 1 livre, 2 livre e ligado à rua
var _fino_i := 0
var _guardadas: Array = []         # últimas buscas: [destino, tiles]
var _soltar := []                  # bloqueios provisórios a desfazer: ["t" ou "f", ponto]
var _mudar: Array = []             # bloqueios pedidos enquanto uma conta estava rodando
var _pedido := {}
var _quando := Callable()
var _resposta := {}
var ms_ultima := 0.0               # tempo da última conta (fora do quadro)
var ms_preparo := [0.0, 0.0, 0.0]  # mundo, cidade, fecho
var passos := 0
var passos_lentos := 0             # passaram de 4 ms
var us_pior_fatia := 0             # maior tempo gasto num passo na linha principal


func _ready() -> void:
	name = "Rota"
	add_to_group("rota")


func _exit_tree() -> void:
	if _tarefa >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1


func pronta() -> bool:
	return _fase == 4


## Pede uma rota; `quando` recebe a resposta (ver `calcular`). Um pedido novo toma o lugar do anterior.
func pedir(p: Dictionary, quando: Callable) -> void:
	_pedido = p
	_quando = quando
	_espera = 0.0


func desistir() -> void:
	_pedido = {}
	_quando = Callable()


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_passo(delta)
	t0 = Time.get_ticks_usec() - t0
	us_pior_fatia = maxi(us_pior_fatia, t0)
	passos += 1
	passos_lentos += 1 if t0 > 4000 else 0


func _passo(delta: float) -> void:
	if _tarefa >= 0:
		if not WorkerThreadPool.is_task_completed(_tarefa):
			return
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		match _fase:
			1:
				_fase = 2
			3:
				_fase = 4
			4:
				var r := _resposta
				_resposta = {}
				var q := _quando
				if r.get("n", -1) == _pedido.get("n", -2):   # o pedido não mudou no meio da conta
					_pedido = {}
					_quando = Callable()
					if q.is_valid():
						q.call(r)
		return
	match _fase:
		0:
			_espera -= delta
			if _espera <= 0.0 and isl != null and isl.get("map") != null:
				_map = isl.map
				_area = isl.CIDADE.grow(3)
				_anotar_pecas()
				_fase = 1
				_tarefa = WorkerThreadPool.add_task(_montar_mundo)
		2:
			if _medir_cidade(FATIA_US if _pedido.is_empty() else FATIA_PRESSA_US):
				_fase = 3
				_tarefa = WorkerThreadPool.add_task(_fechar_cidade)
		4:
			if not _mudar.is_empty():
				for m: Array in _mudar:
					_aplicar(m[0], m[1])
				_mudar.clear()
			if not _pedido.is_empty():
				_tarefa = WorkerThreadPool.add_task(_atender.bind(_pedido))


func _atender(p: Dictionary) -> void:
	_resposta = calcular(p)
	_resposta["n"] = p.get("n", 0)


# ------------------------------------------------------------ preparo
func _montar_mundo() -> void:
	var t0 := Time.get_ticks_usec()
	_w = _map.w
	_h = _map.h
	_terra.resize(_w * _h)
	_grade = AStarGrid2D.new()
	_grade.region = Rect2i(0, 0, _w, _h)
	_grade.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grade.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grade.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grade.update()
	for y in _h:
		var linha: String = _map.rows[y].rpad(_w, "~")
		var bytes := linha.to_ascii_buffer()
		for x in _w:
			_terra[y * _w + x] = bytes[x]
	var barra := WorldMap.BLOCKED.to_ascii_buffer()
	var est := ESTRADA.to_ascii_buffer()
	var casa := "I".to_ascii_buffer()[0]
	var cidade: Rect2i = isl.CIDADE.grow(3)
	for y in _h:
		for x in _w:
			var c := _terra[y * _w + x]
			var t := Vector2i(x, y)
			if barra.has(c):
				_grade.set_point_solid(t)
				continue
			if est.has(c):
				var meio := true
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := t + d
					meio = meio and q.x >= 0 and q.y >= 0 and q.x < _w and q.y < _h and est.has(_terra[q.y * _w + q.x])
				if not meio:
					_grade.set_point_weight_scale(t, BEIRA)
			else:
				_grade.set_point_weight_scale(t, CASA if c == casa else FORA)
			if cidade.has_point(t):
				continue   # a cidade e o entorno da muralha não têm mato
			var s := Decor.solido(_map, x, y, String.chr(c))
			if s.z > 0.0:
				_tapar(Vector2(s.x, s.y), s.z)
	# em volta dos portais: passar por cima sem querer abriria a viagem
	for p in _portais_do_mundo:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var t := Vector2i(p.floor()) + Vector2i(dx, dy)
				if _grade.is_in_boundsv(t):
					_grade.set_point_weight_scale(t, 12.0)
		for d: Vector2 in [Vector2(0.37, -0.62), Vector2(-0.62, 0.37)]:   # os dois pilares
			_grade.set_point_solid(Vector2i((p + d).floor()))
	for r in _rochas_do_mundo:
		if not cidade.has_point(Vector2i(r)):
			_tapar(r, 0.27)
	_repartir()
	ms_preparo[0] = (Time.get_ticks_usec() - t0) / 1000.0


var _portais_do_mundo: Array[Vector2] = []   # o da cidade é o primeiro
var _rochas_do_mundo: Array[Vector2] = []


## Portais e rochas de minério do mapa todo (existem sempre, mesmo longe do jogador).
func _anotar_pecas() -> void:
	for p in get_tree().get_nodes_in_group("portais"):
		if p.name == "PortalIlhas":
			_portais_do_mundo.push_front(p.origem)
		else:
			_portais_do_mundo.append(p.origem)
	for r in get_tree().get_nodes_in_group("rochas"):
		_rochas_do_mundo.append(Iso.to_grid(r.global_position))


## Bloqueia o tile da peça (centro e meio lado, em tiles). Os vizinhos em que uma pedra grande só entra
## um pedaço ficam caros: em terra estreita às vezes é por ali que se passa.
func _tapar(c: Vector2, meio: float) -> void:
	_grade.set_point_solid(Vector2i(c.floor()))
	if meio < 0.25:
		return   # tronco: cabe no próprio tile
	var a := Vector2i((c - Vector2(meio, meio) + Vector2(0.08, 0.08)).floor())
	var b := Vector2i((c + Vector2(meio, meio) - Vector2(0.08, 0.08)).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _grade.is_in_bounds(x, y):
				_grade.set_point_weight_scale(Vector2i(x, y), 12.0)


## Numera os pedaços de terra: dois tiles com o mesmo número têm caminho a pé entre si.
func _repartir() -> void:
	_parte.resize(_w * _h)
	_parte.fill(-1)
	_tam = {}
	var n := 0
	var fila := PackedInt32Array()
	for y in _h:
		for x in _w:
			var i := y * _w + x
			if _parte[i] != -1:
				continue
			if _grade.is_point_solid(Vector2i(x, y)):
				_parte[i] = 0
				continue
			n += 1
			fila.clear()
			fila.append(i)
			_parte[i] = n
			var k := 0
			while k < fila.size():
				var j := fila[k]
				k += 1
				var jx := j % _w
				var jy := j / _w
				if jx > 0 and _parte[j - 1] == -1:
					_marcar(j - 1, n, fila)
				if jx < _w - 1 and _parte[j + 1] == -1:
					_marcar(j + 1, n, fila)
				if jy > 0 and _parte[j - _w] == -1:
					_marcar(j - _w, n, fila)
				if jy < _h - 1 and _parte[j + _w] == -1:
					_marcar(j + _w, n, fila)
			_tam[n] = fila.size()


func _marcar(j: int, n: int, fila: PackedInt32Array) -> void:
	if _grade.is_point_solid(Vector2i(j % _w, j / _w)):
		_parte[j] = 0
	else:
		_parte[j] = n
		fila.append(j)


## Uma fatia da medição da cidade com a física. true = acabou.
func _medir_cidade(limite_us: int) -> bool:
	if _fino_ok.is_empty():
		_fw = _area.size.x * 2 + 1
		_fh = _area.size.y * 2 + 1
		_fino_ok.resize(_fw * _fh)
	var t0 := Time.get_ticks_usec()
	var espaco := isl.get_world_2d().direct_space_state
	var q := _consulta(FOLGA)
	var total := _fino_ok.size()
	while _fino_i < total:
		for lote in 24:
			if _fino_i >= total:
				break
			var g := _no_mundo(Vector2i(_fino_i % _fw, _fino_i / _fw))
			_fino_ok[_fino_i] = 1 if _pisa(g) and _vazio(espaco, q, g) else 0
			_fino_i += 1
		if Time.get_ticks_usec() - t0 > limite_us:
			break
	ms_preparo[1] += (Time.get_ticks_usec() - t0) / 1000.0
	return _fino_i >= total


static func _consulta(raio: float) -> PhysicsShapeQueryParameters2D:
	var forma := CircleShape2D.new()
	forma.radius = raio
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.collision_mask = 1
	return q


## Nada fixo (parede, móvel, pedra) no ponto? Gente, monstros e portões (abrem sozinhos) não contam.
static func _vazio(espaco: PhysicsDirectSpaceState2D, q: PhysicsShapeQueryParameters2D, g: Vector2) -> bool:
	q.transform = Transform2D(0.0, Iso.to_screen(g))
	for r: Dictionary in espaco.intersect_shape(q, 6):
		if not passa_por(r.collider):
			return false
	return true


static func passa_por(c: Object) -> bool:
	return c is CharacterBody2D or (c is Node and (c as Node).is_in_group("portao"))


## O terreno deixa pisar no ponto, com uma folga pequena (os pontos da grade fina caem na divisa dos tiles).
func _pisa(g: Vector2) -> bool:
	for d: Vector2 in [Vector2(0.16, 0.16), Vector2(-0.16, 0.16), Vector2(0.16, -0.16), Vector2(-0.16, -0.16)]:
		if not _map.walkable_grid(g + d):
			return false
	return true


func _no_mundo(n: Vector2i) -> Vector2:
	return Vector2(_area.position) + Vector2(n) * 0.5


func _fechar_cidade() -> void:
	var t0 := Time.get_ticks_usec()
	_fino = AStarGrid2D.new()
	_fino.region = Rect2i(0, 0, _fw, _fh)
	_fino.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_fino.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_fino.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_fino.update()
	for i in _fino_ok.size():
		if _fino_ok[i] == 0:
			_fino.set_point_solid(Vector2i(i % _fw, i / _fw))
	for p in _portais_do_mundo:
		if Rect2(_area).has_point(p):
			var c := Vector2i(((p - Vector2(_area.position)) * 2.0).round())
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if _fino.is_in_bounds(c.x + dx, c.y + dy):
						_fino.set_point_weight_scale(c + Vector2i(dx, dy), 8.0)
	# o que está ligado à rua (o portal da cidade fica nela)
	var ini := Vector2i(((_rua() - Vector2(_area.position)) * 2.0).round())
	var fila := PackedInt32Array([ini.y * _fw + ini.x])
	_fino_ok[fila[0]] = 2
	var k := 0
	while k < fila.size():
		var j := fila[k]
		k += 1
		var jx := j % _fw
		var jy := j / _fw
		for v: Vector2i in [Vector2i(jx - 1, jy), Vector2i(jx + 1, jy), Vector2i(jx, jy - 1), Vector2i(jx, jy + 1)]:
			if v.x >= 0 and v.y >= 0 and v.x < _fw and v.y < _fh and _fino_ok[v.y * _fw + v.x] == 1:
				_fino_ok[v.y * _fw + v.x] = 2
				fila.append(v.y * _fw + v.x)
	ms_preparo[2] = (Time.get_ticks_usec() - t0) / 1000.0


## Um ponto da rua, na cidade (onde se chega pelos portais de volta).
func _rua() -> Vector2:
	return _portais_do_mundo[0] + Vector2(3.0, 0.0) if not _portais_do_mundo.is_empty() else Vector2(289.0, 343.0)


# ------------------------------------------------------------ bloqueios achados andando
## O caminho bateu em algo no ponto `g` (tiles): esta viagem passa a desviar dele. false = já estava bloqueado.
func bloquear(g: Vector2) -> bool:
	if _fase != 4:
		return false
	var pts: Array = []
	if Rect2(_area).grow(-0.5).has_point(g):
		var n := Vector2i(((g - Vector2(_area.position)) * 2.0).floor())
		for v: Vector2i in [n, n + Vector2i(1, 0), n + Vector2i(0, 1), n + Vector2i(1, 1)]:
			if not _fino.is_point_solid(v):
				pts.append(["f", v])
	else:
		var t := Vector2i(g.floor())
		if _grade.is_in_boundsv(t) and not _grade.is_point_solid(t):
			pts.append(["t", t])
	for p: Array in pts:
		if _tarefa >= 0:
			_mudar.append(p)
		else:
			_aplicar(p[0], p[1])
	return not pts.is_empty()


func _aplicar(qual: String, p: Vector2i) -> void:
	if qual == "s":
		for s: Array in _soltar:
			(_fino if s[0] == "f" else _grade).set_point_solid(s[1], false)
		_soltar.clear()
	else:
		var gr := _fino if qual == "f" else _grade
		if not gr.is_in_boundsv(p) or gr.is_point_solid(p):
			return
		gr.set_point_solid(p)
		_soltar.append([qual, p])
	_guardadas.clear()


## Desfaz os bloqueios provisórios.
func soltar() -> void:
	if _soltar.is_empty() and _mudar.is_empty():
		return
	if _tarefa >= 0 or _fase != 4:
		_mudar.append(["s", Vector2i.ZERO])
	else:
		_aplicar("s", Vector2i.ZERO)


# ------------------------------------------------------------ a conta (roda fora da linha principal)
func _byte(t: Vector2i) -> int:
	return _terra[t.y * _w + t.x] if t.x >= 0 and t.y >= 0 and t.x < _w and t.y < _h else 126


func na_estrada(t: Vector2i) -> bool:
	return ESTRADA.contains(String.chr(_byte(t)))


func _dentro(g: Vector2) -> bool:
	return _byte(Vector2i(g.floor())) == 73   # "I": piso de dentro das casas


## Pedaço de terra do tile (0 = não se anda ali).
func parte_de(t: Vector2i) -> int:
	return _parte[t.y * _w + t.x] if t.x >= 0 and t.y >= 0 and t.x < _w and t.y < _h else 0


## Tile andável mais perto de `g`: do pedaço `parte` (ou de qualquer pedaço grande, se 0). x < 0 = nenhum.
func _pisar(g: Vector2, parte: int, raio: int) -> Vector2i:
	var c := Vector2i(g.floor())
	var melhor := Vector2i(-1, -1)
	var md := INF
	for r in raio + 1:
		if float(r) - 1.0 > md:
			break
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := c + Vector2i(dx, dy)
				var pt := parte_de(t)
				if pt <= 0 or (pt != parte if parte > 0 else int(_tam[pt]) < PEDACO_MIN) or _grade.is_point_solid(t):
					continue
				var d := (Vector2(t) + Vector2(0.5, 0.5)).distance_to(g)
				if d < md:
					md = d
					melhor = t
	return melhor


## Busca no mundo: tiles de `a` até `b`, pela estrada, e cortando reto quando perto de `b`.
func _tiles(a: Vector2i, b: Vector2i) -> Array:
	for g: Array in _guardadas:
		if g[0] == b:
			var k: int = (g[1] as Array).find(a)
			if k >= 0:
				return (g[1] as Array).slice(k)
	var leves := {}
	var r := int(PERTO)
	for y in range(maxi(0, b.y - r), mini(_h, b.y + r + 1)):
		for x in range(maxi(0, b.x - r), mini(_w, b.x + r + 1)):
			var t := Vector2i(x, y)
			if Vector2(t - b).length() > PERTO:
				continue
			var p := _grade.get_point_weight_scale(t)
			if p > 1.0 and p < CASA:
				leves[t] = p
				_grade.set_point_weight_scale(t, 1.0)
	var ids: Array = _grade.get_id_path(a, b)
	for t: Vector2i in leves:
		_grade.set_point_weight_scale(t, leves[t])
	_guardadas.push_front([b, ids])
	if _guardadas.size() > 12:
		_guardadas.pop_back()
	return ids


static func _comprimento(ids: Array) -> float:
	var d := 0.0
	for i in range(1, ids.size()):
		d += Vector2(ids[i] - ids[i - 1]).length()
	return d


static func medida(pts: PackedVector2Array) -> float:
	var d := 0.0
	for i in range(1, pts.size()):
		d += pts[i].distance_to(pts[i - 1])
	return d


## A melhor rota de `p.de` até um dos `p.alvos` (tiles). Pedido:
##   de, alvos, vel (tiles por segundo), voa, portais {nome: chegada}, portal (o da cidade), chegada_cidade,
##   ilhas [{nome, chegada, volta, motivo}] (motivo "" = o jogador já pode ir)
## Resposta: motivo ("" = deu certo), alvo, trechos [{pontos, para, volta}], via (nome do portal), segundos.
## Cada trecho acaba no destino ou em cima de um portal (`para` = aonde ele leva, em tiles).
func calcular(p: Dictionary) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var r := _calcular(p)
	ms_ultima = (Time.get_ticks_usec() - t0) / 1000.0
	r["ms"] = ms_ultima
	return r


func _calcular(p: Dictionary) -> Dictionary:
	var de: Vector2 = p.de
	var vel: float = maxf(0.5, p.vel)
	var voa: bool = p.voa
	var portal: Vector2 = p.portal
	var t_portal := _pisar(portal, 0, 3) if portal != Vector2.INF else Vector2i(-1, -1)
	var parte_cidade := parte_de(t_portal) if t_portal.x >= 0 else 0
	# de onde ele está: um chão ligado à cidade ou a uma ilha; só na falta deles, um canto isolado qualquer
	var conhecidas := {parte_cidade: true}
	for il: Dictionary in p.ilhas:
		conhecidas[parte_de(Vector2i((il.chegada as Vector2).floor()))] = true
	var de_t := Vector2i(-1, -1)
	for pt: int in conhecidas:
		var c := _pisar(de, pt, 40 if voa else 8) if pt > 0 else Vector2i(-1, -1)
		if c.x >= 0 and (de_t.x < 0 or Vector2(c).distance_to(de) < Vector2(de_t).distance_to(de)):
			de_t = c
	if de_t.x < 0:
		de_t = _pisar(de, 0, 8)
	if de_t.x < 0:
		return {"motivo": "Não há caminho a partir daqui"}
	var parte_eu := parte_de(de_t)
	# onde dá para começar: daqui mesmo e, se for ilha, também da cidade (portal de volta)
	var bases: Array = [{"g": de, "t": de_t, "parte": parte_eu, "volta": Vector2.INF, "seg": 0.0}]
	if parte_eu != parte_cidade and parte_cidade > 0:
		for il: Dictionary in p.ilhas:
			var v: Vector2 = il.volta
			var vt := _pisar(v, parte_eu, 3)
			if vt.x >= 0 and parte_de(Vector2i(v.floor())) == parte_eu:
				var seg := (_comprimento(_tiles(de_t, vt)) if not voa else de.distance_to(v)) / vel + ESPERA_PORTAL
				bases.append({"g": p.chegada_cidade, "t": _pisar(p.chegada_cidade, parte_cidade, 4), "parte": parte_cidade, "volta": v, "seg": seg})
				break
	elif parte_cidade > 0:
		# um portal do campo já ativo, aqui perto, também leva de volta à cidade
		var perto: Array = p.portais.keys()
		perto.sort_custom(func(a, b): return de.distance_squared_to(p.portais[a]) < de.distance_squared_to(p.portais[b]))
		for nome: String in perto.slice(0, 2):
			var v: Vector2 = p.portais[nome]
			if parte_de(_pisar(v, parte_eu, 3)) == parte_eu:
				bases.append({"g": p.chegada_cidade, "t": _pisar(p.chegada_cidade, parte_cidade, 4), "parte": parte_cidade, "volta": v,
					"seg": de.distance_to(v) / vel + ESPERA_PORTAL + GANHO_MIN, "nome": nome, "medir": true})
	# as saídas do portal da cidade que o jogador já pode usar
	var saidas: Array = []
	var fechada := ""
	for nome: String in p.portais:
		saidas.append([nome, p.portais[nome]])
	for il: Dictionary in p.ilhas:
		if str(il.motivo) == "":
			saidas.append([il.nome, il.chegada])
	var opcoes: Array = []
	var tem_chao := false
	for alvo: Vector2 in p.alvos:
		var at := _pisar(alvo, parte_eu, 7)
		if at.x < 0:
			at = _pisar(alvo, 0, 7)
		if at.x < 0:
			continue
		tem_chao = true
		var pa := parte_de(at)
		for b: Dictionary in bases:
			if b.parte == pa:
				opcoes.append({"alvo": alvo, "at": at, "b": b, "via": "", "min": b.seg + (b.g as Vector2).distance_to(alvo) / vel})
			if b.has("nome"):         # de um portal do campo direto para outro, sem passar pela cidade
				for s: Array in saidas:
					var sd := _pisar(s[1], pa, 3)
					if sd.x >= 0 and s[0] != b.nome:
						opcoes.append({"alvo": alvo, "at": at, "b": b, "via": s[0], "sai": s[1], "st": sd, "direto": true, "min": b.seg + (s[1] as Vector2).distance_to(alvo) / vel})
				continue
			if b.parte != parte_cidade or t_portal.x < 0:
				continue
			var ate: float = b.seg + (b.g as Vector2).distance_to(portal) / vel + ESPERA_PORTAL + GANHO_MIN
			for s: Array in saidas:
				var st := _pisar(s[1], pa, 3)
				if st.x >= 0:
					opcoes.append({"alvo": alvo, "at": at, "b": b, "via": s[0], "sai": s[1], "st": st, "min": ate + (s[1] as Vector2).distance_to(alvo) / vel})
		if opcoes.is_empty():
			for il: Dictionary in p.ilhas:
				if str(il.motivo) != "" and parte_de(_pisar(il.chegada, 0, 3)) == pa:
					fechada = il.motivo
	if opcoes.is_empty():
		return {"motivo": fechada if fechada != "" else ("Não há caminho até lá" if tem_chao else "Não dá para ir até lá")}
	opcoes.sort_custom(func(a, b): return a.min < b.min)
	var melhor := {}
	var tempo := INF
	var buscas := 0
	for o: Dictionary in opcoes:
		if float(o.min) >= tempo or buscas >= MAX_BUSCAS:
			break
		buscas += 1
		if o.b.has("medir"):      # até aqui valia a linha reta: agora o caminho de verdade até o portal do campo
			o.b.erase("medir")
			var ida := _distancia(de, de_t, o.b.volta, _pisar(o.b.volta, parte_eu, 3), voa)
			o.b.seg = ida / vel + ESPERA_PORTAL + GANHO_MIN if ida >= 0.0 else INF
		var seg: float = o.b.seg
		if seg >= tempo:
			continue
		if o.via == "":
			var d := _distancia(o.b.g, o.b.t, o.alvo, o.at, voa)
			if d < 0.0:
				continue
			seg += d / vel
		elif o.has("direto"):
			var dd := _distancia(o.sai, o.st, o.alvo, o.at, voa)
			if dd < 0.0:
				continue
			seg += dd / vel
		else:
			var d1 := _distancia(o.b.g, o.b.t, portal, t_portal, voa)
			var d2 := _distancia(o.sai, o.st, o.alvo, o.at, voa)
			if d1 < 0.0 or d2 < 0.0:
				continue
			seg += (d1 + d2) / vel + ESPERA_PORTAL + GANHO_MIN
		if seg < tempo:
			tempo = seg
			melhor = o
	if melhor.is_empty():
		return {"motivo": "Não há caminho até lá"}
	var trechos: Array = []
	if (melhor.b.volta as Vector2) != Vector2.INF:
		var v: Vector2 = melhor.b.volta
		trechos.append({"pontos": _pontos(de, de_t, v, _pisar(v, parte_eu, 3), voa), "para": melhor.sai if melhor.has("direto") else p.chegada_cidade, "portal": v})
	if melhor.has("direto"):
		trechos.append({"pontos": _pontos(melhor.sai, melhor.st, melhor.alvo, melhor.at, voa), "para": Vector2.INF, "portal": Vector2.INF})
	elif melhor.via != "":
		trechos.append({"pontos": _pontos(melhor.b.g, melhor.b.t, portal, t_portal, voa), "para": melhor.sai, "portal": portal})
		trechos.append({"pontos": _pontos(melhor.sai, melhor.st, melhor.alvo, melhor.at, voa), "para": Vector2.INF, "portal": Vector2.INF})
	else:
		trechos.append({"pontos": _pontos(melhor.b.g, melhor.b.t, melhor.alvo, melhor.at, voa), "para": Vector2.INF, "portal": Vector2.INF})
	return {"motivo": "", "alvo": melhor.alvo, "trechos": trechos, "via": melhor.via if melhor.via != "" else melhor.b.get("nome", ""),
		"segundos": tempo - (GANHO_MIN if melhor.via != "" and not melhor.has("direto") else 0.0) - (GANHO_MIN if melhor.b.has("nome") else 0.0), "buscas": buscas}


## Distância a andar (-1 = não há caminho).
func _distancia(a: Vector2, at: Vector2i, b: Vector2, bt: Vector2i, voa: bool) -> float:
	if voa:
		return a.distance_to(b)
	if at == bt:
		return a.distance_to(b)
	var ids := _tiles(at, bt)
	return _comprimento(ids) if not ids.is_empty() else -1.0


## O traçado final em tiles, com os trechos da cidade refeitos na grade fina e as curvas alisadas.
func _pontos(a: Vector2, at: Vector2i, b: Vector2, bt: Vector2i, voa: bool) -> PackedVector2Array:
	if voa:
		return _pelo_ar(a, b)
	var fa := Rect2(_area)
	var na := fa.has_point(a)
	var nb := fa.has_point(b)
	if na and nb:
		var so := _caminho_fino(a, b)
		if not so.is_empty():
			return _esticar(so, b)
	var ids := _tiles(at, bt)
	var out := PackedVector2Array([a])
	var i := 0
	while i < ids.size():
		if not _area.has_point(ids[i]):
			out.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
			i += 1
			continue
		var j := i
		while j + 1 < ids.size() and _area.has_point(ids[j + 1]):
			j += 1
		var p1: Vector2 = a if i == 0 and na else Vector2(ids[i]) + Vector2(0.5, 0.5)
		var p2: Vector2 = b if j == ids.size() - 1 and nb else Vector2(ids[j]) + Vector2(0.5, 0.5)
		var fino := _caminho_fino(p1, p2)
		if fino.is_empty():
			for k in range(i, j + 1):
				out.append(Vector2(ids[k]) + Vector2(0.5, 0.5))
		else:
			out.append_array(fino)
		i = j + 1
	if not nb and Vector2i(b.floor()) == bt:
		out[out.size() - 1] = b
	return _esticar(out, b)


## Voando: reto. Só dentro de casa as paredes seguram (game/voo_telhado.gd): entra e sai pela porta.
func _pelo_ar(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([a])
	if _dentro(a):
		for p in _caminho_fino(a, _rua()):
			out.append(p)
			if not _dentro(p):
				break
	if _dentro(b):
		var f := _caminho_fino(_rua(), b)
		var k := f.size() - 1
		while k > 0 and _dentro(f[k]):
			k -= 1
		k = maxi(0, k - 2)     # vem de frente para a porta
		out.append_array(f.slice(k))
	else:
		out.append(b)
	return out


## Ponto da grade fina, ligado à rua, mais perto de `g`. Quem está dentro de casa fica dentro de casa.
func _no_livre(g: Vector2) -> Vector2i:
	var c := Vector2i(((g - Vector2(_area.position)) * 2.0).round())
	var dentro := _dentro(g)
	var melhor := Vector2i(-1, -1)
	var md := INF
	for r in 12:
		if float(r) * 0.5 - 0.75 > md:
			break
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var n := c + Vector2i(dx, dy)
				if n.x < 0 or n.y < 0 or n.x >= _fw or n.y >= _fh or _fino_ok[n.y * _fw + n.x] != 2 or _fino.is_point_solid(n):
					continue
				var q := _no_mundo(n)
				var d := q.distance_to(g) + (0.0 if _dentro(q) == dentro else 3.0)
				if d < md:
					md = d
					melhor = n
	return melhor


func _caminho_fino(a: Vector2, b: Vector2) -> PackedVector2Array:
	var na := _no_livre(a)
	var nb := _no_livre(b)
	var out := PackedVector2Array()
	if na.x < 0 or nb.x < 0:
		return out
	for n: Vector2i in _fino.get_id_path(na, nb):
		out.append(_no_mundo(n))
	return out


## Tira os zigue-zagues da grade: liga pontos distantes em linha reta quando a reta é toda livre e não
## custa mais que o caminho (assim não troca a estrada por um atalho no mato antes da hora).
func _esticar(pts: PackedVector2Array, alvo: Vector2) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var acum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		var c := _reta(pts[i - 1], pts[i], alvo, false)
		acum.append(acum[i - 1] + c)
	var out := PackedVector2Array([pts[0]])
	var i := 0
	while i < pts.size() - 1:
		var j := mini(i + 18, pts.size() - 1)
		while j > i + 1:
			if _reta(pts[i], pts[j], alvo, true) <= acum[j] - acum[i] + 0.2:
				break
			j -= 1
		out.append(pts[j])
		i = j
	return out


## Custo de andar em linha reta de `a` a `b`; INF se algo sólido encosta na faixa do corpo (com `confere`).
func _reta(a: Vector2, b: Vector2, alvo: Vector2, confere: bool) -> float:
	var d := a.distance_to(b)
	if d < 0.001:
		return 0.0
	var dir := (b - a) / d
	var lado := Vector2(-dir.y, dir.x) * 0.27
	var n := maxi(1, ceili(d / 0.3))
	var passo := d / n
	var custo := 0.0
	var fina := Rect2(_area)
	for k in n + 1:
		var g := a + dir * (passo * k)
		var fino := fina.has_point(g)
		if confere:
			if fino:
				var u := (g - Vector2(_area.position)) * 2.0
				var f := Vector2i(u.floor())
				for v: Vector2i in [f, f + Vector2i(1, 0), f + Vector2i(0, 1), f + Vector2i(1, 1)]:
					if absf(u.x - v.x) < 0.98 and absf(u.y - v.y) < 0.98 and _fino.is_in_boundsv(v) and _fino.is_point_solid(v):
						return INF
			else:
				for s: Vector2 in [g, g + lado, g - lado]:
					var t := Vector2i(s.floor())
					if not _grade.is_in_boundsv(t) or _grade.is_point_solid(t):
						return INF
		if k == n:
			break
		var peso := 1.0
		if not fino:
			var m := g + dir * (passo * 0.5)
			var tm := Vector2i(m.floor())
			if m.distance_to(alvo) > PERTO and _grade.is_in_boundsv(tm):
				peso = _grade.get_point_weight_scale(tm)
		else:
			var no := Vector2i(((g + dir * (passo * 0.5) - Vector2(_area.position)) * 2.0).round())
			if _fino.is_in_boundsv(no):
				peso = _fino.get_point_weight_scale(no)
		custo += peso * passo
	return custo


## A linha `a`-`b` (tiles) pisa em algo bloqueado? (testes)
func pisa_em_bloqueado(a: Vector2, b: Vector2) -> Vector2:
	var n := maxi(1, ceili(a.distance_to(b) / 0.2))
	for k in n + 1:
		var g := a.lerp(b, float(k) / n)
		if Rect2(_area).has_point(g):
			if not _map.walkable_grid(g):
				return g
		elif _grade.is_point_solid(Vector2i(g.floor())):
			return g
	return Vector2.INF
