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
func _abre(pl: Player, viagem: Node, em: Vector2) -> Array:
	viagem.fechar()
	if pl.caminho != null:
		pl.caminho.cancelar()
	pl.target = null
	pl.global_position = Iso.to_screen(em + Vector2(4.0, 0.0))
	await _segundos(0.4)
	pl.target = Iso.to_screen(em)
	var t := 0.0
	var parou := -1.0
	while viagem._painel == null and t < 8.0:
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
	r = await _abre(pl, viagem, viagem.portais_campo[campo].origem)
	_rel("campo (%s): abriu em %.2f s" % [campo, r[0]], r[1] and r[0] < 0.4)
	viagem.fechar()
	# passar por cima andando não abre
	pl.global_position = Iso.to_screen(cidade + Vector2(3.0, 0.0))
	await _segundos(0.4)
	pl.run_toggle = true
	pl.target = Iso.to_screen(cidade + Vector2(-3.0, 0.0))
	await _segundos(3.0)
	_rel("de passagem, não abre", viagem._painel == null and Iso.to_grid(pl.global_position).distance_to(cidade) > 2.0)
	viagem.fechar()
	# de um campo a outro, direto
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
			if x.trechos.size() == 2 and (x.trechos[0].portal as Vector2).distance_to(pontos[nomes[i]]) < 1.0 and x.segundos < 15.0:
				diretos += 1
		_rel("de um campo a outro direto pelos portais: %d de %d" % [diretos, pares], diretos > pares * 0.7 and pares > 5)
	print("PORTAL ok" if ok else "PORTAL FALHOU")
	get_tree().quit()
