extends Node
## Ir até um ponto do mapa (clique no minimapa ou no mapa grande): acha o caminho pelo chão que
## dá para andar, desviando de água, paredes e obstáculos, e leva o personagem ponto a ponto.
## Qualquer toque ou tecla do jogador cancela. Filho do jogador. Sem class_name.

const MARGEM := 30        # tiles em volta da caixa entre a origem e o destino
const LIMITE := 90000     # células da grade (mais que isso: o destino é longe demais)

var pl: Node2D
var _caminho := PackedVector2Array()   # pontos (tiles)
var _meu := Vector2.INF                # o alvo que eu pus no jogador
var _parado := 0.0
var _ultimo := Vector2.ZERO
var destino := Vector2.INF             # posição final no mundo (tela)
var _bloqueios := {}                   # tiles onde o personagem emperrou (obstáculo que o mapa não mostra)
var _tentativas := 0
var motivo_fim := ""   # por que o último caminho acabou (diagnóstico)


func ativo() -> bool:
	return not _caminho.is_empty()


func cancelar() -> void:
	_bloqueios = {}
	_tentativas = 0
	_caminho = PackedVector2Array()
	_meu = Vector2.INF
	destino = Vector2.INF


## Tile andável mais perto do ponto (procura em volta).
func _perto(g: Vector2i) -> Vector2i:
	for r in 9:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var t := g + Vector2i(dx, dy)
				if t.x >= 0 and t.y >= 0 and Actor.walkable.call(Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5))):
					return t
	return Vector2i(-1, -1)


## Começa a ir para a posição do mundo (tela). Devolve "" se deu certo, ou o motivo.
func ir(mundo: Vector2) -> String:
	cancelar()
	return _planejar(mundo)


## Tem algo sólido (casa, estátua, árvore, pedra) onde cabe o personagem neste tile? O mapa de
## terreno não mostra esses obstáculos, a física mostra.
func _obstruido(t: Vector2i) -> bool:
	var espaco: PhysicsDirectSpaceState2D = pl.get_world_2d().direct_space_state
	var forma := CircleShape2D.new()
	forma.radius = 12.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.transform = Transform2D(0.0, Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5)))
	q.collision_mask = pl.collision_mask
	q.exclude = [pl.get_rid()]
	for r: Dictionary in espaco.intersect_shape(q, 4):
		var c = r.collider
		if not (c is CharacterBody2D) and not (c is Node and c.is_in_group("portao")):  # monstros, jogadores e portões não contam
			return true
	return false


func _planejar(mundo: Vector2) -> String:
	# a física (móveis, paredes) entra como custo dentro do A*; só emperrar de verdade vira parede (_bloqueios)
	return _planejar_terreno(mundo)


const VIZINHOS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const MAX_EXPANSOES := 60000
const PENALIDADE_PAREDE := 25.0
var _anda := {}      # tile -> andável (cache do plano atual)
var _passos := {}    # (a, b) -> dá para ir de um tile ao outro sem bater em parede
var _cheios := {}    # tile -> tem algo sólido em cima (móvel, pedra, árvore)


func _andavel(t: Vector2i, caixa: Rect2i) -> bool:
	if not caixa.has_point(t) or _bloqueios.has(t):
		return false
	if not _anda.has(t):
		_anda[t] = Actor.walkable.call(Iso.to_screen(Vector2(t.x + 0.5, t.y + 0.5)))
	return _anda[t]


func _cheio(t: Vector2i) -> bool:
	if not _cheios.has(t):
		_cheios[t] = _obstruido(t)
	return _cheios[t]


## Do centro de um tile ao do vizinho há parede no meio? As paredes ficam entre os tiles: o mapa de
## terreno não mostra, só a física. Monstros, jogadores e portões não contam.
func _passa(a: Vector2i, b: Vector2i) -> bool:
	var chave := Vector4i(a.x, a.y, b.x, b.y)
	if _passos.has(chave):
		return _passos[chave]
	var espaco: PhysicsDirectSpaceState2D = pl.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Iso.to_screen(Vector2(a.x + 0.5, a.y + 0.5)), Iso.to_screen(Vector2(b.x + 0.5, b.y + 0.5)), pl.collision_mask)
	var fora: Array[RID] = [pl.get_rid()]
	var livre := true
	for volta in 4:
		q.exclude = fora
		var r: Dictionary = espaco.intersect_ray(q)
		if r.is_empty():
			break
		var c = r.collider
		if (c is CharacterBody2D) or (c is Node and c.is_in_group("portao")):
			fora.append(r.rid)
			continue
		livre = false
		break
	_passos[chave] = livre
	_passos[Vector4i(b.x, b.y, a.x, a.y)] = livre
	return livre


## A* que confere cada passo com a física (só olha os tiles que visita). Devolve os tiles do caminho.
func _achar(de: Vector2i, para: Vector2i, caixa: Rect2i) -> Array[Vector2i]:
	_anda = {}
	_passos = {}
	_cheios = {}
	var vazio: Array[Vector2i] = []
	if not _andavel(para, caixa):
		# o destino em si está tomado (baú, móvel): vale o tile livre mais perto dele
		var achou := false
		for r in range(1, 5):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var t := para + Vector2i(dx, dy)
					if not achou and maxi(absi(dx), absi(dy)) == r and _andavel(t, caixa):
						para = t
						achou = true
			if achou:
				break
		if not achou:
			return vazio
	var custo := {de: 0.0}
	var veio := {}
	var aberto: Array = [[0.0, de]]  # heap mínimo de [prioridade, tile]
	var fechado := {}
	var expansoes := 0
	while not aberto.is_empty():
		var topo: Array = _tirar(aberto)
		var t: Vector2i = topo[1]
		if fechado.has(t):
			continue
		fechado[t] = true
		if t == para:
			var rota: Array[Vector2i] = [t]
			while veio.has(rota[0]):
				rota.push_front(veio[rota[0]])
			return rota
		expansoes += 1
		if expansoes > MAX_EXPANSOES:
			break
		for d: Vector2i in VIZINHOS:
			var n := t + d
			if fechado.has(n) or not _andavel(n, caixa):
				continue
			if d.x != 0 and d.y != 0 and not (_andavel(t + Vector2i(d.x, 0), caixa) and _andavel(t + Vector2i(0, d.y), caixa)):
				continue  # diagonal só se os dois lados estão livres
			# parede no meio do passo ou móvel no tile: não proíbe (o raio pode bater no batente de uma porta), só encarece
			var c: float = float(custo[t]) + (1.4142 if d.x != 0 and d.y != 0 else 1.0)
			if not _passa(t, n):
				c += PENALIDADE_PAREDE
			if _cheio(n):
				c += PENALIDADE_PAREDE
			if not custo.has(n) or c < float(custo[n]):
				custo[n] = c
				veio[n] = t
				_por(aberto, [c + Vector2(n).distance_to(Vector2(para)), n])
	return vazio


func _por(h: Array, e: Array) -> void:
	h.append(e)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if float(h[p][0]) <= float(h[i][0]):
			break
		var tmp = h[p]
		h[p] = h[i]
		h[i] = tmp
		i = p


func _tirar(h: Array) -> Array:
	var topo: Array = h[0]
	var ult: Array = h.pop_back()
	if not h.is_empty():
		h[0] = ult
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and float(h[l][0]) < float(h[m][0]):
				m = l
			if r < h.size() and float(h[r][0]) < float(h[m][0]):
				m = r
			if m == i:
				break
			var tmp = h[m]
			h[m] = h[i]
			h[i] = tmp
			i = m
	return topo


func _planejar_terreno(mundo: Vector2) -> String:
	_caminho = PackedVector2Array()
	var de := Vector2i(Iso.to_grid(pl.global_position).floor())
	var para := _perto(Vector2i(Iso.to_grid(mundo).floor()))
	if para.x < 0:
		return "Não dá para ir até lá"
	if de == para:
		return ""
	var caixa := Rect2i(de, Vector2i.ONE).expand(para).grow(MARGEM)
	var inicio := caixa.position.max(Vector2i.ZERO)
	caixa = Rect2i(inicio, caixa.end - inicio)
	if caixa.get_area() > LIMITE:
		return "Muito longe: escolha um ponto mais perto"
	var ids := _achar(de, para, caixa)
	if ids.is_empty():
		return "Não há caminho até lá"
	for i in range(1, ids.size()):
		_caminho.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	destino = Iso.to_screen(_caminho[_caminho.size() - 1])
	_parado = 0.0
	_ultimo = pl.global_position
	pl.marker.show_at(destino)
	return ""


## O corpo vai em linha reta de `a` até `b` sem bater em nada sólido (monstros e portões não contam)?
func _reto(espaco: PhysicsDirectSpaceState2D, a: Vector2, b: Vector2) -> bool:
	var forma := CircleShape2D.new()
	forma.radius = 9.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.transform = Transform2D(0.0, a)
	q.motion = b - a
	q.collision_mask = pl.collision_mask
	q.exclude = [pl.get_rid()]
	var r: PackedFloat32Array = espaco.cast_motion(q)
	return r.size() >= 2 and r[0] >= 1.0


func _physics_process(delta: float) -> void:
	if _caminho.is_empty():
		return
	if pl.dead or pl._direcao_entrada() != Vector2.ZERO or (pl.target != null and _meu != Vector2.INF and pl.target.distance_to(_meu) > 2.0):
		motivo_fim = "outro comando"
		cancelar()  # o jogador mandou outra coisa
		return
	var g := Iso.to_grid(pl.global_position)
	while _caminho.size() > 1 and g.distance_to(_caminho[0]) < 0.9:
		_caminho.remove_at(0)
	if _caminho.size() == 1 and g.distance_to(_caminho[0]) < 0.9:
		motivo_fim = "chegou"
		cancelar()
		pl.target = null
		return
	# atalho: vai direto para o ponto mais longe do caminho que o corpo alcança em linha reta (não precisa
	# passar no centro de cada tile; em loja cheia de móvel isso é o que destrava)
	var espaco: PhysicsDirectSpaceState2D = pl.get_world_2d().direct_space_state
	for i in range(mini(_caminho.size() - 1, 5), 0, -1):
		if _reto(espaco, pl.global_position, Iso.to_screen(_caminho[i])):
			for k in i:
				_caminho.remove_at(0)
			break
	_meu = Iso.to_screen(_caminho[0])
	pl.target = _meu
	_parado += delta
	if _parado >= 0.8:
		if pl.global_position.distance_to(_ultimo) < 8.0:
			# emperrou num obstáculo que o mapa não mostra: marca o tile e faz outro caminho
			var mundo := destino
			_tentativas += 1
			_bloqueios[Vector2i(_caminho[0].floor())] = true
			var re := "" if _tentativas <= 80 else "muitas tentativas"
			if re == "":
				re = _planejar(mundo)
			if re != "":
				motivo_fim = re
				cancelar()
				pl.target = null
				pl._msg("Parou: algo bloqueou o caminho", Color(1.0, 0.7, 0.5))
				return
			destino = mundo
		_parado = 0.0
		_ultimo = pl.global_position
