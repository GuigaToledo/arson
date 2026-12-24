extends RefCounted
## Teste (--teste-mortos): levanta um monstro abatido como sombra (game/morto_vivo.gd), confere o aliado, o limite
## e o renascer. Com janela e --saida=<pasta>, fotografa. Imprime "MORTOS ok" ou o que falhou.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(4.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 1.0e9
	while p.dead:                          # morreu ao entrar, antes da proteção: renasce na vila primeiro
		print("TESTE esperando o personagem renascer")
		await tree.create_timer(0.5).timeout
	p.immortal_t = 1.0e9
	p.debuffs.clear()
	p.level = 100
	for k in Settings.auto:                # só na memória: o personagem do teste não luta nem anda sozinho
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	for sm in p.summons.values():
		sm.queue_free()
	p.summons.clear()
	var gm = preload("res://scripts/gm/game_master.gd").new() if GameMaster.inst == null else GameMaster.inst
	gm.p = p
	var falhas := []
	var alvo: Monster = null
	for m in tree.get_nodes_in_group("monsters"):
		if not m.dead and not m.boss and m.level <= 100 and str(m.body_path).ends_with(".json") and Actor.sprite_body(m.body_path) != null:
			alvo = m
			break
	alvo._respawn = 0.0
	p.global_position = alvo.global_position + Vector2(-150, 30)
	await tree.create_timer(1.0).timeout
	alvo.nocaute_t = 0.0
	alvo._die(null)
	alvo.nocaute_t = 0.0
	alvo.visible = true
	await tree.create_timer(1.0).timeout
	alvo.nocaute_t = 0.0
	p.global_position = alvo.global_position      # se caiu em lugar fechado, o jogo o levou para longe
	if not alvo.dead or not gm.MortoVivo.pode(p, alvo, 8.0):
		falhas.append("o morto não serve: visivel=%s nocaute=%s nivel=%d morto=%s distancia=%.1f" % [alvo.visible, alvo.nocaute_t, alvo.level, alvo.dead, Rules.gdist(p.global_position, alvo.global_position)])
	var n: int = gm.levantar_mortos("orc", 3)
	if n != 3:
		falhas.append("subiram %d de 3" % n)
	if alvo.visible or gm.MortoVivo.pode(p, alvo, 8.0):
		falhas.append("o corpo levantado continua no chão")
	if gm.levantar_mortos("orc", 8) != gm.MAX_ALIADAS - 3:
		falhas.append("passou do limite")
	for i in 9:
		await tree.create_timer(0.8).timeout
		if saida != "":
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/mortos%d.jpg" % [saida, i], 0.9)
	var vivos: Array = gm.aliadas.filter(func(a): return is_instance_valid(a) and not a.dead)
	if vivos.size() != gm.MAX_ALIADAS:
		falhas.append("aliados de pé: %d" % vivos.size())
	for a in vivos:
		var sp = a.visual.layers[-1]._sprite
		if sp.material == null or (sp.material as ShaderMaterial).get_shader_parameter("quadro") == Vector2(100, 100):
			falhas.append("sem corpo de sombra: " + a.display_name)
	alvo._revive()
	if not alvo.visible or alvo.has_meta("levantado"):
		falhas.append("o monstro não renasceu direito")
	gm.remover_aliadas()
	print("MORTOS ok" if falhas.is_empty() else "MORTOS FALHOU " + str(falhas))
	tree.quit()
