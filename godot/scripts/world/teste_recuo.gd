extends RefCounted
## Teste (--teste-recuo): monstro de longe se afasta de quem encosta, continua atirando e não some do lugar dele; o de perto não foge.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(3.0).timeout
	var p = ilha.player
	p.immortal_t = 9999.0
	p.set_physics_process(false)
	var f := []
	for m in tree.get_nodes_in_group("monsters"):
		m.queue_free()
	await tree.process_frame
	var campo := Vector2.ZERO
	for g in 4000:
		campo = Vector2(randi_range(200, 420), randi_range(400, 520)) + Vector2(0.5, 0.5)
		var livre := not Rules.in_city(Iso.to_screen(campo))
		for y in range(-7, 8):
			for x in range(-7, 8):
				livre = livre and ilha.map.walkable_grid(campo + Vector2(x, y))
		if livre:
			break
	for t in ["goblin_xama", "esqueleto_arqueiro", "cao_infernal", "mago_sombrio", "orc_xama", "lobo", "orc"]:
		var c := Iso.to_screen(campo)
		p.global_position = c + Vector2(60, 0)
		var m := Monster.new().configure(t, c, false, 40)
		ilha.entities.add_child(m)
		m.add_to_group("monsters")
		m.hp = 1e9
		m.max_hp = 1e9
		var golpes := 0
		var cd := 0.0
		var maior := 0.0
		var casa := 0.0
		var colado := 0.0
		var total := 0.0
		# o jogador corre atrás dele correndo (210)
		while total < 14.0:
			await tree.physics_frame
			var dt := 1.0 / Engine.physics_ticks_per_second
			total += dt
			if total > 3.0:
				p.global_position = p.global_position.move_toward(m.global_position + (p.global_position - m.global_position).normalized() * 45.0, 210.0 * dt)
			var d := Rules.gdist(m.global_position, p.global_position)
			maior = maxf(maior, d)
			casa = maxf(casa, Rules.gdist(m.global_position, m.home))
			colado += dt if d < 1.4 else 0.0
			if m._atk_cd > cd + 0.2:
				golpes += 1
			cd = m._atk_cd
		var longe: bool = float(m.info.range) > 2.0
		var ok := (maior > 2.7 and golpes >= 3 and casa < 13.0) if longe else (maior < 2.4 and golpes >= 3)
		print("RECUO %s: %s alcance %.1f, afastou até %.1f, golpes %d, longe de casa %.1f, colado %.0f%%" % ["ok" if ok else "ERRO", t, m.info.range, maior, golpes, casa, colado / total * 100.0])
		if not ok:
			f.append(t)
		m.queue_free()
		await tree.physics_frame
	print("RECUO total falhas=%d %s" % [f.size(), "OK" if f.is_empty() else str(f)])
	tree.quit()
