extends RefCounted
## Teste (--teste-olhar): parado, o personagem e a invocação olham para o alvo; andando, olham para onde andam.
## Imprime "OLHAR ok" ou o que falhou.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var gm = await preload("res://scripts/world/teste_ceifador.gd").preparar(ilha)
	if gm == null:
		return
	var p: Player = ilha.player
	var f := []
	var alvo := Dummy.new()
	alvo.position = p.global_position + Vector2(180, 0)      # a leste
	ilha.entities.add_child(alvo)
	var sm := Summon.make(p, ["fogo"], false)
	sm.position = p.global_position
	ilha.entities.add_child(sm)
	await tree.process_frame
	for a: Actor in [p, sm]:
		var nome := "personagem" if a == p else "invocação"
		a.set_physics_process(false)
		a.foe = alvo
		a.walkable = Callable()
		a.move(Vector2.ZERO, false, 0.016)
		if a.facing != "E":
			f.append("%s parado olha %s" % [nome, a.facing])
		for d in [["O", Vector2(-1, 0)], ["N", Vector2(0, -1)], ["S", Vector2(0, 1)]]:
			a.move(d[1], true, 0.016)
			if a.facing != Iso.dir_from_vector(d[1]) or a.visual.recua:
				f.append("%s andando para %s olha %s" % [nome, d[0], a.facing])
		a.move(Vector2.ZERO, false, 0.016)
		if a.facing != "E":
			f.append("%s parou e olha %s" % [nome, a.facing])
		a.foe = null
		a.move(Vector2(-1, 0), false, 0.016)
		var indo := a.facing
		a.move(Vector2.ZERO, false, 0.016)
		if a.facing != indo:
			f.append("%s sem alvo mudou para %s" % [nome, a.facing])
	# a invocação que abre espaço no meio da luta não vira as costas
	sm.foe = alvo
	sm.passinho = true
	sm.move(Vector2(-1, 0), false, 0.016)
	if sm.facing != "E" or not sm.visual.recua:
		f.append("passinho da invocação olha " + sm.facing)
	print("OLHAR " + ("ok" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()


class Dummy extends Node2D:
	var dead := false
	var level := 1
	var hp := 100.0
	var max_hp := 100.0
