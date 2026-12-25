extends RefCounted
## Teste (--teste-encalhe): as invocações dão a volta em pedra, árvore, casa e água para chegar ao dono e ao inimigo.
## Mede os mesmos trajetos com o jeito antigo (reto) e com o novo.
const Desvio := preload("res://scripts/game/desvio.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(3.0).timeout
	var p = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("ENCALHE %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	for m in tree.get_nodes_in_group("monsters"):
		m.queue_free()
	await tree.process_frame
	seed(7)
	# trajetos de verdade: a reta esbarra em alguma coisa e existe volta
	var pares := []
	var tenta := 0
	while pares.size() < 16 and tenta < 60000:
		tenta += 1
		var a := Vector2(randi_range(60, 540), randi_range(60, 540)) + Vector2(0.5, 0.5)
		var b := a + Vector2.from_angle(randf() * TAU) * randf_range(6.0, 8.6)
		if not Desvio.pisa(a) or not Desvio.pisa(b) or Desvio.reta(a, b) or Rules.is_safe(Iso.to_screen(a)) or Rules.is_safe(Iso.to_screen(b)):
			continue
		var r := Desvio.achar(a, b)
		if not r.chega or r.pts.size() < 2:
			continue
		var comp: float = a.distance_to(r.pts[0])
		for i in range(1, r.pts.size()):
			comp += r.pts[i - 1].distance_to(r.pts[i])
		if comp < 22.0 and comp > a.distance_to(b) + 0.4:
			pares.append([a, b, comp])
	ve.call(pares.size() == 16, "%d trajetos com obstáculo, busca mais lenta %.1f ms" % [pares.size(), Desvio.us_pior / 1000.0])
	Desvio.us_pior = 0
	p.set_physics_process(false)
	p.collision_layer = 0
	print("ENCALHE jogador morto=%s vida=%d" % [p.dead, p.hp])
	if p.dead:
		p.dead = false
		p.hp = p.max_hp
	for modo in (["antigo", "novo"] if "--antigo" in OS.get_cmdline_user_args() else ["novo"]):
		Summon.antigo = modo == "antigo"
		for que in ["dono", "inimigo"]:
			var chegou := 0
			var saltos := 0
			var tempo := 0.0
			var ruins := []
			for par: Array in pares:
				var a: Vector2 = Iso.to_screen(par[0])
				var b: Vector2 = Iso.to_screen(par[1])
				p.global_position = b if que == "dono" else a
				var s := Summon.make(p, ["terra"], false)
				s.global_position = a
				p.get_parent().add_child(s)
				s.global_position = a
				s._onde_estava = a
				var m: Monster = null
				if que == "inimigo":
					m = Monster.new().configure("rato", b, false, 5)
					ilha.entities.add_child(m)
					m.hp = 1e9
					m.max_hp = 1e9
					m.set_physics_process(false)
					m.add_to_group("monsters")
				var t := 0.0
				var ant := s.global_position
				var ok := false
				while t < 9.0:
					await tree.physics_frame
					t += 1.0 / Engine.physics_ticks_per_second
					if s.global_position.distance_to(ant) > 60.0:
						saltos += 1
					ant = s.global_position
					if que == "dono" and Rules.gdist(s.global_position, b) < 2.6 or que == "inimigo" and is_instance_valid(m) and Rules.gdist(s.global_position, m.global_position) <= s.perto + 0.4:
						ok = true
						break
				if ok:
					chegou += 1
					tempo += t
				else:
					ruins.append(str(par[0]))
				s.queue_free()
				if m != null:
					m.queue_free()
				await tree.physics_frame
			var linha := "%s até o %s: %d de %d, média %.1f s, saltos %d %s" % [modo, que, chegou, pares.size(), tempo / maxi(1, chegou), saltos, str(ruins)]
			if modo == "antigo":
				print("ENCALHE ", linha)
			else:
				ve.call(chegou == pares.size() and saltos == 0, linha)
	# encalhada dentro de um lugar bloqueado
	for par: Array in pares.slice(0, 6):
		var preso := Vector2.INF
		for k in 40:
			var g: Vector2 = (par[0] as Vector2).lerp(par[1], k / 40.0)
			if not Desvio.pisa(g):
				preso = g
				break
		p.global_position = Iso.to_screen(par[1])
		var s := Summon.make(p, ["terra"], false)
		p.get_parent().add_child(s)
		s.global_position = Iso.to_screen(preso)
		s._onde_estava = s.global_position
		var t := 0.0
		while t < 8.0 and Rules.gdist(s.global_position, p.global_position) > 2.6:
			await tree.physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
		ve.call(t < 8.0, "saiu de dentro de %s em %.1f s" % [preso, t])
		s.queue_free()
	# dono andando sem parar por um trajeto longo, com quatro atrás
	Summon.antigo = false
	print("ENCALHE buscas=%d, mais lenta %.1f ms" % [Desvio.buscas, Desvio.us_pior / 1000.0])
	print("ENCALHE total falhas=%d %s" % [f.size(), "OK" if f.is_empty() else str(f)])
	tree.quit()
