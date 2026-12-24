extends RefCounted
## --teste-abertura [--fotos=pasta] [--tempos=1,2,3]: percorre o filme da abertura e as telas do menu, com uma foto de cada.


static func rodar(ilha: Node, ts: TitleScreen) -> void:
	var pasta := "user://abertura"
	var tempos := [2.4, 5.4, 6.6, 8.6, 10.2, 11.4, 12.8, 13.75, 14.4, 15.4]
	var telas := true
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--tempos="):
			tempos = Array(str(a).get_slice("=", 1).split(",")).map(func(x): return float(x))
		telas = telas and str(a) != "--so-filme"
	DirAccess.make_dir_recursive_absolute(pasta)
	var tree := ilha.get_tree()
	var foto := func(nome: String):
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg(pasta + "/" + nome + ".jpg", 0.9)
	ts._abertura.rever()
	if ts._page:
		ts._page.queue_free()
		ts._page = null
	for q in tempos:
		while ts._abertura._t < q and ts._abertura._filme:
			await tree.process_frame
		await foto.call("filme_%05.2f" % q)
	var falhas := 0
	if telas:
		var n := 0
		while ts._page == null and n < 600:
			n += 1
			await tree.process_frame
		await tree.create_timer(3.0).timeout
		await foto.call("menu")
		var mo: Node = null
		for c in ts._page.get_children():
			if c.has_method("_ir"):
				mo = c
		falhas += 0 if mo else 1
		for k in (mo._paginas.size() if mo else 0):
			mo._ir(k)
			await tree.create_timer(0.7).timeout
			await foto.call("vitrine_%d" % k)
		for v in [1, 2, 3]:
			Chars.create(v, ["fogo", "terra", "fogo"][v - 1], ["Ignis", "Sylva", "Morrigan"][v - 1], MageClass.CRIAVEIS[v - 1])
		for x in [["vagas", ts._show_slots], ["criar", ts._show_create.bind(4)], ["novidades", ts._show_updates], ["volta", ts._show_menu]]:
			(x[1] as Callable).call()
			await tree.create_timer(1.6).timeout
			await foto.call(x[0])
			falhas += 0 if ts._page != null and ts._page.get_child_count() > 0 else 1
	var t0 := Time.get_ticks_usec()
	for i in 90:
		await tree.process_frame
	print("ABERTURA ms por quadro=%.2f" % ((Time.get_ticks_usec() - t0) / 90000.0))
	print("ABERTURA OK" if falhas == 0 else "ABERTURA FALHOU %d" % falhas)
	tree.quit()
