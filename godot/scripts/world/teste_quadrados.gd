extends RefCounted
## Teste (--teste-quadrados[=el1,el2]): lança cada magia no mundo real, uma por vez, fotografa a tela e
## procura retângulos de bordas retas (efeito que vaza para fora do desenho). Precisa de janela.
## Salva em --saida=<pasta> os quadros suspeitos e uma foto de cada magia; imprime QUAD <id> ... no log.

const COL := 4  # a imagem é reduzida 4x para comparar


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := "user://quadrados"
	var so: Array = []
	var nivel := 500
	var melhoria := 0   # --up=1..5: nível de cada magia ajustado para ela estar nessa melhoria
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--up="):
			melhoria = int(str(a).split("=")[1])
		elif str(a).begins_with("--nivel="):
			nivel = int(str(a).split("=")[1])
		elif str(a).begins_with("--teste-quadrados="):
			so = str(a).split("=", true, 1)[1].split(",")
	DirAccess.make_dir_recursive_absolute(saida)
	await tree.create_timer(6.0).timeout
	var player = ilha.player
	player.immortal_t = 1.0e9
	player.mago_real = true
	player.level = nivel
	player.xp = Rules.xp_to_reach(nivel)
	_nivel(player, nivel)
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	var boneco = null
	for c in tree.get_nodes_in_group("monsters"):
		if c.mtype == "boneco":
			boneco = c
			break
	if boneco == null:
		print("QUAD sem boneco")
		tree.quit()
		return
	# no campo de testes (chão liso, sem enfeites) e no zoom mais longe, como os jogadores jogam
	for m in tree.get_nodes_in_group("monsters"):
		if m != boneco:
			m.queue_free()
	boneco.home = Iso.to_screen(WorldMap.CAMPO_MEIO)
	boneco.global_position = boneco.home
	boneco.set_physics_process(false)
	player.global_position = boneco.home + Vector2(150, 50)
	for c in ilha.find_children("*", "CanvasLayer", true, false):
		if not c is PostFx and not c is WeatherFx:
			c.visible = false
	await tree.create_timer(2.0).timeout
	player.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	DayNight.force = 0.85 if OS.get_cmdline_user_args().has("--noite") else 0.35
	var ids: Array = []
	var els: Array = Spellbook.ELEMENTS.keys() + ["luz", "fus"]
	for e in els:
		if not so.is_empty() and not so.has(e):
			continue
		for t in range(1, 9):
			var id := "%s:%d" % [e, t]
			if not Spells.get_spell(id, player.classe).is_empty():
				ids.append(id)
	if so.is_empty() or so.has("prim"):
		ids.append_array(preload("res://scripts/game/primordiais.gd").ids(player.classe))
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--ids="):   # só estas magias, nesta ordem
			ids = Array(str(a).split("=", true, 1)[1].split(","))
		elif str(a).begins_with("--voc="):
			player.vocacao = str(a).split("=")[1]
	print("QUAD inicio %d magias classe=%s tela=%s zoom=%.2f" % [ids.size(), player.classe, str(DisplayServer.window_get_size()), player.camera.zoom.x])
	var folha: Image = null
	var canto := OS.get_cmdline_user_args().has("--canto")
	var tempos := [600, 1500, 3000, 4800, 7000, 9500]
	var olho := Camera2D.new()   # a câmera de quem assiste de longe: a magia não consegue puxá-la
	if canto:
		ilha.add_child(olho)
	var n := 0
	for id in ids:
		_limpa(ilha, player)
		if melhoria > 0:
			var sp := Spells.get_spell(str(id), player.classe)
			player.level = player.magic_req(str(id), melhoria)
			player._recalc()
		player.global_position = boneco.global_position + Vector2(150, 50)
		player.foe = boneco
		player.camera.position_smoothing_enabled = false
		player.camera.reset_smoothing()
		if canto:   # quem lança fica no canto da tela, como outro jogador visto de longe
			olho.zoom = player.camera.zoom
			olho.global_position = player.global_position + Vector2([1, -1, 1, -1][n % 4], [1, 1, -1, -1][n % 4]) * ilha.get_viewport_rect().size * 0.42 / olho.zoom
			olho.make_current()
		player.max_mp = 9999.0
		player.mp = 9999.0
		player.hp = player.max_hp
		player.cds.clear()
		player._atk_cd = 1.0e9   # sem ataque básico (a bola de fogo) atrapalhando a foto
		await tree.create_timer(0.9).timeout
		if OS.get_cmdline_user_args().has("--debug-nos"):
			var lista: Array = []
			for c in player.get_children():
				lista.append("%s:%s" % [c.get_class(), str(c.get_script().resource_path.get_file()) if c.get_script() else "-"])
			print("NOS player(%d)=%s | mundo=%d" % [player.get_child_count(), str(lista), ilha.find_children("*", "", true, false).size()])
		var base := await _foto(tree)
		player.cast_spell(str(id), boneco.global_position)
		var melhor := {"area": -1.0, "quadrado": false}
		var t0 := Time.get_ticks_msec()
		for alvo in (tempos if canto else [150, 600, 1300]):
			if canto and alvo > 5000 and not str(id).begins_with("prim:cata"):
				break
			while Time.get_ticks_msec() - t0 < alvo:
				await tree.process_frame
			var img := await _foto(tree)
			if OS.get_cmdline_user_args().has("--debug-nos") and alvo == 600:
				for ci in ilha.find_children("*", "CanvasItem", true, false):
					if ci.is_visible_in_tree() and ci.get("material") != null and ci.get("material") is ShaderMaterial:
						print("DBG %s shader=%s script=%s" % [id, (ci.material as ShaderMaterial).shader.resource_path.get_file(), str(ci.get_script().resource_path) if ci.get_script() else "-"])
					elif ci is CPUParticles2D and ci.emitting:
						print("DBG %s particulas pai=%s amount=%d tex=%s scale=%s cor=%s pos=%s mat=%s" % [id, str(ci.get_parent().name), ci.amount, str(ci.texture.resource_path) if ci.texture else "-", str(ci.scale_amount_max), str(ci.color), str(ci.global_position), str(ci.material.blend_mode) if ci.material is CanvasItemMaterial else "-"])
			_bordas(ilha, base, img, str(id), alvo)
			var r := _analisa(base, img)
			r["img"] = img
			r["ms"] = alvo
			if float(r.area) > float(melhor.area) or (bool(r.quadrado) and not bool(melhor.get("quadrado", false))):
				melhor = r
			img.save_jpg("%s/%s_%d.jpg" % [saida, str(id).replace(":", "_"), alvo], 0.9)
		print("QUAD %-12s area=%.3f quadrado=%s caixa=%s fill=%.2f borda=%.2f reta=%d ms=%d" % [id, melhor.area, str(melhor.quadrado), str(melhor.caixa), melhor.fill, melhor.borda, melhor.reta, melhor.ms])
		# foto de cada magia, em folha de 6 colunas
		var mini: Image = (melhor.img as Image).get_region(Rect2i(480, 200, 960, 540))
		mini.resize(480, 270)
		if folha == null:
			folha = Image.create(480 * 4, 270 * 4, false, Image.FORMAT_RGB8)
		folha.blit_rect(mini, Rect2i(0, 0, 480, 270), Vector2i((n % 4) * 480, ((n / 4) % 4) * 270))
		n += 1
		if n % 16 == 0:
			folha.save_jpg("%s/folha_%02d.jpg" % [saida, n / 16], 0.85)
			folha = null
		await tree.create_timer(0.6).timeout
	if folha != null:
		folha.save_jpg("%s/folha_%02d.jpg" % [saida, n / 16 + 1], 0.85)
	print("QUAD fim")
	tree.quit()


static func _foto(tree: SceneTree) -> Image:
	await RenderingServer.frame_post_draw
	return tree.root.get_texture().get_image()


## Compara a foto com a de antes de lançar. Devolve a área que mudou (fração da tela) e se a maior
## região mudada parece um retângulo (borda coberta e caixa grande).
static func _analisa(base: Image, img: Image) -> Dictionary:
	var a := base.duplicate() as Image
	var b := img.duplicate() as Image
	var w := a.get_width() / COL
	var h := a.get_height() / COL
	a.resize(w, h, Image.INTERPOLATE_BILINEAR)
	b.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var mask := PackedByteArray()
	mask.resize(w * h)
	var mudou := 0
	for y in h:
		for x in w:
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d := maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b)))
			if d > 0.07:
				mask[y * w + x] = 1
				mudou += 1
	# maior região conectada
	var visto := PackedByteArray()
	visto.resize(w * h)
	var melhor := {"n": 0, "x0": 0, "y0": 0, "x1": 0, "y1": 0}
	for i in w * h:
		if mask[i] == 0 or visto[i] == 1:
			continue
		var pilha := [i]
		visto[i] = 1
		var cnt := 0
		var x0 := w
		var y0 := h
		var x1 := 0
		var y1 := 0
		while not pilha.is_empty():
			var p: int = pilha.pop_back()
			var px := p % w
			var py := p / w
			cnt += 1
			x0 = mini(x0, px)
			x1 = maxi(x1, px)
			y0 = mini(y0, py)
			y1 = maxi(y1, py)
			for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = px + o[0]
				var ny: int = py + o[1]
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var q := ny * w + nx
				if mask[q] == 1 and visto[q] == 0:
					visto[q] = 1
					pilha.append(q)
		if cnt > int(melhor.n):
			melhor = {"n": cnt, "x0": x0, "y0": y0, "x1": x1, "y1": y1}
	var bw: int = int(melhor.x1) - int(melhor.x0) + 1
	var bh: int = int(melhor.y1) - int(melhor.y0) + 1
	var fill := float(melhor.n) / maxf(1.0, float(bw * bh))
	# fração do perímetro da caixa coberta pela região (quadrado = quase tudo)
	var cob := 0
	var tot := 0
	if int(melhor.n) > 0:
		for x in range(int(melhor.x0), int(melhor.x1) + 1):
			for y in [int(melhor.y0), int(melhor.y1)]:
				tot += 1
				if mask[y * w + x] == 1:
					cob += 1
		for y in range(int(melhor.y0), int(melhor.y1) + 1):
			for x in [int(melhor.x0), int(melhor.x1)]:
				tot += 1
				if mask[y * w + x] == 1:
					cob += 1
	var borda := float(cob) / maxf(1.0, float(tot))
	# maior trecho reto de borda (coluna/linha onde a região muda de uma vez só)
	var reta := 0
	for x in w - 1:
		var c := 0
		for y in h:
			if mask[y * w + x] != mask[y * w + x + 1]:
				c += 1
		reta = maxi(reta, c)
	for y in h - 1:
		var c := 0
		for x in w:
			if mask[y * w + x] != mask[(y + 1) * w + x]:
				c += 1
		reta = maxi(reta, c)
	var quad := reta >= 25 or (bw >= 20 and bh >= 20 and fill > 0.6 and borda > 0.55)
	return {"area": float(mudou) / float(w * h), "quadrado": quad, "caixa": Vector2i(bw * COL, bh * COL), "fill": fill, "borda": borda, "reta": reta}


## Para cada quadro de shader vivo: compara o que mudou logo DENTRO da borda do retângulo com o que mudou logo
## FORA. Se por dentro muda e por fora não, o efeito está sendo cortado pela borda do quadro.
static func _bordas(ilha, base: Image, img: Image, id: String, ms: int) -> void:
	for n in ilha.find_children("*", "Node2D", true, false):
		if not ("area" in n and "dur" in n and n.material is ShaderMaterial and n.is_visible_in_tree()):
			continue
		# da tela lógica (960x540) para os pixels da foto
		var esc: float = img.get_width() / ilha.get_viewport_rect().size.x
		var m: Transform2D = Transform2D().scaled(Vector2.ONE * esc) * n.get_global_transform_with_canvas()
		var a: Rect2 = n.area
		var p0: Vector2 = m * a.position
		var p1: Vector2 = m * (a.position + a.size)
		var r := Rect2(p0, p1 - p0).abs()
		if r.size.x < 30.0 or r.size.y < 30.0:
			continue
		var lados: Array = []
		var pior := 0.0
		for lado in 4:
			var dentro := 0.0
			var fora := 0.0
			var cnt := 0
			var n_pts := 24
			for i in n_pts:
				var k := lerpf(0.1, 0.9, float(i) / float(n_pts - 1))
				var pd: Vector2
				var pf: Vector2
				match lado:
					0: pd = Vector2(r.position.x + r.size.x * k, r.position.y + 2.0); pf = pd - Vector2(0, 5.0)
					1: pd = Vector2(r.position.x + r.size.x * k, r.end.y - 2.0); pf = pd + Vector2(0, 5.0)
					2: pd = Vector2(r.position.x + 2.0, r.position.y + r.size.y * k); pf = pd - Vector2(5.0, 0)
					_: pd = Vector2(r.end.x - 2.0, r.position.y + r.size.y * k); pf = pd + Vector2(5.0, 0)
				if not _ok(img, pd) or not _ok(img, pf):
					continue
				dentro += _dif(base, img, pd)
				fora += _dif(base, img, pf)
				cnt += 1
			if cnt < 8:
				lados.append(-1.0)
				continue
			var sc := (dentro - fora) / float(cnt)
			lados.append(snappedf(sc, 0.001))
			pior = maxf(pior, sc)
		if pior > 0.03:
			var sh: Shader = (n.material as ShaderMaterial).shader
			print("QUADRO %s t=%dms shader=%s caixa=%s lados=%s t_fx=%.2f dur=%.2f" % [id, ms, sh.resource_path.get_file(), str(r), str(lados), float(n.get("t")), float(n.get("dur"))])


static func _ok(img: Image, p: Vector2) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height()


static func _dif(a: Image, b: Image, p: Vector2) -> float:
	var ca := a.get_pixelv(Vector2i(p))
	var cb := b.get_pixelv(Vector2i(p))
	return maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b)))


## Deixa a cena limpa para a próxima magia: sem escudo, auras, invocações nem efeitos da anterior.
static func _limpa(ilha, player) -> void:
	player.shield_t = 0.0
	player.shield_hp = 0.0
	player.buff_t = 0.0
	player.spirit_t = 0.0
	player.invis = false
	for sm in ilha.get_tree().get_nodes_in_group("summons"):
		sm.queue_free()
	player.summons.clear()
	for n in ilha.find_children("*", "Node2D", true, false):
		if "area" in n and "dur" in n and n.material is ShaderMaterial:
			n.queue_free()
		elif n is SpellArt.DrawFx:
			n.queue_free()


## Põe todos os elementos (e a Luz) no mesmo nível.
static func _nivel(player, lv: int) -> void:
	for k in player.skills:
		player.skills[k] = [lv, 0.0]
	for el in Spellbook.ELEMENTS.keys() + ["luz"]:
		player.niveis_el[el] = [lv, 0.0]
	player._recalc()
