extends RefCounted
## Teste (--teste-rei): Rei do Abismo (game/rei_abismo.gd), a posse do chefe e os poderes de quem foi dominado (gm/aliado.gd).
## Com --so-desempenho e janela, mede os quadros por segundo da magia negra.
## Com --so-poderes, só os poderes dos dominados (um de cada tipo). Com janela e --saida=<pasta>, fotografa. Imprime "REI ok".


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	var gm = await preload("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var falhas := []
	var foto := func(nome: String):
		if saida != "":
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)
	var limpar := func():
		for m in tree.get_nodes_in_group("monsters"):
			m.queue_free()
	var espera := func(t: float): await tree.create_timer(t).timeout
	p.camera.reset_smoothing()
	if saida != "":
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	await espera.call(0.6)
	var vivos := func() -> Array: return tree.get_nodes_in_group("monsters").filter(func(m): return not m.dead and not m.is_queued_for_deletion())
	if "--so-poderes" in OS.get_cmdline_user_args():
		# cada tipo de habilidade, num aliado qualquer
		var Aliado := preload("res://scripts/gm/aliado.gd")
		var falta := {"salto": "", "onda": "", "disparo": "", "dreno": "", "cura": "", "uivo": ""}
		for t in Monster.TYPES:
			for s in Monster.TYPES[t].get("habilidades", []):
				if falta.get(str(s.tipo), "x") == "":
					falta[str(s.tipo)] = t
		for tipo in falta:
			limpar.call()
			await tree.process_frame
			gm.invocar("orc", 3, 60, 900000.0, 0.01, 1.0, "agressiva", 3.0)
			var a = Aliado.criar(p, falta[tipo])
			a.position = p.global_position + Vector2(-60, 0)
			p.get_parent().add_child(a)
			var lista: Array = a.info.habilidades
			for i in lista.size():
				if str(lista[i].tipo) != tipo:
					a._recargas[i] = 999.0
			a._golpe_cd = 999.0
			if tipo == "cura":
				p.hp = p.max_hp * 0.4
			var foi := false
			for i in 90:
				await espera.call(0.1)
				for k in lista.size():
					foi = foi or (str(lista[k].tipo) == tipo and float(a._recargas.get(k, 0.0)) > 0.0)
				if foi:
					break
			await espera.call(1.3)
			var doeu: bool = vivos.call().any(func(m): return m.hp < m.max_hp)
			if not foi or (tipo in ["salto", "onda", "disparo", "dreno"] and not doeu):
				falhas.append("%s (%s): usou %s, feriu %s" % [tipo, falta[tipo], foi, doeu])
			a.queue_free()
		print("REI PODERES ok" if falhas.is_empty() else "REI PODERES FALHOU " + str(falhas))
		tree.quit()
		return
	# chegada
	gm.invocar_rei(1)
	var r = gm.rei
	for i in 6:
		await espera.call([0.9, 1.0, 0.7, 0.6, 0.5, 0.6][i])
		await foto.call("0_chega%d" % i)
	await espera.call(0.6)
	if r._chegando or r.visual.modulate.a < 1.0 or absf(r.visual.position.y) > 0.5:
		falhas.append("não terminou de chegar")
	r._igualar_velocidade()
	if absf(r.run_speed - (p.run_speed if p.run_toggle else p.walk_speed)) > 0.1 or Monster.level_of(r) != p.level:
		falhas.append("velocidade ou nível diferentes dos do dono")
	var so := func(qual: String):
		for k in r._cd:
			r._cd[k] = 0.0 if k == qual else 999.0
	# espera o poder começar (a recarga volta a subir)
	var comecou := func(qual: String) -> bool:
		var ini := Time.get_ticks_msec()
		while r._cd[qual] <= 0.0 and Time.get_ticks_msec() - ini < 7000:
			await tree.process_frame
		return r._cd[qual] > 0.0
	if "--so-direcoes" in OS.get_cmdline_user_args():
		# um Rei por direção, lado a lado: parado, andando e no meio do golpe
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
		so.call("nada")
		r.set_physics_process(false)
		var reis := [r]
		for i in 7:
			var o = r.get_script().criar(p, 1)
			p.get_parent().add_child(o)
			reis.append(o)
		await espera.call(4.6)
		for i in 8:
			reis[i].set_physics_process(false)
			reis[i].global_position = p.global_position + Vector2((i % 4 - 1.5) * 260.0, -70.0 + 260.0 * (i / 4))
		for an in ["idle", "walk", "golpe"]:
			var t0 := Time.get_ticks_msec()
			var bateu := false
			while Time.get_ticks_msec() - t0 < 620:
				await tree.process_frame
				for i in 8:
					var o = reis[i]
					o.facing = Actor.SPRITE_DIRS[i]
					if an == "golpe" and not bateu:
						o.play_action("golpe", 1.2)
					o.visual.tick(ilha.get_process_delta_time(), o.facing, an, 90.0 if an == "walk" else 0.0)
				bateu = true
				for o in reis:
					o._quadro()
			await foto.call("8_" + an)
		tree.quit()
		return
	if "--so-desempenho" in OS.get_cmdline_user_args():
		# como o jogador joga (zoom mais longe), com a magia negra em cena
		so.call("nada")
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
		var vp: RID = ilha.get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		gm.invocar("orc", 8, 60, 900000.0, 0.01, 1.0, "agressiva", 2.5)
		await espera.call(3.0)
		for passo in ["parado", "negra", "parado", "negra"]:
			if passo == "negra":
				so.call("negra")
				await comecou.call("negra")
				await espera.call(0.8)
			var tempos := []
			var cpu := 0.0
			var gpu := 0.0
			var proc := 0.0
			var ult := Time.get_ticks_usec()
			var t0 := ult
			while Time.get_ticks_usec() - t0 < 3200000:
				await tree.process_frame
				var ag := Time.get_ticks_usec()
				tempos.append((ag - ult) / 1000.0)
				ult = ag
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
				proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			var n := tempos.size()
			tempos.sort()
			print("REI quadros por segundo (%s): %.0f, 1%% piores %.1f ms, pior %.1f ms, desenho no processador %.1f ms, placa de vídeo %.1f ms, processo %.1f ms" % [passo, n / 3.2, tempos[int(n * 0.99)], tempos[-1], cpu / n, gpu / n, proc / n])
		tree.quit()
		return
	# parados, todos olham para o alvo, que dá a volta neles (andando, olham para onde andam: teste_olhar.gd)
	so.call("nada")
	gm.invocar("orc", 1, 60, 900000.0, 0.01, 0.01, "agressiva", 4.0)
	await espera.call(0.4)
	var volta = vivos.call()[0]
	var sm := Summon.make(p, [p.elem_a()], false)
	p.get_parent().add_child(sm)
	var errou := {}
	for i in 32:
		volta.global_position = p.global_position + Vector2.from_angle(i * TAU / 16.0) * Vector2(170, 100)
		p.foe = volta
		await espera.call(0.06)
		for a in [p, sm, r]:
			if a.velocity.length() > 1.0 and not a.passinho:
				continue
			if a == p or (a.foe == volta and a._ocupada <= 0.0 and a.golpe.is_empty()):
				var v: Vector2 = volta.global_position - a.global_position
				if v.length() > 20.0 and absf(Iso.dir_vector(a.facing).angle_to(v)) > PI / 8.0 + 0.45:
					errou[a.display_name] = int(errou.get(a.display_name, 0)) + 1
	print("REI olhar, vezes fora de 32: ", errou)
	if errou.values().any(func(n): return n > 3):
		falhas.append("não acompanhou o alvo com o olhar " + str(errou))
	p.target = null
	p.foe = null
	sm.queue_free()
	limpar.call()
	await espera.call(0.3)
	# corte de fogo: fere quem está longe da espada
	so.call("nada")
	gm.invocar("orc", 5, 60, 900000.0, 0.01, 0.01, "agressiva", 4.0)
	await espera.call(0.3)
	for i in vivos.call().size():
		vivos.call()[i].global_position = r.global_position + Vector2(230.0 + 45.0 * i, 0)
	var ultimo = vivos.call()[-1]
	so.call("corte")
	if not await comecou.call("corte"):
		falhas.append("não soltou o corte de fogo")
	for i in 5:
		await espera.call([0.45, 0.25, 0.3, 0.4, 0.5][i])
		await foto.call("1_corte%d" % i)
	if ultimo.hp >= ultimo.max_hp:
		falhas.append("o corte não alcançou o último (%.1f quadrados)" % Rules.gdist(r.global_position, ultimo.global_position))
	limpar.call()
	await espera.call(1.2)
	# rugido
	so.call("nada")
	gm.invocar("goblin", 4, 60, 900000.0, 0.01, 1.0, "agressiva", 2.0)
	await espera.call(0.6)
	so.call("rugido")
	if not await comecou.call("rugido"):
		falhas.append("não rugiu")
	await espera.call(0.85)
	await foto.call("2_rugido0")
	if vivos.call().filter(func(m): return m.medo_t > 0.0).size() < 2:
		falhas.append("o rugido não espantou ninguém")
	await espera.call(0.6)
	await foto.call("2_rugido1")
	await espera.call(1.5)
	limpar.call()
	# magia negra
	so.call("nada")
	gm.invocar("orc", 6, 60, 900000.0, 0.01, 1.0, "agressiva", 2.5)
	await espera.call(1.2)
	var antes := {}
	for m in vivos.call():
		antes[m] = m.hp
	so.call("negra")
	if not await comecou.call("negra"):
		falhas.append("não usou a magia negra")
	for i in 6:
		await espera.call([0.9, 0.5, 0.7, 1.05, 0.15, 0.4][i])
		await foto.call("3_negra%d" % i)
	for m in antes:
		if is_instance_valid(m):
			print("REI magia negra: vida %.0f -> %.0f, força %.0f, distância %.1f, morto %s, rei morto %s" % [antes[m], m.hp, r.power(), Rules.gdist(m.global_position, r.global_position), m.dead, r.dead])
	var feridos := 0
	for m in antes:
		if is_instance_valid(m) and antes[m] - m.hp > r.power() * 0.7:
			feridos += 1
	if feridos < 3:
		falhas.append("a magia negra feriu %d de 6" % feridos)
	await espera.call(1.0)
	# sangue
	so.call("nada")
	r.hp = r.max_hp * 0.3
	so.call("cura")
	if not await comecou.call("cura"):
		falhas.append("não se curou")
	for i in 5:
		await espera.call([1.3, 0.7, 0.7, 0.55, 0.5][i])
		await foto.call("4_sangue%d" % i)
	if r.hp < r.max_hp * 0.55:
		falhas.append("curou pouco: %.0f%%" % (100.0 * r.hp / r.max_hp))
	limpar.call()
	await espera.call(1.0)
	# posse: um chefe morre perto dele
	so.call("nada")
	gm.invocar("guardiao_labirinto", 1, 39, 90000.0, 0.01, 1.0, "agressiva", 2.0)
	await espera.call(0.6)
	var b = vivos.call()[0]
	var vida: float = b.max_hp
	b.take_damage(99999999, r)
	await espera.call(0.9)
	await foto.call("5_posse0")
	for i in 6:
		await espera.call([1.0, 0.8, 0.8, 0.6, 0.35, 0.8][i])
		await foto.call("5_posse%d" % (i + 1))
	await espera.call(0.6)
	var ch = r.chefe
	if not is_instance_valid(ch):
		print("REI FALHOU chefe não foi possuído " + str(falhas))
		tree.quit()
		return
	for nv in [1, 12]:
		r.nivel_magia = nv
		ch._recalc()
		var f := 0.5 if nv == 1 else 1.0
		if absf(ch.max_hp - vida * f) > 1.0 or absf(ch.power() - r.ataque_comum() * ch.dados.jeito * f) > 0.1:
			falhas.append("chefe no nível %d: vida %.0f de %.0f, ataque %.1f" % [nv, ch.max_hp, vida, ch.power()])
	print("REI ataque: Rei %.0f, chefe possuído %.0f, invocação comum %.0f" % [r.power(), ch.power(), Summon.make(p, [p.elem_a()], false).power()])
	# os poderes do chefe continuam: habilidades e o golpe especial
	gm.invocar("orc", 4, 60, 900000.0, 0.01, 1.0, "agressiva", 3.0)
	var usou := false
	for i in 80:
		await espera.call(0.1)
		if tree.get_nodes_in_group("aviso_chefe").size() > 0 and not usou:
			usou = true
			await espera.call(0.3)
			await foto.call("6_golpe_do_chefe")
	if not usou:
		falhas.append("o chefe possuído não usou o golpe especial")
	if not is_instance_valid(ch) or ch.dead:
		print("REI FALHOU chefe possuído morreu no teste " + str(falhas))
		tree.quit()
		return
	if ch._recargas.is_empty():
		falhas.append("o chefe possuído não usou habilidades")
	await foto.call("6_juntos")
	# outro chefe mais fraco não troca; um de nível igual troca
	if saida == "":
		so.call("nada")
		limpar.call()
		await espera.call(0.5)
		for par in [["rei_goblin", 20, false], ["guardiao_labirinto", 45, true]]:
			gm.invocar(par[0], 1, par[1], 90000.0, 0.01, 1.0, "agressiva", 2.0)
			await espera.call(0.4)
			vivos.call()[0].take_damage(99999999, r)
			await espera.call(6.5)
			if (r.chefe != ch) != par[2]:
				falhas.append("troca de chefe errada com %s nível %d" % [par[0], par[1]])
	if is_instance_valid(r) and not r.is_queued_for_deletion():
		ch = r.chefe
		r.hp = 1.0
		for i in 20:
			if not r.dead:
				r.take_damage(99999999, null)
		await espera.call(1.2)
		if is_instance_valid(ch) and not ch.is_queued_for_deletion():
			falhas.append("o chefe possuído ficou depois do Rei")
	print("REI ok" if falhas.is_empty() else "REI FALHOU " + str(falhas))
	tree.quit()
