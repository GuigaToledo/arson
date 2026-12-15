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
	# acha o caminho e confere com a física; os tiles obstruídos viram parede e o caminho refaz
	for volta in 12:
		var motivo := _planejar_terreno(mundo)
		if motivo != "":
			return motivo
		var achou := false
		for p: Vector2 in _caminho:
			var t := Vector2i(p.floor())
			if not _bloqueios.has(t) and _obstruido(t):
				_bloqueios[t] = true
				achou = true
		if not achou:
			return ""
	return ""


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
	var a := AStarGrid2D.new()
	a.region = caixa
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for y in range(caixa.position.y, caixa.end.y):
		for x in range(caixa.position.x, caixa.end.x):
			if not Actor.walkable.call(Iso.to_screen(Vector2(x + 0.5, y + 0.5))):
				a.set_point_solid(Vector2i(x, y), true)
	for b: Vector2i in _bloqueios:
		if caixa.has_point(b):
			a.set_point_solid(b, true)
	a.set_point_solid(de, false)
	var ids := a.get_id_path(de, para, true)
	if ids.is_empty():
		return "Não há caminho até lá"
	for i in range(1, ids.size()):
		_caminho.append(Vector2(ids[i]) + Vector2(0.5, 0.5))
	destino = Iso.to_screen(_caminho[_caminho.size() - 1])
	_parado = 0.0
	_ultimo = pl.global_position
	pl.marker.show_at(destino)
	return ""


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
	_meu = Iso.to_screen(_caminho[0])
	pl.target = _meu
	_parado += delta
	if _parado >= 0.8:
		if pl.global_position.distance_to(_ultimo) < 8.0:
			# emperrou num obstáculo que o mapa não mostra: marca o tile e faz outro caminho
			var mundo := destino
			_tentativas += 1
			_bloqueios[Vector2i(_caminho[0].floor())] = true
			var re := "" if _tentativas <= 25 else "muitas tentativas"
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
