extends RefCounted
## Teste (--rede --sala=x --teste-amigo --voc=necromancer|arcanista|druida), em duas instâncias com perfis separados:
## cada uma cria um personagem, vai ao campo de testes, invoca e confere se o outro jogador aparece desenhado.
## Com --lugar=x,y (tiles) escolhe onde. Com janela e --saida=<pasta>, fotografa. Imprime "AMIGO ok" ou o que falhou.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	var voc := "necromancer"
	var meio := WorldMap.CAMPO_MEIO
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--voc="):
			voc = str(a).split("=")[1]
		elif str(a).begins_with("--lugar="):
			var xy := str(a).split("=")[1].split(",")
			meio = Vector2(float(xy[0]), float(xy[1]))
	await tree.create_timer(3.0).timeout
	var p: Player = ilha.player
	Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste " + voc, voc)
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.mago_real = true
	p.level = 400
	p.immortal_t = 1.0e9
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, Iso.to_screen(meio)) < 30.0:
			m.global_position += Vector2(9000, 0)
	var lado := -2.0 if saida == "" else 2.0
	if voc != "necromancer":      # duas instâncias sem janela: cada uma no seu lado
		lado = -lado
	p.global_position = Iso.to_screen(meio + Vector2(lado, 4))
	p.camera.position_smoothing_enabled = false
	var net = NetSync.inst
	for i in 25:
		await tree.create_timer(1.0).timeout
		if not net.remotes.is_empty():
			break
	if net.remotes.is_empty():
		print("AMIGO sem outro jogador: ", net.status)
		tree.quit()
		return
	await tree.create_timer(5.0).timeout      # o outro jogo ainda pode estar se preparando
	p.mp = p.max_mp
	if voc == "necromancer":
		p.cast_spell("necro:chamado")
	var falhas := []
	for i in 5:
		await tree.create_timer(2.0).timeout
		if net.remotes.is_empty():
			falhas.append("sumiu da rede")
			break
		var r = net.remotes.values()[0]
		var corpo = r.visual.layers.get(-1)
		var desenha: bool = r.is_visible_in_tree() and r.visual.is_visible_in_tree() and corpo.is_visible_in_tree() and corpo.item != null and corpo._sprite != null and corpo._sprite.visible
		print("AMIGO %s vê %s | desenha=%s vis=%s visual=%s corpo=%s item=%s anim=%s/%s mod=%s dead=%s classe=%s inv=%d pos=%s eu=%s eq=%s" % [voc, r.display_name, desenha, r.visible, r.visual.visible, corpo.visible, corpo.item != null, r.anim, r.facing, r.visual.modulate, r.dead, r.classe, r._sm_puppets.size(), r.global_position, p.global_position, r._eq_key])
		var erro: float = r.global_position.distance_to(Iso.to_screen(meio + Vector2(-lado, 4)))
		if erro > 40.0:
			falhas.append("%d pontos fora do lugar" % erro)
		if not desenha:
			falhas.append("não desenha")
		if saida != "":
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_png("%s/amigo_%s_%d.png" % [saida, voc, i])
	print("AMIGO ok" if falhas.is_empty() else "AMIGO FALHOU " + str(falhas))
	await tree.create_timer(14.0).timeout
	tree.quit()
