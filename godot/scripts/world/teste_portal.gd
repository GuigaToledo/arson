extends Node
## --teste-portal: quanto demora para a lista de destinos abrir (cidade e campo), e as rotas de ida, de volta
## e de um campo a outro pelos portais ativos.

var ok := true


func _rel(r: String, v: bool) -> void:
	ok = ok and v
	print("PORTAL ", "ok     " if v else "FALHA  ", r)


func _ready() -> void:
	_rodar.call_deferred()


func _segundos(n: float) -> void:
	await get_tree().create_timer(n).timeout


## Anda até o portal como num clique e devolve [segundos desde que encostou nele até abrir, abriu].
func _abre(pl: Player, viagem: Node, em: Vector2, limite := 8.0) -> Array:
	viagem.fechar()
	if pl.caminho != null:
		pl.caminho.cancelar()
	pl.target = null
	pl.global_position = Iso.to_screen(em + Vector2(4.0, 0.0))
	await _segundos(0.4)
	pl.target = Iso.to_screen(em)
	var t := 0.0
	var parou := -1.0
	while viagem._painel == null and t < limite:
		await get_tree().process_frame
		t += get_process_delta_time()
		if parou < 0.0 and Iso.to_grid(pl.global_position).distance_to(em) < 1.6:
			parou = t
	return [maxf(0.0, t - parou) if parou >= 0.0 else 0.0, viagem._painel != null]


func _rodar() -> void:
	var isl: Node2D = get_parent()
	while isl.get("player") == null or isl.get_node_or_null("Viagem") == null or isl.get_node("Viagem").portais_campo.is_empty():
		await get_tree().process_frame
	await _segundos(1.5)
	var pl: Player = isl.player
	pl.hp = pl.max_hp
	var viagem: Node = isl.get_node("Viagem")
	var cidade: Vector2 = load("res://scripts/world/ilhas.gd").ponto("portal_cidade")
	for x in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if x.begins_with("--portal-fotos="):
			await _fotos(pl, viagem, cidade, x.get_slice("=", 1))
			get_tree().quit()
			return
	for nome: String in viagem.portais_campo:
		var o: Vector2 = viagem.portais_campo[nome].origem
		pl.pontos[nome] = [o.x, o.y]
	for v in 2:
		var t0 := Time.get_ticks_usec()
		viagem.abrir_menu(pl)
		print("PORTAL   montar a lista levou ", (Time.get_ticks_usec() - t0) / 1000.0, " ms")
		viagem.fechar()
		await _segundos(0.1)
	var r: Array = await _abre(pl, viagem, cidade)
	_rel("cidade: encostou, abriu em %.2f s" % r[0], r[1] and r[0] < 0.4)
	var campo: String = viagem.portais_campo.keys()[0]
	var o: Vector2 = viagem.portais_campo[campo].origem
	# na primeira vez só ativa; na segunda leva à cidade, sem lista
	pl.pontos.erase(campo)
	await _abre(pl, viagem, o, 2.0)
	_rel("campo (%s): a primeira vez ativa e fica ali" % campo, pl.pontos.has(campo) and viagem._painel == null and Iso.to_grid(pl.global_position).distance_to(o) < 3.0)
	await _abre(pl, viagem, o, 3.0)
	await _segundos(1.5)
	_rel("campo: a segunda vez leva à cidade, sem lista", viagem._painel == null and Iso.to_grid(pl.global_position).distance_to(cidade) < 4.5 and pl.travessia == null)
	_rel("chega inteiro: cor, colisão e controle de volta", pl.modulate == Color.WHITE and pl.collision_mask != 0)
	viagem.fechar()
	# passar por cima andando não abre
	pl.global_position = Iso.to_screen(cidade + Vector2(3.0, 0.0))
	await _segundos(0.4)
	pl.run_toggle = true
	pl.target = Iso.to_screen(cidade + Vector2(-3.0, 0.0))
	await _segundos(3.0)
	_rel("de passagem, não abre", viagem._painel == null and Iso.to_grid(pl.global_position).distance_to(cidade) > 2.0)
	viagem.fechar()
	# de um campo a outro, pela cidade
	var rota: Node = get_tree().get_first_node_in_group("rota")
	while not rota.pronta():
		await _segundos(0.3)
	if rota != null:
		var pontos := {}
		for nome: String in viagem.portais_campo:
			pontos[nome] = viagem.portais_campo[nome].origem
		var nomes: Array = pontos.keys()
		var diretos := 0
		var pares := 0
		for i in nomes.size():
			var a: Vector2 = pontos[nomes[i]] + Vector2(2.5, 2.5)
			var b: Vector2 = pontos[nomes[(i + 7) % nomes.size()]] + Vector2(2.5, 2.5)
			var x: Dictionary = rota.calcular({"de": a, "alvos": [b], "vel": 210.0 / 90.5, "voa": false, "portais": pontos, "portal": cidade, "chegada_cidade": cidade + Vector2(3, 0), "ilhas": []})
			if x.motivo != "":
				continue
			pares += 1
			if x.trechos.size() == 3 and (x.trechos[0].portal as Vector2).distance_to(pontos[nomes[i]]) < 1.0 and x.segundos < 30.0:
				diretos += 1
		_rel("de um campo a outro pelos portais, passando pela cidade: %d de %d" % [diretos, pares], diretos > pares * 0.7 and pares > 5)
	print("PORTAL ok" if ok else "PORTAL FALHOU")
	get_tree().quit()


## Com janela: parado ao lado do portal do campo, a travessia inteira e a volta para casa, em sequência.
func _fotos(pl: Player, viagem: Node, cidade: Vector2, pasta: String) -> void:
	var campo: String = viagem.portais_campo.keys()[0]
	var o: Vector2 = viagem.portais_campo[campo].origem
	pl.pontos[campo] = [o.x, o.y]
	pl.immortal_t = 0.0
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.global_position.distance_to(Iso.to_screen(o)) < 1500.0:
			m.queue_free()
	pl.global_position = Iso.to_screen(o + Vector2(2.2, 0.6))
	await _segundos(2.0)
	await _foto(pasta, "a0")
	pl.target = Iso.to_screen(o)
	var t := 0.0
	while pl.travessia == null and t < 5.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	for k in 9:
		await _segundos(0.1)
		await _foto(pasta, "a%d" % (k + 1))
	await _segundos(1.0)
	pl.global_position = Iso.to_screen(cidade + Vector2(3.0, 3.0))
	await _segundos(1.0)
	await _foto(pasta, "b0")
	pl.global_position = Iso.to_screen(o + Vector2(6.0, 4.0))
	pl.target = null
	await _segundos(1.0)
	pl.retornar()
	for k in 14:
		await _segundos(0.3 if k < 9 else 0.08)
		await _foto(pasta, "c%02d" % k)
	print("PORTAL FOTOS")


func _foto(pasta: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta + "/" + nome + ".jpg", 0.9)
