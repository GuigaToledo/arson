extends RefCounted
## Teste (--teste-coruja): a montaria do Druida (prim:coruja). Nível em que abre, só dele, montar e desmontar, as 8 direções, morrer
## voando, pousar perto de um telhado, acabar a mana e o amigo da rede montado. Com --saida=<pasta>, fotografa no zoom mais longe
## (--perto: de perto; --noite; --bicho=N: só a direção N; --so-fotos: sem a parte da mana, do telhado, da rede e da morte). Imprime "CORUJA ok" ou o que falhou.

const Nuvem := preload("res://scripts/world/nuvem_voadora.gd")
const Fx := preload("res://scripts/world/coruja_fx.gd")
const ID := "prim:coruja"


static func _eh(n, arquivo: String) -> bool:
	return n != null and str(n.get_script().resource_path).ends_with(arquivo)


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var args := OS.get_cmdline_user_args()
	var saida := ""
	for a in args:
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	Chars.create(4, str(Pilares.VOCACOES.druida.kit), "Teste Coruja", "druida")
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.mago_real = true
	var gm = await preload("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	p.invis = false
	p.photo_mode = true
	for n in p.get_children():          # as asas de luz da imortalidade tapavam a coruja nas fotos
		if n.get_script() == preload("res://scripts/world/asas.gd"):
			n.modulate.a = 0.0
	var falhas := []
	var confere := func(ok: bool, oque: String) -> void:
		print("CORUJA %s: %s" % ["ok" if ok else "FALHA", oque])
		if not ok:
			falhas.append(oque)
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	var foto := func(nome: String, meia := Vector2(330, 250), dy := -80.0) -> void:
		if saida == "":
			return
		await RenderingServer.frame_post_draw
		var vp: Viewport = ilha.get_viewport()
		var img := vp.get_texture().get_image()
		var k: float = img.get_size().x / vp.get_visible_rect().size.x      # a janela pode ser maior que a tela lógica
		var c: Vector2 = vp.get_canvas_transform() * (p.global_position + Vector2(0, dy)) * k
		var z: float = vp.get_canvas_transform().get_scale().x * k
		var r := Rect2i(Rect2(c - meia * z, meia * 2.0 * z)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_jpg("%s/%s.jpg" % [saida, nome], 0.94)
	# nível e classe
	p.level = 358
	p._recalc()
	confere.call(not p.spell_unlocked(ID) and not p.spell_unlocked("prim:fenda"), "fechada no 358")
	p.level = 359
	confere.call(p.spell_unlocked(ID) and not p.spell_unlocked("prim:fenda"), "abre no 359, antes da Fenda")
	p.level = 365
	confere.call(not p.spell_unlocked("prim:fenda"), "Fenda fechada no 365")
	p.level = 366
	confere.call(p.spell_unlocked("prim:fenda"), "Fenda abre no 366")
	var P = p.Progressao
	confere.call(P.nivel("prim:escudo", "druida") == 373 and P.nivel("prim:renasc", "druida") == 386 and P.nivel("prim:cata", "druida") == 400 and P.nivel("prim:eco", "druida") == 250, "as outras do Druida no mesmo lugar")
	confere.call(P.nivel("prim:voar", "arcanista") == 359 and P.nivel("prim:dragao", "necromancer") == 359 and P.nivel("prim:renasc", "arcanista") == 373, "as outras classes no mesmo lugar")
	p.level = 400
	for voc in ["arcanista", "necromancer", ""]:
		p.vocacao = voc
		confere.call(not p.spell_unlocked(ID), "fechada para %s" % (voc if voc != "" else "Mago antigo"))
	p.vocacao = "druida"
	p.level = 359
	p._recalc()
	p.bar = []
	p.barra_vistas = {}
	p.novas_na_barra()
	confere.call(p.bar.has(ID), "entra sozinha na barra")
	var ge := GrimorioEspiral.new()
	ge.player = p
	ge.size = Vector2(1200, 700)
	ge._layout()
	confere.call(ge._nos.any(func(n): return str(n.id) == ID and bool(n.ok)), "tem runa no Grimório")
	if saida != "" and "--espiral" in args:
		var cl := CanvasLayer.new()
		cl.layer = 100
		ilha.add_child(cl)
		cl.add_child(ge)
		ge.size = ilha.get_viewport().get_visible_rect().size
		for i in ge._nos.size():
			if str(ge._nos[i].id) == ID:
				ge._sel = i
				ge._sel_id = ID
		await espera.call(0.8)
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg(saida + "/espiral.jpg", 0.94)
		cl.queue_free()
	else:
		ge.free()
	# voar
	if Weather.inst != null:
		Weather.inst.forcado = 0          # céu limpo nas fotos
	DayNight.force = 0.0 if "--noite" in args else 0.5
	p.hp = p.max_hp
	p.mp = p.max_mp
	p.foe = null
	if saida != "":
		p.camera.zoom = Vector2.ONE * (1.8 if "--perto" in args else Settings.ZOOM_MIN)
		p.camera.reset_smoothing()
	var lanca := func() -> void:
		p.cds.clear()
		p.mp = p.max_mp
		p.cast_spell(ID)
	var assenta := func() -> void:      # até o corpo chegar à altura (as fotos rodam devagar)
		for i in 200:
			await tree.process_frame
			var n = Nuvem.de(p)
			if n == null or float(n.get("_t")) > 1.6:
				return
	p.facing = "SE"
	lanca.call()
	confere.call(p.voando and _eh(Nuvem.de(p), "coruja_voadora.gd"), "a coruja vem buscar")
	if saida != "":
		for i in 7:
			var n = Nuvem.de(p)
			while n != null and float(n._t) < 0.14 + 0.17 * i:
				await tree.process_frame
			await foto.call("chega_%d" % i, Vector2(420, 400), -190.0)
	await assenta.call()
	confere.call(p.visual.sentado >= 0.0 and absf(p.visual.position.y + 88.0) < 9.0, "sentado na sela, a %.0f px do chão" % -p.visual.position.y)
	confere.call(Nuvem.na_rede(p) == "sit" and Nuvem.montaria_na_rede(p) == "coruja", "os outros recebem a coruja (versão antiga: a nuvem)")
	var so := -1
	for a in args:
		if str(a).begins_with("--bicho="):
			so = int(str(a).split("=")[1])
	for d in 8:
		p.facing = Iso.DIRS[d]
		var n = Nuvem.de(p)
		n._dir = float(d)
		n._fase = 8.0 * ceilf(n._fase / 8.0)
		for i in 3:
			await tree.process_frame
		confere.call(int(n._tras.frame) / 8 == d and n._tras.frame == n._frente.frame and p.visual.sentado == d * 2.0, "direção %s" % Iso.DIRS[d])
		if saida != "" and (so < 0 or so == d):
			for q in ([0, 2, 4, 6] if so < 0 else range(8)):
				n.set_process(false)
				for s in [n._tras, n._frente]:
					s.frame = d * 8 + q
				await tree.process_frame
				await tree.process_frame
				await foto.call("d%d_%d" % [d, q], Vector2(190, 160), -90.0)
			n.set_process(true)
	await foto.call("tela", Vector2(1600, 1000), 0.0)
	var de: Vector2 = p.global_position
	p.target = de + Vector2(520, 90)
	for i in 6:
		await espera.call(0.35)
		await foto.call("anda_%d" % i, Vector2(420, 300), -80.0)
	confere.call(p.global_position.distance_to(de) > 90.0, "voa para onde o jogador manda")
	p.target = null
	lanca.call()
	confere.call(not p.voando and Nuvem.de(p) == null, "usar de novo desmonta")
	for i in 5:
		await foto.call("sai_%d" % i, Vector2(420, 400), -190.0)
		await espera.call(0.18)
	await espera.call(1.2)
	confere.call(p.visual.sentado < 0.0 and absf(p.visual.position.y) < 1.0, "volta ao chão (%.1f)" % p.visual.position.y)
	await espera.call(5.0)
	var vivas: int = p.get_parent().get_children().filter(func(c): return (is_instance_of(c, Fx.Cena) or is_instance_of(c, Fx.Partida)) and not c.is_queued_for_deletion()).size()
	confere.call(vivas == 0, "nenhuma pena esquecida no mapa (%d)" % vivas)
	if "--so-fotos" in args:
		print("CORUJA " + ("ok" if falhas.is_empty() else "FALHOU " + str(falhas)))
		tree.quit()
		return
	# acabou a mana
	lanca.call()
	await assenta.call()
	p.mp = 0.0
	await espera.call(0.3)
	confere.call(not p.voando and Nuvem.de(p) == null, "sem mana, pousa")
	# telhado: sobe por cima da casa e, ao pousar, procura o chão
	var casa: Building = null
	for b: Building in tree.get_nodes_in_group("predios"):
		if casa == null or b.og.distance_to(Iso.to_grid(p.global_position)) < casa.og.distance_to(Iso.to_grid(p.global_position)):
			casa = b
	if casa != null:
		p.global_position = Iso.to_screen(casa.og + casa.rect.size * 0.5 + Vector2(casa.rect.size.x + 4.0, 0))
		lanca.call()
		await assenta.call()
		p.global_position = Iso.to_screen(casa.og + casa.rect.size * 0.5)
		await espera.call(0.8)
		confere.call(p.no_alto and p.visual.position.y < -110.0, "sobe por cima do telhado (%.0f px)" % -p.visual.position.y)
		await foto.call("telhado", Vector2(420, 400), -190.0)
		p.cast_spell(ID)
		await espera.call(0.6)
		confere.call(not p.voando and not Rect2(casa.og, casa.rect.size).has_point(Iso.to_grid(p.global_position)) and Actor.walkable.call(p.global_position), "pousa fora da casa")
	p.global_position = Iso.to_screen(WorldMap.CAMPO_MEIO)
	await espera.call(0.5)
	# em outro jogador: o estado passa pela rede e só o desenho aparece; sem o campo novo, a nuvem
	var net = load("res://scripts/net/net_nativo.gd").new()
	var bruto := {"x": p.global_position.x + 260.0, "y": p.global_position.y, "f": "SW", "a": "sit", "n": "Amigo", "mt": "coruja", "l": 400, "c": p.classe}
	var limpo: Dictionary = net._clean(bruto)
	confere.call(str(limpo.get("mt")) == "coruja" and str(limpo.a) == "sit", "o campo passa pela limpeza da rede")
	for caso in [["coruja", "coruja_voadora.gd", 60.0], ["", "nuvem_voadora.gd", 30.0]]:
		var r := RemotePlayer.new()
		p.get_parent().add_child(r)
		r.global_position = p.global_position + Vector2(260, 0)
		limpo.mt = caso[0]
		r.apply_state(limpo)
		r.global_position = p.global_position + Vector2(260, 0)
		for i in 400:
			await tree.process_frame
			r.set("_age", 0.0)
			if Nuvem.de(r) != null and float(Nuvem.de(r)._t) > 1.4:
				break
		confere.call(_eh(Nuvem.de(r), caso[1]) and r.visual.position.y < -float(caso[2]), "amigo com mt='%s' em %s, a %.0f px" % [caso[0], caso[1], -r.visual.position.y])
		if caso[0] != "":
			await foto.call("amigo", Vector2(460, 300), -80.0)
		r.queue_free()
		await espera.call(0.2)
	if net is Node:
		net.free()
	# morrer voando
	lanca.call()
	await assenta.call()
	p.immortal_t = 0.0
	p.dead = true
	await espera.call(0.4)
	confere.call(not p.voando and Nuvem.de(p) == null, "morrer voando desmonta")
	print("CORUJA " + ("ok" if falhas.is_empty() else "FALHOU " + str(falhas)))
	tree.quit()
