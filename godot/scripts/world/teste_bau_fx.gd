extends RefCounted
## Teste (--teste-baufx): o desenho dos baús dos acampamentos (world/bau_fx.gd): tipo pelo nível, espera, abre, dá o prêmio e fecha.
## Com --saida=<pasta>, fotografa os três tipos fechados, abrindo e abertos.

const Fx := preload("res://scripts/world/bau_fx.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(3.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("BF %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	ve.call(Fx.tipo_do_nivel(1) == "madeira" and Fx.tipo_do_nivel(100) == "ossos" and Fx.tipo_do_nivel(250) == "inferno" and Fx.tipo_do_nivel(999) == "inferno", "tipo pelo nível")
	var camps := tree.get_nodes_in_group("baus")
	ve.call(camps.size() == 14 and camps.all(func(c): return c.desenho != null and c.bau.self_modulate.a == 0.0), "%d acampamentos com o baú novo" % camps.size())
	for c: Camp in camps:
		ve.call(ilha.map.walkable_grid(Iso.to_grid(c.global_position)) and c.lider != null, "%s (nível %d, %s) num lugar livre" % [c.nome, c.nivel, c.desenho.tipo])
	var vistos := {}
	for c: Camp in camps:
		var t := str(c.desenho.tipo)
		if vistos.has(t):
			continue
		vistos[t] = c.nivel
		p.global_position = c.global_position + Vector2(260, 0)
		if saida != "":
			p.camera.zoom = Vector2.ONE * 1.8
			p.camera.reset_smoothing()
			DayNight.force = 0.5
		c.lider._die(p)
		await espera.call(0.7)
		ve.call(c.pronto() and c.desenho._pronto and c.desenho._folha.frame == 0 and c.desenho._brilho.modulate.a > 0.1, "%s (nível %d) espera fechado e brilhando" % [t, c.nivel])
		var ouro: int = p.gold
		p.global_position = c.global_position + Vector2(60, 12)
		await espera.call(0.45)
		for i in 5:
			if saida != "":
				p.camera.reset_smoothing()
				await RenderingServer.frame_post_draw
				var vp: Viewport = ilha.get_viewport()
				var img := vp.get_texture().get_image()
				var k: float = img.get_size().x / vp.get_visible_rect().size.x
				var m: Vector2 = vp.get_canvas_transform() * (c.global_position + Vector2(0, -50)) * k
				var z: float = vp.get_canvas_transform().get_scale().x * k
				img.get_region(Rect2i(Rect2(m - Vector2(150, 120) * z, Vector2(300, 240) * z)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_jpg("%s/bau_%s_%d.jpg" % [saida, t, i], 0.93)
			await espera.call(0.2)
		ve.call(c.aberto and p.gold > ouro and c.desenho._folha.frame == Fx.QUADROS - 1, "%s abre e dá o prêmio" % t)
		await espera.call(2.2)
		ve.call(c.desenho._moedas.is_empty() and not c.desenho.is_processing(), "%s: moedas recolhidas e o desenho descansa" % t)
		p.global_position = c.global_position + Vector2(400, 0)
		c.lider._respawn = 0.0
		await espera.call(1.6)
		ve.call(not c.aberto and c.desenho._folha.frame == 0, "%s fecha quando o líder volta" % t)
	print("BF tipos no mapa: ", vistos)
	print("BAUFX %s" % ("OK" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()
