extends RefCounted
## Teste (--teste-morador): um morador com o caminho barrado pelo jogador passa andando, sem saltar pela tela. "MORADOR OK".


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(2.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 1.0e9
	var n := Npc.new().configure("Teste", {}, [], "S")
	n.body_path = "res://assets/npcs/viajante/sprites.json"
	var ini: Vector2 = Iso.to_screen(WorldMap.CAMPO_MEIO)
	n.position = ini
	ilha.entities.add_child(n)
	p.global_position = ini + Vector2(70, 0)
	await tree.physics_frame
	var fim := [false]
	n.ir_por([ini + Vector2(400, 0)], func(): fim[0] = true)
	var antes := n.global_position
	var salto := 0.0
	var t := 0.0
	while not fim[0] and t < 20.0:
		await tree.physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if n.global_position.x < p.global_position.x:      # fica sempre na frente dele
			p.velocity = Vector2.ZERO
		salto = maxf(salto, n.global_position.distance_to(antes))
		antes = n.global_position
	print("MORADOR chegou=%s em %.1f s, maior salto %.1f px" % [fim[0], t, salto])
	print("MORADOR OK" if fim[0] and salto < 12.0 else "MORADOR FALHOU")
	tree.quit()
