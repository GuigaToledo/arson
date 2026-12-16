extends Node
## Teste da barreira da borda do mapa (--teste-limite): voando, empurrado ou teleportado, o
## personagem não sai dos limites. Sem class_name: a ilha cria este nó.

var isl: Node2D
var player: Player


func _ready() -> void:
	isl = get_parent()
	_rodar.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _dentro() -> bool:
	return Actor.limite.grow(0.05).has_point(Iso.to_grid(player.global_position))


func _rodar() -> void:
	await _esperar(40)
	player = isl.player
	var ok := true
	var m: WorldMap = isl.map
	# a pé, a borda é água: não dá para pisar fora
	var fora_a_pe: bool = m.walkable_grid(Vector2(-3, 300)) or m.walkable_grid(Vector2(m.w + 3, 300)) or m.walkable_grid(Vector2(300, -3)) or m.walkable_grid(Vector2(300, m.h + 3))
	print("LIMITE pe: da para pisar fora=", fora_a_pe, " mapa=", m.w, "x", m.h)
	ok = ok and not fora_a_pe
	# voando para as quatro bordas
	player.voando = true
	player.collision_mask = 0
	for par in [[Vector2(3, 300), Vector2(-1, 0)], [Vector2(m.w - 3, 300), Vector2(1, 0)], [Vector2(300, 3), Vector2(0, -1)], [Vector2(300, m.h - 3), Vector2(0, 1)]]:
		player.global_position = Iso.to_screen(par[0])
		var dir: Vector2 = (Iso.to_screen(par[0] + par[1] * 5.0) - Iso.to_screen(par[0])).normalized()
		for i in 120:
			player.velocity = Iso.ground_velocity(dir, 600.0)
			player.move_and_slide()
			await get_tree().physics_frame
		var g := Iso.to_grid(player.global_position)
		print("LIMITE voando rumo a ", par[1], ": parou em (", snappedf(g.x, 0.1), ", ", snappedf(g.y, 0.1), ") dentro=", _dentro())
		ok = ok and _dentro()
	# teleporte para longe
	player.global_position = Iso.to_screen(Vector2(-200, 900))
	await _esperar(3)
	print("LIMITE teleporte para fora: ", Iso.to_grid(player.global_position), " dentro=", _dentro())
	ok = ok and _dentro()
	player.voando = false
	print("LIMITE OK" if ok else "LIMITE FALHOU")
	get_tree().quit()
