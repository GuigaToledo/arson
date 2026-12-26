extends RefCounted
## Teste (--teste-cenario --saida=<pasta> [--so=agua,casa]): fotografa o chão, a água e o clima nos mesmos lugares,
## com sol, chuva e neve. Precisa de janela. Mede também o tempo de cada quadro.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := "user://cenario"
	var so: Array = []
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--so="):
			so = str(a).split("=", true, 1)[1].split(",")
	DirAccess.make_dir_recursive_absolute(saida)
	await tree.create_timer(6.0).timeout
	var p = ilha.player
	p.immortal_t = 1.0e9
	Settings.quality = 10
	Settings.level_now = 10
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	for c in ilha.find_children("*", "CanvasLayer", true, false):
		if not c is PostFx and not c is WeatherFx:
			c.visible = false
	p.camera.position_smoothing_enabled = false
	var lugares := _lugares(ilha.map, Iso.to_grid(p.global_position))
	for casa in ilha.find_children("*", "", true, false):
		if "og" in casa and "_aberta" in casa and casa.rect.size.x >= 4.0 and casa.rect.size.y >= 4.0:
			lugares["casa"] = casa.og + casa.rect.size * 0.5
			break
	var w: Weather = Weather.inst
	for l: String in lugares:
		if not so.is_empty() and not l in so:
			continue
		p.global_position = Iso.to_screen(lugares[l])
		for cl: Array in [["sol", Weather.E.CEU_LIMPO, 0.35], ["chuva", Weather.E.CHUVA_FORTE, 0.35], ["neve", Weather.E.NEVE_FORTE, 0.35], ["noite", Weather.E.TEMPESTADE, 0.85]]:
			if l == "casa" and cl[0] == "neve":
				continue
			DayNight.force = cl[2]
			w.bioma = Weather.B.PLANICIE
			w._bioma_t = 9999.0
			w.forcar(cl[1])
			for i in 300:
				w._suavizar(0.1)
			var chao = ilha.get_node_or_null("ClimaChao")
			if chao != null:
				chao.molhado = 1.0 if w.chuva > 0.1 else 0.0
				chao.nevado = 0.8 if w.neve > 0.1 else 0.0
			p.camera.zoom = Vector2.ONE * 1.0
			await tree.create_timer(1.6).timeout
			_foto(ilha, "%s/%s_%s.jpg" % [saida, l, cl[0]])
			if cl[0] in ["sol", "chuva", "neve"] and l != "casa":
				p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
				await tree.create_timer(0.5).timeout
				var t0 := Time.get_ticks_usec()
				for i in 60:
					await tree.process_frame
				print("CENARIO %s %s: %.2f ms por quadro" % [l, cl[0], (Time.get_ticks_usec() - t0) / 60000.0])
				_foto(ilha, "%s/%s_%s_longe.jpg" % [saida, l, cl[0]])
	print("CENARIO OK")
	tree.quit()


static func _foto(ilha, nome: String) -> void:
	ilha.get_viewport().get_texture().get_image().save_jpg(nome, 0.92)


## O ponto mais perto do jogador que tem cada tipo de chão em volta.
static func _lugares(map: WorldMap, de: Vector2) -> Dictionary:
	var out := {"cidade": de}
	var quer := {"agua": ["~", 0.35, 0.6], "mato": [".", 0.45, 0.75], "floresta": ["f", 0.8, 1.0], "areia": [",", 0.3, 0.8]}
	for nome: String in quer:
		var melhor := INF
		for y in range(8, map.h - 8, 4):
			for x in range(8, map.w - 8, 4):
				var d := de.distance_to(Vector2(x, y))
				if d >= melhor or not map.walkable_grid(Vector2(x, y)):
					continue
				var n := 0
				for dy in range(-6, 7, 2):
					for dx in range(-6, 7, 2):
						var c := map.at(x + dx, y + dy)
						if c == quer[nome][0] or (nome == "agua" and not ".,:#=fjngrHTMQIborykRvwzl@".contains(c)):
							n += 1
				if n / 49.0 >= quer[nome][1] and n / 49.0 <= quer[nome][2]:
					melhor = d
					out[nome] = Vector2(x, y)
	return out
