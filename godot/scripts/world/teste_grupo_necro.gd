extends RefCounted
## Foto do grupo do Necromancer (--teste-gruponecro --saida=<pasta>): dois magos, o Ceifador e o Rei do Abismo, de perto,
## parados, andando e lutando. Imprime "GRUPONECRO ok".


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := "user://"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	var gm = await load("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	if "--elementais" in OS.get_cmdline_user_args():
		await _elementais(ilha, p, saida)
		return
	var N = load("res://scripts/game/necromante.gd")
	var quem := ["mago1", "ceifador", "mago2", "rei"]
	for i in quem.size():
		N._nascer(p, quem[i], i, quem.size())
	var foto := func(nome: String):
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [saida, nome], 0.92)
	p.camera.zoom = Vector2.ONE * 1.5
	await tree.create_timer(2.5).timeout
	await foto.call("grupo_parado")
	for k in 4:
		gm.spawn_monster("orc", p.global_position + Vector2(170, 0).rotated(k * 1.3) * Vector2(1, 0.6)) if gm.has_method("spawn_monster") else null
	p.global_position += Vector2(60, 20)
	await tree.create_timer(0.7).timeout
	await foto.call("grupo_anda")
	var vivos: int = p.summons.values().filter(func(s): return is_instance_valid(s) and s.visual.body_item != null).size()
	print("GRUPONECRO %s: %d de %d" % ["ok" if vivos == quem.size() else "FALHOU", vivos, quem.size()])
	tree.quit()


## --elementais: os oito elementais e as quatro fusões lado a lado, cada um num movimento.
static func _elementais(ilha, p, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	var quais := [["terra"], ["lava"], ["gelo"], ["fogo"], ["vento"], ["raio"], ["agua"], ["natureza"], ["fogo", "agua"], ["agua", "fogo"], ["terra", "fogo"], ["vento", "fogo"]]
	var anims := ["idle", "punch", "kick", "spin", "headbutt", "grab", "walk", "punch", "idle", "walk", "punch", "kick"]
	var feitos := 0
	for i in quais.size():
		var sm = load("res://scripts/game/summon.gd").make(null, quais[i], quais[i].size() > 1)
		sm.puppet = true
		sm.position = p.position + Vector2(-330 + (i % 4) * 210, -150 + (i / 4) * 150)
		sm.puppet_target = sm.position
		ilha.entities.add_child(sm)
		sm.anim = anims[i]
		sm.facing = "SE"
		feitos += 1
	p.camera.zoom = Vector2.ONE * 1.4
	await tree.create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	ilha.get_viewport().get_texture().get_image().save_jpg(saida + "/elementais.jpg", 0.92)
	print("GRUPONECRO ok: elementais %d" % feitos)
	tree.quit()
