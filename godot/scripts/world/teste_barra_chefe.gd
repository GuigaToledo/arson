extends RefCounted
## Teste (--teste-chefe-barra): a barra de vida do chefe (ui/barra_chefe.gd) aparece quando ele mira em mim, acompanha a vida,
## some quando ele me larga ou morre, e vale para quem joga no mundo de um amigo. Imprime "CHEFE ok".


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
	p.invis = false
	var falhas := []
	var confere := func(ok: bool, txt: String):
		print("CHEFE %s %s" % ["ok  " if ok else "FALHA", txt])
		if not ok:
			falhas.append(txt)
	var espera := func(t: float): await tree.create_timer(t).timeout
	var foto := func(nome: String):
		if saida != "":
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [saida, nome])
	var barra = tree.root.find_children("*", "Control", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("barra_chefe.gd"))[0]
	if saida != "":
		p.camera.reset_smoothing()
		p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
	var tipos := Monster.TYPES.keys().filter(func(t): return bool(Monster.TYPES[t].get("chefe", false)))
	print("CHEFE tipos ", tipos.slice(0, 6))
	await espera.call(0.6)
	confere.call(not barra.visible, "sem chefe não há barra")
	var c: Monster = gm.invocar(tipos[0], 1, 60, 100000.0, 0.01, 1.0, "agressiva", 4.0)[0]
	var o: Monster = gm.invocar("orc", 1, 60, 100000.0, 0.01, 1.0, "agressiva", 3.0)[0]
	await espera.call(1.6)
	confere.call(barra.visible and barra.chefe == c and c.foe == p, "chefe mira em mim: %s | %s" % [barra._nome.text, barra._num.text])
	c.hp = 42000.0
	Settings.auto["sabio"] = true
	p.sabio_fala("Análise", Sabio.analise(c, p.level))
	await espera.call(1.2)
	confere.call("42.000 / 100.000" in barra._num.text, "acompanha a vida: %s" % barra._num.text)
	var sab: Control = p.sabio_ui._box
	confere.call(sab.get_global_rect().end.y <= barra.get_global_rect().position.y and absf(sab.get_global_rect().get_center().x - barra.get_global_rect().get_center().x) < 4.0, "fica logo abaixo do Sábio: %s e %s" % [sab.get_global_rect(), barra.get_global_rect()])
	await foto.call("barra")
	p.invis = true
	c.foe = null
	await espera.call(1.2)
	confere.call(not barra.visible, "perdeu o alvo de mim: some")
	p.invis = false
	for i in 30:                     # no meio de um golpe ele só escolhe o alvo depois de terminar
		await espera.call(0.1)
		if barra.visible:
			break
	confere.call(barra.visible and c.foe == p, "voltou a mirar: aparece de novo")
	# dois chefes: vale o que eu escolhi
	var c2: Monster = gm.invocar(tipos[1], 1, 60, 50000.0, 0.01, 1.0, "agressiva", 5.0)[0]
	await espera.call(1.2)
	for par in [c2, c]:
		p.foe = par
		await espera.call(0.3)
		confere.call(barra.chefe == par, "dois chefes, vale o meu alvo: %s" % barra._nome.text)
	c2.queue_free()
	await espera.call(0.3)
	# o chefe também ataca as invocações, e a barra continua enquanto ele briga com elas
	p.foe = null
	p.invis = true
	c.foe = null
	var s := Summon.make(p, ["terra"], false, "Isca")
	s.position = c.global_position + Vector2(70, 30)
	p.summons["isca"] = s
	p.get_parent().add_child(s)
	await espera.call(0.3)
	c.info["atk"] = 60.0
	var golpes := []                 # vida cheia a cada quadro: só golpe de verdade a faz cair
	for i in 300:
		s.hp = s.max_hp
		var cheia := float(s.max_hp)
		await tree.physics_frame
		if s.max_hp == cheia and s.hp < cheia:
			golpes.append(int(cheia - s.hp))
	confere.call(c.foe == s, "chefe mira na invocação")
	confere.call(golpes.size() >= 2 and golpes.max() >= 20, "e bate nela: golpes de %s" % [golpes])
	confere.call(barra.visible and barra.chefe == c, "a barra continua enquanto ele briga com ela")
	confere.call(NetSync.inst == null or NetSync.inst._mira(c) == NetSync.inst.uid, "na rede conta como luta minha")
	# uma invocação longe não acorda o chefe só por aparecer na tela
	c.foe = null
	s.quieto = true
	s.global_position = c.global_position + Iso.to_screen(Vector2(9.5, 0)) - Iso.to_screen(Vector2.ZERO)
	confere.call(c._quem_vejo(6.0) == null, "invocação longe não chama o chefe")
	c.info["atk"] = 1.0
	p.summons.erase("isca")
	s.queue_free()
	p.invis = false
	await espera.call(1.2)
	# mundo de um amigo: o anfitrião diz em quem o chefe mira
	var net = NetSync.inst
	if net != null:
		confere.call(net._mira(c) == net.uid, "anfitrião avisa quem o chefe persegue")
		var antes := [net.enabled, net.net_ready, net.is_host, net.uid]
		net.set_process(false)
		net.enabled = true
		net.net_ready = true
		net.is_host = false
		net.uid = "eu"
		for caso in [["eu", true], ["outro", false], ["", false]]:
			for i in 9:
				var linha := [c.idx, c.global_position.x, c.global_position.y, "S", "idle", 30, 0, randi() % 1000000]
				if caso[0] != "":
					linha.append(caso[0])
				c.apply_remote(linha)
				await espera.call(0.1)
			await espera.call(0.3)
			confere.call(barra.visible == caso[1], "convidado, chefe mira em '%s': barra %s (%s)" % [caso[0], barra.visible, barra._num.text])
		net.enabled = antes[0]
		net.net_ready = antes[1]
		net.is_host = antes[2]
		net.uid = antes[3]
		net.set_process(true)
		c._rseen = 0
		c.mira_rede = ""
	p.foe = null
	await espera.call(1.0)
	c.foe = p
	await espera.call(0.6)
	c.take_damage(999999, p)
	await espera.call(0.3)
	confere.call(barra.visible and barra._num.text.begins_with("0 /"), "morreu: barra vazia por um instante: %s" % barra._num.text)
	await espera.call(1.8)
	confere.call(not barra.visible, "e depois some")
	o.queue_free()
	print("CHEFE ok" if falhas.is_empty() else "CHEFE FALHOU %s" % [falhas])
	tree.quit()
