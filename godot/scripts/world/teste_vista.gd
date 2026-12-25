extends RefCounted
## Fotografa lugares do mundo sem interface (--teste-vista --pontos=290,320;300,350 --zoom=0.5 --hora=0.3 --saida=<pasta>), com janela.
## Sai um vista_<x>_<y>.jpg por ponto. Serve para conferir cidade, decoração e placas.


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var arg := {}
	for a in OS.get_cmdline_user_args():
		if "=" in str(a):
			arg[str(a).get_slice("=", 0).trim_prefix("--")] = str(a).split("=", true, 1)[1]
	await tree.create_timer(3.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 9999.0
	p.visual.visible = false
	Settings.level_now = 10
	if arg.has("hora"):       # 0 a 1: 0.3 = dia claro, 0.7 = fim de tarde, 0.86 = noite
		DayNight.force = float(arg.hora)
	for c in ilha.get_children():
		if c is CanvasLayer:
			c.visible = false
	var cam := Camera2D.new()
	ilha.add_child(cam)
	cam.zoom = Vector2.ONE * float(arg.get("zoom", "0.5"))
	cam.make_current()
	for q in str(arg.get("pontos", "290,330")).split(";"):
		var g := Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1)))
		p.global_position = Iso.to_screen(g)
		cam.global_position = Iso.to_screen(g)
		cam.reset_smoothing()
		await tree.create_timer(2.5).timeout
		p.visual.visible = arg.has("jogador")
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/vista_%d_%d.jpg" % [arg.get("saida", "."), int(g.x), int(g.y)], 0.93)
	print("VISTA OK")
	tree.quit()
