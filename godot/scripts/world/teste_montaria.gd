extends RefCounted
## Teste (--teste-montaria): as montarias do nível 50 (world/montaria.gd). Nível e classe, barra e espiral, velocidade, magia montado, descer
## (de novo, casa, mineração, voo, morte) e o amigo da rede. Com --saida=<pasta>, fotografa as 8 direções de cada classe.

const M := preload("res://scripts/world/montaria.gd")
const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	var gm = await load("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	p.invis = false
	p.photo_mode = true
	if saida != "":
		p.camera.zoom = Vector2.ONE * 1.8
		DayNight.force = 0.5
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("MT %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	var foto := func(nome: String) -> void:
		if saida == "":
			return
		await RenderingServer.frame_post_draw
		var vp: Viewport = ilha.get_viewport()
		var img := vp.get_texture().get_image()
		var k: float = img.get_size().x / vp.get_visible_rect().size.x
		var z: float = vp.get_canvas_transform().get_scale().x * k
		var c: Vector2 = vp.get_canvas_transform() * (p.global_position + Vector2(0, -60)) * k
		img.get_region(Rect2i(Rect2(c - Vector2(150, 120) * z, Vector2(300, 240) * z)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_jpg("%s/%s.jpg" % [saida, nome], 0.93)
	var parte := ""                    # --parte=arcanista|druida|necromancer|resto: só um pedaço, para rodar juntos
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--parte="):
			parte = str(a).split("=")[1]
	for voc: String in M.POR_CLASSE:
		if parte != "" and parte != voc:
			continue
		var id: String = M.POR_CLASSE[voc]
		var q := id.get_slice(":", 1)
		p.vocacao = voc
		p.classe = str(Pilares.VOCACOES[voc].kit)
		p.mago_real = false
		p.level = 49
		p._recalc()
		ve.call(not p.spell_unlocked(id), "%s fechada no 49" % q)
		p.level = 50
		p._recalc()
		ve.call(p.spell_unlocked(id), "%s abre no 50" % q)
		for outra: String in M.POR_CLASSE:
			if outra != voc:
				ve.call(not p.spell_unlocked(M.POR_CLASSE[outra]), "%s não é de %s" % [M.POR_CLASSE[outra], voc])
		p.bar = []
		p.barra_vistas = {}
		p.novas_na_barra()
		ve.call(p.bar.has(id), "%s entra sozinha na barra" % q)
		var ge := GrimorioEspiral.new()
		ge.player = p
		ge.size = Vector2(1200, 700)
		ge._layout()
		ve.call(ge._nos.filter(func(n): return str(n.id) == id and bool(n.ok)).size() == 1, "%s tem uma runa na espiral" % q)
		ge.free()
		var de_pe: float = p.run_speed
		p.mp = 0.0
		p.cast_spell(id)
		p.mp = p.max_mp
		ve.call(M.na_rede(p) == q and not p.voando, "%s: montou, sem gastar mana" % q)
		ve.call(absf(p.run_speed / de_pe - M.RAPIDO) < 0.01, "%s: anda %.2f vezes mais rápido" % [q, p.run_speed / de_pe])
		await espera.call(0.8)
		var m = M.de(p)
		if q == "tigre":
			ve.call(p.visual.oculto and not p.visual.visible and m._frente == null, "tigre: o corpo some e fica só o bicho")
		else:
			ve.call(p.visual.sentado >= 0.0 and p.visual.position.y < -40.0, "%s: sentado na sela, a %.0f px (cavalga=%s)" % [q, -p.visual.position.y, p.visual.cavalga()])
		for d in 8:
			p.facing = Iso.DIRS[d]
			await espera.call(0.6 if saida != "" else 0.35)
			ve.call(int(m._tras.get_meta("quadro")) / int(m.b.colunas) == d and (q == "tigre" or p.visual.sentado == d * 2.0), "%s: direção %s" % [q, Iso.DIRS[d]])
			await foto.call("%s_%d" % [q, d])
		# correr: patas no galope, colisão do chão continua
		var de: Vector2 = p.global_position
		var colunas := {}
		p.run_toggle = true
		p.target = de + Vector2(420, 60)
		for i in 14:
			await espera.call(0.08)
			colunas[m._coluna] = true
			if i % 4 == 3:
				await foto.call("%s_corre_%d" % [q, i])
		ve.call(p.global_position.distance_to(de) > 80.0 and colunas.keys().any(func(c): return c >= 4 and c < 20), "%s: corre com as patas em movimento %s" % [q, colunas.keys()])
		p.target = null
		await espera.call(0.3)
		# magia montado
		var alvo := Monster.new().configure("esqueleto", p.global_position + Vector2(90, 0), false, 999, 5)
		ilha.entities.add_child(alvo)
		await tree.process_frame
		var vida: float = alvo.hp
		p.foe = alvo
		p.cds.clear()
		var ataque := "necro:osso" if voc == "necromancer" else "%s:1" % p.classe
		for x in p.bar:
			if x != "" and Spells.is_attack(Spells.get_spell(x, p.classe)):
				ataque = x
				break
		p.cast_spell(ataque)
		var golpe := false
		for i in 30:
			await espera.call(0.05)
			golpe = golpe or m._coluna >= 20
			if i == 5:
				await foto.call("%s_magia" % q)
		ve.call(M.na_rede(p) == q and (not is_instance_valid(alvo) or alvo.dead or alvo.hp < vida), "%s: %s acerta sem descer" % [q, ataque])
		if q == "tigre":
			ve.call(golpe, "tigre: ruge ao lançar")
		if is_instance_valid(alvo):
			alvo.queue_free()
		p.foe = null
		p.cast_spell(id)
		await espera.call(0.3)
		ve.call(M.de(p) == null and not p.visual.oculto and p.visual.sentado < 0.0 and absf(p.visual.position.y) < 1.0 and absf(p.run_speed - de_pe) < 0.1, "%s: de novo desce, volta ao chão e à velocidade" % q)
	if parte == "" or parte == "resto":
		await _resto(ilha, p, ve, espera)
	print("MONTARIA %s" % ("OK" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()


static func _resto(ilha, p: Player, ve: Callable, espera: Callable) -> void:
	var tree: SceneTree = ilha.get_tree()
	# ---- descer sozinho
	p.vocacao = "arcanista"
	p.classe = "fogo"
	p.level = 400
	p.mago_real = true
	p._recalc()
	p.mp = p.max_mp
	p.cast_spell("mont:lhama")
	await espera.call(0.4)
	p.cds.clear()
	p.cast_spell("prim:voar")
	await espera.call(0.6)
	ve.call(p.voando and M.de(p) == null and Nuvem.de(p) != null, "voar desce da lhama")
	p.cast_spell("mont:lhama")
	await espera.call(0.6)
	ve.call(not p.voando and M.na_rede(p) == "lhama" and Nuvem.de(p) == null and p.visual.position.y < -40.0, "montar pousa da nuvem (%.0f)" % p.visual.position.y)
	var casa: Building = null
	for b: Building in tree.get_nodes_in_group("predios"):
		if casa == null or b.og.distance_to(Iso.to_grid(p.global_position)) < casa.og.distance_to(Iso.to_grid(p.global_position)):
			casa = b
	var fora: Vector2 = p.global_position
	if casa != null:
		p.global_position = Iso.to_screen(casa.og + casa.rect.size * 0.5)
		await espera.call(0.4)
		ve.call(M.de(p) == null, "entrar em casa desce")
		p.cast_spell("mont:lhama")
		ve.call(M.de(p) == null, "dentro de casa não monta")
		p.global_position = fora
		await espera.call(0.4)
		p.cast_spell("mont:lhama")
		ve.call(M.de(p) != null, "fora de casa monta de novo")
	M.descer(p)
	p.cast_spell("mont:lhama")
	await espera.call(0.2)
	p.immortal_t = 0.0
	p._morrer("teste")
	await espera.call(0.3)
	ve.call(M.de(p) == null and p.visual.sentado < 0.0, "morrer desce")
	# ---- amigo da rede
	var net = load("res://scripts/net/net_nativo.gd").new()
	for q: String in M.BICHOS:
		var limpo: Dictionary = net._clean({"x": fora.x + 200.0, "y": fora.y, "f": "SW", "a": "idle", "n": "Amigo", "mt": q, "l": 400, "c": "fogo"})
		var r := RemotePlayer.new()
		ilha.entities.add_child(r)
		r.global_position = fora + Vector2(200, 0)
		r.apply_state(limpo)
		for i in 60:
			await tree.process_frame
			r.set("_age", 0.0)
		ve.call(M.na_rede(r) == q, "amigo aparece com %s" % q)
		limpo = limpo.duplicate()
		limpo.mt = ""
		r.apply_state(limpo)
		for i in 5:
			await tree.physics_frame
			r.set("_age", 0.0)
		ve.call(M.de(r) == null and not r.visual.oculto, "amigo desce de %s" % q)
		r.queue_free()
	if net is Node:
		net.free()
