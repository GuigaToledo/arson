extends RefCounted
## Teste (--teste-bordas): procura emendas e quadrados de luminosidade no mundo, no zoom mais longe, de dia e de noite.
## Em cada lugar fotografa o jogo normal e depois sem cada camada (luzes, pós-processamento, clima, brilhos), para achar
## a culpada, e conta quantas luzes caem em cada pedaço do chão (a placa só aceita 16 por peça).
## Precisa de janela e --saida=<pasta>. Com --lugar=x,y, um lugar só; com --so-normal, sem as camadas.

const LUGARS := {"cidade": Vector2(289, 364), "floresta": Vector2(330, 345), "pantano": Vector2(104, 350), "caldeira": Vector2(430, 203), "vila": Vector2(357, 325), "campo": Vector2(36, 22)}


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	var lugares := LUGARS.duplicate()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--lugar="):
			var xy := str(a).split("=")[1].split(",")
			lugares = {"lugar": Vector2(float(xy[0]), float(xy[1]))}
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 1.0e9
	p.invis = true
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	for m in tree.get_nodes_in_group("monsters"):
		m.queue_free()
	var ui: Array = ilha.find_children("*", "CanvasLayer", true, false).filter(func(c): return not c is PostFx and not c is WeatherFx and c.visible)
	for c in ui:
		c.visible = false
	var post: Array = ilha.find_children("*", "PostFx", true, false)
	p.camera.position_smoothing_enabled = false
	p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	var foto := func(nome: String):
		for i in 3:
			await tree.process_frame
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [saida, nome])
	if "--neblina" in args:
		await _neblina(ilha, p, foto)
		tree.quit()
		return
	if "--luz" in args:
		await _luz(ilha, p, foto)
		tree.quit()
		return
	if "--clima" in args:
		await _clima(ilha, p, foto)
		tree.quit()
		return
	for l in lugares:
		p.global_position = Iso.to_screen(lugares[l])
		await tree.create_timer(1.2).timeout
		for hora in [["dia", 0.25], ["noite", 0.85]]:
			DayNight.force = hora[1]
			await tree.create_timer(0.5).timeout
			var nome := "%s_%s" % [l, hora[0]]
			_contar(ilha, nome)
			await foto.call(nome)
			if "--so-normal" in args:
				continue
			for c in post:
				c.visible = false
			await foto.call(nome + "_sem_post")
			var luzes: Array = ilha.find_children("*", "PointLight2D", true, false).filter(func(x): return x.enabled)
			for x in luzes:
				x.enabled = false
			await foto.call(nome + "_sem_post_luz")
			for x in luzes:
				if is_instance_valid(x):
					x.enabled = true
			for c in post:
				c.visible = true
	DayNight.force = -1.0
	print("BORDAS fim")
	tree.quit()


## Cada tempo (--clima), já no auge, em dois lugares: o jogo normal e depois só sem a camada do clima e só sem o chão molhado.
static func _clima(ilha, p: Player, foto: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	var w: Weather = Weather.inst
	var fx: Array = ilha.find_children("*", "WeatherFx", true, false)
	var chao: Array = ilha.find_children("*", "Node2D", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("clima_chao.gd"))
	print("BORDAS clima: camadas %d, chão %d, nível %d" % [fx.size(), chao.size(), Settings.level_now])
	DayNight.force = 0.25
	for l in ["floresta", "campo"]:
		p.global_position = Iso.to_screen(LUGARS[l])
		await tree.create_timer(1.0).timeout
		for e in [Weather.E.PARC_NUBLADO, Weather.E.ENCOBERTO, Weather.E.NEBLINA, Weather.E.TEMPESTADE, Weather.E.NEVE_FORTE]:
			w.forcar(e, 600.0)
			var v: Array = Weather.PARAMS[e]
			var ate := Time.get_ticks_msec() + 900
			while Time.get_ticks_msec() < ate:      # segura no auge, sem esperar a transição lenta
				w.nuvem = v[0]
				w.chuva = v[1]
				w.neve = v[2]
				w.neblina = v[3]
				w.luz = v[5]
				for c in chao:
					c.molhado = 1.0 if v[1] > 0.1 else 0.0
					c.nevado = 1.0 if v[2] > 0.1 else 0.0
				await tree.process_frame
			var nome := "clima_%s_%d" % [l, e]
			await foto.call(nome)
			for c in fx:
				c.visible = false
			await foto.call(nome + "_sem_fx")
			for c in fx:
				c.visible = true
			print("BORDAS %s" % nome)
	print("BORDAS fim")


## --neblina: só a neblina (e depois só as nuvens) sobre um fundo cinza liso, em dois momentos e com a câmera andando.
static func _neblina(ilha, p: Player, foto: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	var w: Weather = Weather.inst
	DayNight.force = 0.25
	p.global_position = Iso.to_screen(LUGARS.floresta)
	var liso := ColorRect.new()
	liso.color = Color(0.2, 0.2, 0.2)
	liso.set_anchors_preset(Control.PRESET_FULL_RECT)
	var camada := CanvasLayer.new()
	camada.layer = 0
	camada.add_child(liso)
	ilha.add_child(camada)
	for passo in [["neblina_a", 0.0, 0.7, 0], ["neblina_b", 0.0, 0.7, 250], ["neblina_mundo", 0.0, 0.7, 0], ["nuvens", 0.8, 0.0, 0], ["nuvens_b", 0.8, 0.0, 900], ["nuvens_c", 0.6, 0.3, -2600]]:
		liso.visible = passo[0] != "neblina_mundo"
		p.global_position += Vector2(passo[3], 0)
		w.forcar(Weather.E.NEBLINA, 600.0)
		var ate := Time.get_ticks_msec() + (6000 if passo[0] == "neblina_a" else 2500)
		while Time.get_ticks_msec() < ate:
			w.nuvem = passo[1]
			w.neblina = passo[2]
			await tree.process_frame
		await foto.call(passo[0])
	print("BORDAS fim, %d qps" % Engine.get_frames_per_second())


## Luzes acesas que tocam cada pedaço do chão que aparece na tela.
static func _contar(ilha, nome: String) -> void:
	var vis: Rect2 = ilha.get_viewport().get_canvas_transform().affine_inverse() * ilha.get_viewport_rect()
	var luzes := []
	for l in ilha.find_children("*", "PointLight2D", true, false):
		if l.enabled and l.is_visible_in_tree() and l.energy > 0.0:
			var t: Vector2 = l.texture.get_size() * l.texture_scale * l.global_scale.abs()
			luzes.append(Rect2(l.global_position + l.offset - t / 2.0, t))
	var pior := 0
	var acima := 0
	var n := 0
	for c in ilha.get_tree().get_nodes_in_group("chao_pedacos"):
		var r: Rect2 = c.get_meta("area")
		if not r.intersects(vis):
			continue
		var q := luzes.filter(func(x): return x.intersects(r)).size()
		n += 1
		pior = maxi(pior, q)
		acima += 1 if q > 16 else 0
	print("BORDAS %s: %d pedaços na tela, %d com mais de 16 luzes, máximo %d; luzes na tela %d" % [nome, n, acima, pior, luzes.filter(func(x): return x.intersects(vis)).size()])


## Luz do personagem no chão claro e no escuro, de dia e de noite: quantos pixels em volta dele estouram em branco.
static func _luz(ilha, p: Player, foto: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	p.immortal_t = 0.0
	p.invis = false
	for l in [["neve", Vector2(33.5, 19.5)], ["divisa", WorldMap.CAMPO_MEIO], ["grama", Vector2(33.0, 25.0)]]:
		p.global_position = Iso.to_screen(l[1])
		p.camera.reset_smoothing()
		for hora in [["noite", 0.85], ["tarde", 0.56], ["dia", 0.25]]:
			DayNight.force = hora[1]
			var w: Weather = Weather.inst
			w.forcar(0, 600.0)           # céu limpo, segurado sem esperar a transição
			var ate := Time.get_ticks_msec() + 700
			while Time.get_ticks_msec() < ate:
				w.nuvem = 0.0
				w.chuva = 0.0
				w.neve = 0.0
				w.neblina = 0.0
				w.luz = Weather.PARAMS[0][5]
				await tree.process_frame
			await foto.call("luz_%s_%s" % [l[0], hora[0]])
			var img: Image = ilha.get_viewport().get_texture().get_image()
			var c: Vector2i = img.get_size() / 2
			var est := 0
			for y in range(-180, 180, 2):
				for x in range(-250, 250, 2):
					var k := img.get_pixel(c.x + x, c.y + y)
					if minf(k.r, minf(k.g, k.b)) > 0.93:
						est += 4
			print("LUZ %s %s: %d pixels brancos" % [l[0], hora[0], est])
			if hora[0] == "noite":
				for li in tree.root.find_children("*", "PointLight2D", true, false):
					if li.is_visible_in_tree() and li.enabled and li.global_position.distance_to(p.global_position) < 300.0:
						print("LUZ   energia %.2f escala %.2f altura %.0f %s" % [li.energy, li.texture_scale, li.height, li.get_path()])
