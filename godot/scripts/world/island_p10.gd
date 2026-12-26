## Parte 10 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p9.gd"


func _teste_grupo_rede() -> void:
	var painel = null
	var net = NetSync.inst
	for t in 60:
		await get_tree().create_timer(1.0).timeout
		if net != null and net.remotes.size() >= 1:
			break
	if net == null or net.remotes.is_empty():
		print("GRUPOREDE sem outro jogador")
		return
	painel = player.get_tree().get_first_node_in_group("grupo_painel")
	var GP = load("res://scripts/ui/grupo_panel.gd")
	painel = GP.inst
	print("GRUPOREDE host=", net.is_host, " painel=", painel != null, " remotos=", net.remotes.size())
	var outro: Node = net.remotes.values()[0]
	await get_tree().create_timer(3.0).timeout
	if not net.is_host and painel != null:
		painel._convidar(outro)
	for t in 20:
		await get_tree().create_timer(1.0).timeout
		if net.is_host and painel != null and not painel._convite.is_empty() and player.grupo == "":
			print("GRUPOREDE convite recebido de ", painel._convite.get("nome", "?"))
			player.grupo = str(painel._convite.get("grupo", ""))
	var grupos := []
	for r in get_tree().get_nodes_in_group("remote_players"):
		grupos.append([str(r.display_name), str(r.grupo), r == outro])
	print("GRUPOREDE final host=", net.is_host, " meu grupo=", player.grupo, " remotos=", grupos)


func _teste_grupo() -> void:
	await get_tree().create_timer(2.5).timeout
	var G = load("res://scripts/game/grupo.gd")
	var Rp = load("res://scripts/net/remote_player.gd")
	player.grupo = ""
	var amigo: Node2D = Rp.new()
	amigo.position = player.global_position + Vector2(60, 0)
	entities.add_child(amigo)
	var estranho: Node2D = Rp.new()
	estranho.position = player.global_position + Vector2(-60, 0)
	entities.add_child(estranho)
	var todos: Array = [player, amigo, estranho]
	var sozinho: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "g1"
	amigo.grupo = "g1"
	amigo.uid = "amigo"
	G.convidar("g1", G.id_de(player))
	G.convidar("g1", "amigo")
	var junto: Array = G.dividem(player, player.global_position, todos)
	amigo.global_position = player.global_position + Vector2(5000, 0)
	var longe: Array = G.dividem(player, player.global_position, todos)
	G.convidados = {}
	amigo.global_position = player.global_position
	var penetra: int = G.dividem(player, player.global_position, todos).size()
	player.grupo = "g1"
	print("GRUPO sozinho=", sozinho.size(), " no grupo=", junto.size(), " amigo longe=", longe.size(), " sem convite=", penetra)
	var ok: bool = sozinho.size() == 1 and junto.size() == 2 and longe.size() == 1 and penetra == 1
	# mensagem no chat
	var xp0 := player.xp
	player.gain_xp(50, 0, "Teste", 3)
	var linha := ""
	for l in load("res://scripts/game/registro.gd").linhas:
		if str(l).contains("dividido entre 3"):
			linha = str(l)
	print("GRUPO chat=", linha != "")
	ok = ok and linha != "" and player.xp == xp0 + 50
	print("GRUPO OK" if ok else "GRUPO FALHOU")


## Foto (?teste=verlava): leva o jogador até a maior mancha de lava do mapa.
func _teste_verlava() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	var melhor := Vector2i(-1, -1)
	var viz := 0
	for y in range(2, mini(map.h, CONT_Y) - 2):
		for x in range(2, map.base_w - 2):
			if map.at(x, y) != "l":
				continue
			var q := 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if map.at(x + dx, y + dy) == "l":
						q += 1
			if q > viz:
				viz = q
				melhor = Vector2i(x, y)
	print("VERLAVA maior mancha em ", melhor, " vizinhos=", viz)
	player.global_position = Iso.to_screen(Vector2(melhor.x, melhor.y + 5))
	player.camera.reset_smoothing()
	player.set_zoom(1.5)
	DayNight.force = 0.3


## Medida (--teste-fisica): de onde vem o custo da física por quadro (corpos, monstros, colisões).
func _teste_fisica() -> void:
	await get_tree().create_timer(4.0).timeout
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(Vector2(27.5, 96))
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var med := func(nome: String) -> void:
		var soma := 0.0
		var n := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().physics_frame
			soma += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			n += 1
		print("FISICA ", nome, ": ", snappedf(soma / n, 0.1), " ms por passo (", n, " passos) ativos=", int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)), " pares=", int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)), " ilhas=", int(Performance.get_monitor(Performance.PHYSICS_2D_ISLAND_COUNT)))
	var com_mask := 0
	for sb in get_tree().root.find_children("*", "StaticBody2D", true, false):
		if sb.collision_mask != 0:
			com_mask += 1
	print("FISICA corpos estaticos ainda com mascara=", com_mask)
	await med.call("antes")
	var qual := "A"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--fis="):
			qual = str(a).split("=")[1]
	var sbs := get_tree().root.find_children("*", "StaticBody2D", true, false)
	print("FISICA variante ", qual, " em ", sbs.size(), " corpos")
	for sb in sbs:
		match qual:
			"A": sb.set_physics_process_internal(false)
			"B": sb.set_process_internal(false)
			"C": sb.process_mode = Node.PROCESS_MODE_DISABLED
			"D": sb.set_notify_transform(false)
			"E": sb.set_physics_process(false)
	await med.call("depois da variante " + qual)
	await med.call("de novo " + qual)
	await med.call("tudo ligado")
	var mons := get_tree().get_nodes_in_group("monsters")
	for m in mons:
		m.set_physics_process(false)
	await med.call("sem IA dos monstros")
	var corpos := get_tree().root.find_children("*", "CharacterBody2D", true, false)
	for c in corpos:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("sem nenhum personagem (CharacterBody2D)")
	var props := get_tree().root.find_children("*", "StaticBody2D", true, false)
	print("FISICA corpos estaticos=", props.size(), " personagens=", corpos.size())
	for p in props:
		p.set_physics_process(false)
		p.set_process(false)
		p.set_physics_process_internal(false)
		p.set_process_internal(false)
	await med.call("props sem process nenhum")
	for p in props:
		p.collision_mask = 0
	await med.call("props só com camada (mask 0)")
	var teste_ok := true
	for p in props:
		p.collision_layer = 0
	await med.call("props sem camada também")
	for p in props:
		p.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("sem corpos estáticos")


## Foto (?teste=vermagias): abre o menu de magias com o mouse em cima de uma magia primordial.
func _teste_vermagias() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	player.mago_real = true
	player.skills.magia = [74, 0.0]
	player.level = 300
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	hud.game_menu.toggle()
	hud.game_menu._show(1)
	await get_tree().create_timer(1.0).timeout
	var arv = hud.game_menu.find_children("*", "Control", true, false).filter(func(n): return n is SpellTree)
	if not arv.is_empty():
		var t: SpellTree = arv[0]
		await get_tree().create_timer(0.3).timeout
		for nodo in t._nodes:
			if str(nodo[1].id) == "prim:ruina" or str(nodo[1].id) == "prim:escudo":
				t._hover = t._nodes.find(nodo)


## Medida (--teste-fisica --fis=servidor|estaticos|personagens|layer): custo da física por passo.
func _teste_fisica2() -> void:
	await get_tree().create_timer(4.0).timeout
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(Vector2(27.5, 96))
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var med := func(nome: String) -> void:
		await get_tree().create_timer(1.5).timeout
		var soma := 0.0
		var n := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().physics_frame
			soma += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			n += 1
		print("FISICA ", nome, ": ", snappedf(soma / n, 0.1), " ms por passo")
	await med.call("tudo ligado")
	var qual := ""
	for a2 in OS.get_cmdline_user_args():
		if str(a2).begins_with("--fis="):
			qual = str(a2).split("=")[1]
	match qual:
		"servidor":
			PhysicsServer2D.set_active(false)
		"estaticos":
			for p in get_tree().root.find_children("*", "StaticBody2D", true, false):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"personagens":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"layer":
			for p in get_tree().root.find_children("*", "StaticBody2D", true, false):
				p.collision_layer = 0
		"monstros":
			for p in get_tree().get_nodes_in_group("monsters"):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"mascara":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				if p != player:
					p.collision_mask = 0
		"semslide":
			for p in get_tree().get_nodes_in_group("npcs"):
				p.set_physics_process(false)
		"npcs":
			for p in get_tree().get_nodes_in_group("npcs"):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"outros":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				if not p.is_in_group("monsters") and not p.is_in_group("npcs"):
					print("FISICA outro: ", p.name, " ", p.get_script().resource_path if p.get_script() else "")
					p.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("depois: " + qual)


## Teste (--teste-textos): mensagens do mesmo lugar saem em cascata, uma depois da outra.
func _teste_textos() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	CombatText.items.clear()
	for i in 6:
		CombatText.add(player.global_position + Vector2(0, -100), "mensagem %d" % i, Color(1, 1, 0.6), i == 3)
	var esperas: Array = CombatText.items.map(func(it): return snappedf(-float(it.t), 0.01))
	print("TEXTOS esperas=", esperas)
	var ok: bool = esperas[0] == 0.0 and esperas[5] > esperas[1] and esperas[1] > 0.0
	# dano e cura não esperam nem fazem esperar
	for s in ["123", "45!", "9 (resiste)", "escudo -30", "+80"]:
		CombatText.add(player.global_position + Vector2(0, -100), s, Color.RED)
		ok = ok and CombatText.items[-1].t == 0.0 and CombatText.items[-1].num
	CombatText.add(player.global_position + Vector2(0, -100), "Item: Anel", Color.WHITE)
	ok = ok and CombatText.items[-1].t < 0.0 and not CombatText.items[-1].num
	CombatText.add(player.global_position + Vector2(900, 0), "longe", Color.WHITE)
	ok = ok and CombatText.items[-1].t == 0.0
	await get_tree().create_timer(1.5).timeout
	if "--teste-vertextos" in _test_args():
		for i in 6:
			CombatText.add(player.global_position + Vector2(0, -100), "Troll: +%d xp" % (i * 100), Color(1, 1, 1))
		return
	print("TEXTOS OK" if ok else "TEXTOS FALHOU")


## Teste (--teste-autoluz): com o ataque automático, as magias de Luz entram e as bênçãos
## são renovadas quando acabam.
func _teste_autoluz() -> void:
	await get_tree().create_timer(2.0).timeout
	for k in player.skills:
		player.skills[k] = [80, 0.0]
	player.level = 400      # as magias abrem pelo nível do personagem
	player._recalc()
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	var alvo := Monster.new().configure("ogro", player.global_position + Vector2(120, 0))
	entities.add_child(alvo)
	alvo.max_hp = 1e9
	alvo.hp = 1e9
	player.immortal_t = 0.0
	player.bar = ["fogo:1", "fogo:2", "", "", "", "", "", ""]
	var antes: bool = Settings.auto.ataque
	Settings.auto.ataque = true
	Settings.auto.pocao_mana = true
	Settings.auto.infinitas = true
	player.foe = alvo
	var vistos := {}
	var curou := false
	for volta in 120:
		player.mp = player.max_mp
		if volta == 40:
			player.hp = player.max_hp * 0.4
		if volta == 60:
			curou = player.hp > player.max_hp * 0.5 or player.immortal_t > 0.0
		if volta == 70:
			vistos.erase("bencao")
			vistos.erase("aura")
			vistos.erase("espirito")
			player.nbuf.clear()
			player.buff_t = 0.0
			for k in ["luz:2", "luz:5", "luz:6"]:
				player.cds[k] = 0.0
		if player.Papeis.tem(player, "guerra"):      # no lugar da Bênção e do Espírito, os reforços do Arcanista
			vistos["bencao"] = true
		if player.buff_t > 0.5:
			vistos["aura"] = true
		if player.Papeis.tem(player, "fenix"):
			vistos["espirito"] = true
		if player.immortal_t > 0.5:
			vistos["ascensao"] = true
		player.foe = alvo
		await get_tree().create_timer(0.25).timeout
	Settings.auto.ataque = antes
	var ok := curou and vistos.has("bencao") and vistos.has("aura") and vistos.has("espirito") and vistos.has("ascensao")
	print("AUTOLUZ renovadas=", vistos.keys(), " curou=", curou)
	print("AUTOLUZ OK" if ok else "AUTOLUZ FALHOU")


## Teste (--teste-controles): teclas, mapa com névoa, fala sobre a cabeça e escudo.
func _teste_controles() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 0.0
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	var tecla := func(kc: Key):
		var e := InputEventKey.new()
		e.keycode = kc
		e.physical_keycode = kc
		e.pressed = true
		Input.parse_input_event(e)
		var s := e.duplicate()
		s.pressed = false
		Input.parse_input_event(s)
	var ok := true
	var corre := player.run_toggle
	tecla.call(KEY_R)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES R alterna=", player.run_toggle != corre)
	ok = ok and player.run_toggle != corre
	tecla.call(KEY_M)
	await get_tree().create_timer(0.5).timeout
	var abriu: bool = hud._mapa_g != null
	tecla.call(KEY_M)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES mapa abre=", abriu, " fecha=", hud._mapa_g == null)
	ok = ok and abriu and hud._mapa_g == null
	var nb = hud.minimap.neblina
	var aqui := Iso.to_grid(player.global_position)
	print("CONTROLES nevoa aqui=", nb.visto(aqui), " longe=", nb.visto(aqui + Vector2(60, 60)))
	ok = ok and nb.visto(aqui) and not nb.visto(aqui + Vector2(60, 60))
	for kc in [KEY_B, KEY_B, KEY_I, KEY_I]:
		tecla.call(kc)
		await get_tree().create_timer(0.3).timeout
	tecla.call(KEY_P)
	await get_tree().create_timer(0.3).timeout
	var ficha: bool = hud.game_menu.visible and hud.game_menu._cur == 0
	tecla.call(KEY_P)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES P ficha=", ficha, " fecha=", not hud.game_menu.visible)
	ok = ok and ficha and not hud.game_menu.visible
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	nb.revelar(Iso.to_grid(player.global_position))
	tecla.call(KEY_T)
	await get_tree().create_timer(4.5).timeout
	print("CONTROLES T templo=", Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0)
	ok = ok and Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0
	hud.net.say("teste de fala")
	await get_tree().create_timer(0.5).timeout
	print("CONTROLES fala=", player.fala, " resta=", (player.fala_ate - Time.get_ticks_msec()) / 1000)
	ok = ok and player.fala == "teste de fala" and player.fala_ate - Time.get_ticks_msec() > 13000
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))  # fora da área segura
	player.shield_hp = 100.0
	player.shield_max = 100.0
	player.shield_els = [player.elem_a()]
	var vida := player.hp
	player.take_damage(40, "Rato")
	print("CONTROLES escudo segura o golpe inteiro=", player.hp == vida and player.shield_hp < 100.0)
	ok = ok and player.hp == vida and player.shield_hp < 100.0
	nb.salvar()
	print("CONTROLES mapa salvo=", FileAccess.file_exists(Chars.mapa()))
	print("CONTROLES OK" if ok else "CONTROLES FALHOU")


## Teste (--teste-fantoche), no jogador CONVIDADO: ao lado de um monstro longe do anfitrião,
## ele precisa andar/atacar e perder vida quando leva dano.
func _teste_fantoche() -> void:
	player.immortal_t = 900.0
	await get_tree().create_timer(18.0).timeout
	var sync := NetSync.inst
	print("FANTOCHE conectado=", sync.net_ready, " convidado=", NetSync.is_puppet(), " online=", sync.online_count)
	var falhas := 0
	for tipo in ["goblin", "ogro", "zumbi"]:
		var alvos: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.mtype == tipo and not m.dead)
		if alvos.is_empty():
			continue
		var m: Monster = alvos[0]
		player.global_position = m.global_position + Vector2(90, 10)
		await get_tree().create_timer(3.0).timeout
		var p0: Vector2 = m.global_position
		var h0 := m.hp
		for k in 4:
			m.take_damage(7, player)
			await get_tree().create_timer(0.7).timeout
		var ok := m.hp < h0 or m.dead
		print("FANTOCHE ", tipo, " vida ", int(h0), "->", int(m.hp), " andou=", int(m.global_position.distance_to(p0)), " anim=", m.anim, " processo=", m.process_mode, " ", "OK" if ok else "FALHA")
		if not ok:
			falhas += 1
	print("FANTOCHE falhas=", falhas)


## Teste (--teste-retorno-upd): anota o lugar, muda tudo e confere que volta igual.
func _teste_retorno_upd() -> void:
	await get_tree().create_timer(2.0).timeout
	var onde := _free_tile(CAMPO_TESTE)
	player.global_position = Iso.to_screen(onde + Vector2(0.5, 0.5))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().process_frame
	await AppUpdate.esperar_hora_boa(get_tree())
	player.hp = player.max_hp * 0.42
	player.mp = player.max_mp * 0.17
	var antes := Iso.to_grid(player.global_position)
	AppUpdate.guardar_retorno(get_tree())
	player.global_position = Iso.to_screen(map.spawn)
	player.hp = player.max_hp
	player.mp = player.max_mp
	var v := AppUpdate.ler_retorno()
	_voltar_ao_lugar(v, Chars.slot)
	var d := Iso.to_grid(player.global_position).distance_to(antes)
	var ok := d < 0.1 and absf(player.hp / player.max_hp - 0.42) < 0.03 and absf(player.mp / player.max_mp - 0.17) < 0.03
	print("RETORNOUPD distancia=", d, " vida=", player.hp / player.max_hp, " mana=", player.mp / player.max_mp, " limpo=", AppUpdate.ler_retorno().is_empty())
	print("RETORNOUPD OK" if ok else "RETORNOUPD FALHOU")


## Teste (--teste-msgrede): a lista de monstros de cada jogador cabe numa mensagem, dá para ler e traz os mais próximos.
func _teste_msg_rede() -> void:
	await get_tree().create_timer(2.0).timeout
	var montador = load("res://scripts/net/net_mundo.gd")
	var sync := NetSync.new()
	add_child(sync)
	var amigo := Node2D.new()
	entities.add_child(amigo)
	sync.remotes = {"amigo": amigo}
	var pior := 0
	var mais := 0
	var erros := 0
	# um amigo em cima de cada monstro, um de cada vez
	for m in get_tree().get_nodes_in_group("monsters"):
		amigo.global_position = m.global_position
		var txt := str(montador.new().montar(sync).get("amigo", ""))
		var l = JSON.parse_string(txt)
		if not l is Array or (m.idx >= 0 and not l.any(func(x): return int(x[0]) == m.idx)):
			erros += 1
			continue
		pior = maxi(pior, txt.length())
		mais = maxi(mais, l.size())
	print("MSGREDE pior caso=", pior, " bytes, com até ", mais, " monstros; erros=", erros)
	print("MSGREDE OK" if erros == 0 and pior <= 13002 and mais > 5 else "MSGREDE FALHOU")
	amigo.queue_free()
	sync.queue_free()


## Teste (--teste-mineracao): picareta no Borin, rochas alcançáveis, minerar, XP, rocha que
## esgota, nível exigido e o que fica salvo.
func _teste_mineracao() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.info.get("dummy", false):
			m.queue_free()
	var rochas := get_tree().get_nodes_in_group("rochas")
	var livre := {Vector2i(map.spawn): true}
	var fila: Array[Vector2i] = [Vector2i(map.spawn)]
	var ilhas: Array = Ilhas.dados().ilhas
	for il in ilhas:
		var c := Vector2i(int(il.chegada[0]), int(il.chegada[1]))
		livre[c] = true
		fila.append(c)
	var i := 0
	while i < fila.size():
		var p: Vector2i = fila[i]
		i += 1
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + dv
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	var fora := rochas.filter(func(r): return not livre.has(Vector2i(Iso.to_grid(r.margem if "margem" in r else r.position)))).size()
	var cobre := rochas.filter(func(r): return r.metal.id == "cobre")
	var ferro := rochas.filter(func(r): return r.metal.id == "ferro")
	print("MINERACAO rochas=", rochas.size(), " sem caminho=", fora, " cobre=", cobre.size(), " ferro=", ferro.size())
	var ok := rochas.size() >= 200 and fora == 0 and cobre.size() >= 12
	player.level = 1
	player.prof = {}
	player.ferramentas = []
	player.loot = {}
	player.bag.clear()  # o perfil de teste pode estar com a mochila cheia
	player.gold = 500
	var r: Node2D = cobre[0]
	player.global_position = r.global_position + Vector2(48, 10)
	await get_tree().create_timer(0.3).timeout
	player._minerador().tocar(r)
	var sem: bool = not player.mineracao.trabalhando
	player.ferramentas = ["picareta"]
	player._minerador().tocar(ferro[0])
	await get_tree().create_timer(0.2).timeout
	player.global_position = ferro[0].global_position + Vector2(48, 10)
	player.target = null
	player._minerador().tocar(ferro[0])
	var exige: bool = not player.mineracao.trabalhando
	player.global_position = r.global_position + Vector2(48, 10)
	player.target = null
	await get_tree().create_timer(0.3).timeout
	var M = load("res://scripts/game/mineracao.gd")
	M.ciclo = 1.5
	player._minerador().tocar(r)
	var comecou: bool = player.mineracao.trabalhando
	await get_tree().create_timer(0.2).timeout
	var vis: CharacterVisual = player.visual
	var mao: EquipLayer = vis.layers.get(EquipSlot.Slot.MAIN_HAND)
	var na_mao: bool = vis.na_mao == "picareta" and mao != null and mao.item.id == &"picareta" and mao._lay_spr != null and mao._lay_spr.animation.begins_with("mine")
	var corpo: EquipLayer = vis.layers[-1]
	na_mao = na_mao and corpo._sprite.animation.begins_with("mine")
	for k in 60:
		if not player.mineracao.trabalhando:
			break
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.2).timeout
	var voltou: bool = vis.na_mao == "" and (mao.item == null or mao.item.id != &"picareta")
	print("MINERACAO ferramenta na mao=", na_mao, " arma de volta=", voltou)
	ok = ok and na_mao and voltou
	var pegou := int(player.loot.get("min_cobre", 0))
	print("MINERACAO sem picareta recusa=", sem, " ferro exige nivel=", exige, " comecou=", comecou, " minerios=", pegou,
		" xp=", player.prof.get("mineracao", 0), " esgotou=", not r.cheia(), " parou=", not player.mineracao.trabalhando)
	ok = ok and sem and exige and comecou and pegou >= 1 and pegou <= 10 and absi(int(player.prof.get("mineracao", 0)) - 18 * pegou) <= pegou and not r.cheia() and not player.mineracao.trabalhando
	# os minérios saem aos poucos; sair antes leva só o que saiu; ser atacado pausa e volta sozinho
	var r3: Node2D = cobre[2]
	r3.trab = {"qtd": 6, "ent": 0, "prog": 0.0, "gema": -1.0}
	player.loot.erase("min_cobre")
	player.global_position = r3.global_position + Vector2(48, 10)
	player.target = null
	M.ciclo = 6.0
	player.prof["mineracao"] = 100000      # nível alto: nenhuma tentativa falha
	await get_tree().create_timer(0.3).timeout
	player._minerador().tocar(r3)
	await get_tree().create_timer(1.9).timeout
	var meio_r3 := int(player.loot.get("min_cobre", 0))
	var ainda: bool = r3.cheia()
	player.hp -= player.max_hp * 0.1  # levou um golpe
	await get_tree().create_timer(0.3).timeout
	var pausou: bool = player.mineracao.pausado and not player.mineracao.trabalhando
	await get_tree().create_timer(2.1).timeout
	var retomou: bool = player.mineracao.trabalhando
	await get_tree().create_timer(3.0).timeout
	var total_r3 := int(player.loot.get("min_cobre", 0))
	print("MINERACAO aos poucos meio_r3=", meio_r3, " pausou=", pausou, " retomou=", retomou, " total_r3=", total_r3, " esgotou=", not r3.cheia())
	ok = ok and meio_r3 >= 2 and meio_r3 <= 4 and ainda and pausou and retomou and total_r3 == 6 and not r3.cheia()
	# sair no meio_r3
	var r4: Node2D = cobre[3]
	r4.trab = {"qtd": 6, "ent": 0, "prog": 0.0, "gema": -1.0}
	player.loot.erase("min_cobre")
	player.global_position = r4.global_position + Vector2(48, 10)
	player.target = null
	await get_tree().create_timer(0.3).timeout
	player._minerador().tocar(r4)
	await get_tree().create_timer(1.9).timeout
	player.global_position += Vector2(80, 0)
	await get_tree().create_timer(0.5).timeout
	var levou := int(player.loot.get("min_cobre", 0))
	print("MINERACAO saiu no meio_r3 levou=", levou, " rocha ainda=", r4.cheia(), " restam=", int(r4.trab.qtd) - int(r4.trab.ent))
	ok = ok and levou >= 2 and levou <= 4 and r4.cheia() and not player.mineracao.trabalhando
	M.ciclo = 1.5
	# andar interrompe
	var r2: Node2D = cobre[1]
	player.global_position = r2.global_position + Vector2(48, 10)
	player.target = null
	await get_tree().create_timer(0.3).timeout
	player._minerador().tocar(r2)
	await get_tree().create_timer(0.4).timeout
	player.global_position += Vector2(60, 0)  # saiu andando
	await get_tree().create_timer(0.4).timeout
	var interrompe: bool = not player.mineracao.trabalhando
	# sem parar: vai de rocha em rocha sozinho
	player.global_position = r2.global_position + Vector2(48, 10)
	player.target = null
	await get_tree().create_timer(0.3).timeout
	var antes := int(player.loot.get("min_cobre", 0))
	player.run_toggle = true
	player._minerador().tocar(r2)
	player.mineracao.alternar_auto()
	var mineradas := 0
	var vistas := {}
	for k in 90:
		await get_tree().create_timer(1.0).timeout
		for rr in cobre:
			if not rr.cheia() and not vistas.has(rr) and rr != r:
				vistas[rr] = true
				mineradas += 1
		if mineradas >= 3:
			break
	var ganhou := int(player.loot.get("min_cobre", 0)) - antes
	var botao: bool = player.mineracao._botao.visible
	var salvo_auto: bool = player.coleta_auto == "mineracao"
	player.save()
	player.coleta_auto = ""
	player._load()
	salvo_auto = salvo_auto and player.coleta_auto == "mineracao"  # sobrevive a recarregar o jogo
	var morreu_ok: bool = true
	player.mineracao.alternar_auto()
	salvo_auto = salvo_auto and player.coleta_auto == ""
	print("MINERACAO sem parar salvo=", salvo_auto)
	ok = ok and salvo_auto
	await get_tree().create_timer(0.3).timeout
	print("MINERACAO automatico rochas=", mineradas, " minerios=", ganhou, " botao=", botao, " desliga=", not player.mineracao.auto)
	ok = ok and mineradas >= 3 and ganhou >= 3 and botao and not player.mineracao.auto
	M.ciclo = 30.0
	var tinha := int(player.loot.get("min_cobre", 0))
	var xp_fim := int(player.prof.get("mineracao", 0))
	# salvar e carregar
	player.save()
	player.prof = {}
	player.ferramentas = []
	player._load()
	var salvo: bool = player.ferramentas.has("picareta") and int(player.prof.get("mineracao", 0)) == xp_fim and int(player.loot.get("min_cobre", 0)) == tinha
	var P = load("res://scripts/game/profissoes.gd")
	# as regras: metade no nível do minério, 100% bem acima; cada grau encurta a tentativa
	var C = load("res://scripts/game/coleta.gd")
	var regras: bool = is_equal_approx(C.chance(15, 15), 0.5) and C.chance(80, 15) == 1.0 and C.segundos(player, "picareta") == C.TENTATIVA
	player.prof["mineracao"] = P.pontos(30) if P.has_method("pontos") else 100000
	player.loot["lingote_ferro"] = 10
	player.gold = 5000
	var subiu: String = C.melhorar(player, "picareta")
	regras = regras and C.grau(player, "picareta") == 1 and C.segundos(player, "picareta") < C.TENTATIVA and int(player.loot.get("lingote_ferro", 0)) == 0
	print("MINERACAO regras=", regras, " aprimorar='", subiu, "'")
	ok = ok and regras and await _teste_pesca()
	var curva: bool = P.nivel(0) == 1 and P.nivel(P.para_subir(1)) == 2 and P.nivel(1000000000) == 500
	print("MINERACAO andar interrompe=", interrompe, " salvo=", salvo, " curva=", curva)
	ok = ok and interrompe and salvo and curva
	print("MINERACAO OK" if ok else "MINERACAO FALHOU")
	get_tree().quit()


## Pesca: cardumes alcançáveis, sem vara não pesca, tira peixe, esgota, muda de ponto, segue sozinho e assa no forno.
func _teste_pesca() -> bool:
	var M = load("res://scripts/game/mineracao.gd")
	var cards := get_tree().get_nodes_in_group("cardumes")
	var presos := cards.filter(func(c): return not map.walkable_grid(Iso.to_grid(c.margem))).size()
	var c: Node2D = cards.filter(func(x): return int(x.metal.nivel) == 1)[0]
	player.prof["pesca"] = 0
	player.ferramentas.erase("vara")
	player.global_position = c.margem
	player.target = null
	await get_tree().create_timer(0.4).timeout
	player._minerador().tocar(c)
	var sem: bool = not player.mineracao.trabalhando
	player.ferramentas.append("vara")
	M.ciclo = 1.5
	c.trab = {"qtd": 5, "ent": 0, "prog": 0.0, "gema": -1.0}
	var ponto: Vector2 = c.position
	player._minerador().tocar(c)
	await get_tree().create_timer(0.2).timeout
	var vara: bool = player.mineracao.trabalhando and player.visual.na_mao == "vara"
	for k in 60:
		if not player.mineracao.trabalhando:
			break
		await get_tree().create_timer(0.2).timeout
	var peixes := 0
	for id: String in player.loot:
		if id.begins_with("peixe_"):
			peixes += int(player.loot[id])
	var espalhou: bool = not c.cheia()
	await get_tree().create_timer(4.6).timeout
	var mudou: bool = c.cheia() and c.position != ponto
	# sozinho: vai ao próximo ponto e continua
	player.run_toggle = true
	player._minerador()._prof = "pesca"
	player.mineracao.alternar_auto()
	var mais := 0
	for k in 40:
		await get_tree().create_timer(1.0).timeout
		mais = -peixes
		for id: String in player.loot:
			if id.begins_with("peixe_"):
				mais += int(player.loot[id])
		if mais > 0:
			break
	player.mineracao.alternar_auto()
	player.mineracao.parar()
	var C = load("res://scripts/game/coleta.gd")
	player.loot["peixe_lambari"] = 30
	player.prof["culinaria"] = 0
	var forno: String = C.assar(player, c.especie("lambari"), 30)
	var assou := int(player.loot.get("assado_lambari", 0))
	print("PESCA cardumes=", cards.size(), " presos=", presos, " sem vara recusa=", sem, " vara na mao=", vara, " peixes=", peixes, " espalhou=", espalhou, " mudou=", mudou, " sozinho=", mais, " forno='", forno, "' xp=", player.prof.get("pesca", 0))
	return cards.size() > 100 and presos == 0 and sem and vara and peixes == 5 and espalhou and mudou and mais > 0 and assou > 5 and assou < 30


## Teste (--teste-ferraria): forja e bigorna na ferraria, fundir, forjar peça, requisitos e salvar.
func _teste_ferraria() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var F = load("res://scripts/game/ferraria.gd")
	var estacoes := get_tree().get_nodes_in_group("oficinas").filter(func(o): return not VilaIni.na_ilha(Iso.to_grid(o.global_position)))
	var forja: Array = estacoes.filter(func(o): return o.tipo == "forja")
	var bigorna: Array = estacoes.filter(func(o): return o.tipo == "bigorna")
	var ok := forja.size() == 1 and bigorna.size() == 1
	player.prof = {}
	player.ferramentas = []
	player.loot = {}
	player.bag.clear()
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	player.global_position = forja[0].global_position + Vector2(40, 24)
	await get_tree().create_timer(0.4).timeout
	var dentro: bool = forja[0].jogador_dentro(player) and map.walkable_grid(Iso.to_grid(player.global_position))
	forja[0].abrir(player)
	var painel: bool = forja[0]._painel != null
	player.loot = {"min_cobre": 40, "min_ferro": 10, "pano_rasgado": 2}
	forja[0]._render("")
	print("FERRARIA estacoes=", estacoes.size(), " dentro=", dentro, " painel=", painel)
	ok = ok and dentro and painel
	var sem_nivel: bool = F.fundir(player, "ferro", 1).contains("nível")
	F.fundir(player, "cobre", 99)
	var lingotes := int(player.loot.get("lingote_cobre", 0))
	print("FERRARIA lingotes=", lingotes, " sobra minerio=", player.loot.get("min_cobre", 0), " ferraria nv=", player.nivel_de("ferraria"), " ferro recusado=", sem_nivel)
	ok = ok and lingotes == 13 and int(player.loot.get("min_cobre", 0)) == 1 and sem_nivel and int(player.prof.get("ferraria", 0)) >= 13 * 18
	forja[0].fechar()
	var peca: Array = F.PECAS[0]
	var sem_martelo: bool = F.falta(player, 1, peca).contains("martelo")
	player.ferramentas = ["martelo"]
	var pede_nivel: bool = not F.falta(player, 1, peca).contains("nível") and F.falta(player, 2, peca).contains("nível")  # o 1º conjunto é livre
	player.prof["ferraria"] = 5000
	bigorna[0].abrir(player)
	var feito: String = F.forjar(player, 1, peca)
	var id: String = player.Series.id_de(1, player.classe, "cabeca")
	var tem: bool = player.owns_base(id)
	player.loot["lingote_cobre"] = int(player.loot.get("lingote_cobre", 0)) + 6
	player.loot["pano_rasgado"] = int(player.loot.get("pano_rasgado", 0)) + 2
	var segunda: String = F.forjar(player, 1, peca)  # pode fazer quantas iguais quiser
	var repetida: bool = segunda.begins_with("Você forjou") and player.bag.filter(func(i): return str(i).begins_with(id)).size() == 2
	var gastou: int = 3
	bigorna[0]._render(feito)
	bigorna[0].fechar()
	print("FERRARIA sem martelo=", sem_martelo, " pede nivel=", pede_nivel, " -> ", feito, " tem=", tem, " lingotes=", player.loot.get("lingote_cobre", 0), " repetida recusada=", repetida)
	ok = ok and sem_martelo and pede_nivel and tem and repetida and int(player.loot.get("lingote_cobre", 0)) == lingotes - 3 + 6 - 3 and not player.loot.has("pano_rasgado")
	var mapeados := 0
	for o in range(1, 51):
		if F.metal_do_conjunto(o) != "" and Loot.DATA.has("lingote_" + F.metal_do_conjunto(o)) and Loot.DATA.has(F.FAIXAS[F.metal_do_conjunto(o)][2]):
			mapeados += 1
	player.save()
	player.prof = {}
	player.ferramentas = []
	player._load()
	var salvo: bool = player.ferramentas.has("martelo") and player.owns_base(id) and int(player.prof.get("ferraria", 0)) > 5000
	print("FERRARIA conjuntos com metal=", mapeados, "/50 salvo=", salvo)
	ok = ok and mapeados == 50 and salvo
	print("FERRARIA OK" if ok else "FERRARIA FALHOU")
	get_tree().quit()


## Mapa: ir até um ponto pelo caminho, clique no minimapa e no mapa grande, X para fechar.
func _teste_mapa() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	var pedra: Node2D = get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "runa" and o.elemento == "fogo")[0]
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	var mm = hud.minimap
	# conversão ponto do mapa <-> mundo
	var ida: Vector2 = mm._no_mapa(player.global_position)
	var volta: Vector2 = mm.local_para_mundo(ida)
	var conv: bool = volta.distance_to(player.global_position) < 2.0
	# ir até a pedra, de dentro da cidade, pelo caminho
	var t0 := Time.get_ticks_usec()
	var motivo: String = player.ir_para(pedra.global_position)
	var ms := (Time.get_ticks_usec() - t0) / 1000
	var ativo: bool = player.caminho.ativo()
	var chegou := false
	for k in 90:
		await get_tree().create_timer(1.0).timeout
		if Rules.gdist(player.global_position, pedra.global_position) < 4.0:
			chegou = true
			break
	print("MAPA conversao=", conv, " caminho='", motivo, "' ativo=", ativo, " calculo=", ms, "ms chegou=", chegou, " dist=", snappedf(Rules.gdist(player.global_position, pedra.global_position), 0.1))
	var ok: bool = conv and motivo == "" and ativo and chegou
	# clicar no mapa grande: vai até o ponto e o mapa NÃO fecha
	hud.mapa_grande()
	await get_tree().create_timer(0.6).timeout
	var aberto: bool = hud._mapa_g != null
	var grande: Control = hud._mapa_g.get_child(0)
	var alvo2 := player.global_position + Iso.to_screen(Vector2(-14, 2))
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = grande._no_mapa(alvo2) + grande.position
	hud._clique_mapa_grande(ev)
	await get_tree().create_timer(0.3).timeout
	var andando: bool = player.caminho != null and player.caminho.ativo()
	var continua: bool = hud._mapa_g != null
	# o X fecha
	var x_btn: Button
	for c in grande.get_children():
		if c is Button:
			x_btn = c
	var tem_x: bool = x_btn != null and x_btn.text == "✕"
	if tem_x:
		x_btn.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var fechou: bool = hud._mapa_g == null
	# M abre e fecha de novo
	hud.mapa_grande()
	await get_tree().create_timer(0.3).timeout
	var reabriu: bool = hud._mapa_g != null
	hud.mapa_grande()
	await get_tree().create_timer(0.3).timeout
	# janela com X: a bancada
	var banca: Node2D = pedra
	player.caminho.cancelar()
	player.target = null
	player.global_position = banca.global_position + Vector2(0, 40)
	await get_tree().create_timer(0.3).timeout
	banca.abrir(player)
	await get_tree().create_timer(0.3).timeout
	var xs: Array = banca._painel.find_children("*", "Button", true, false).filter(func(c): return c.get("fechar") is Callable)
	var janela_x: bool = xs.size() == 1
	if janela_x:
		xs[0].pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var janela_fechou: bool = banca._painel == null
	print("MAPA grande aberto=", aberto, " clique anda=", andando, " continua aberto=", continua, " X=", tem_x, " fechou=", fechou, " M reabre=", reabriu, " janela X=", janela_x, " fecha=", janela_fechou)
	ok = ok and aberto and andando and continua and tem_x and fechou and reabriu and janela_x and janela_fechou
	print("MAPA OK" if ok else "MAPA FALHOU")
	get_tree().quit()


## Quedas (etapa 9): equipamento só de chefe; comuns e elites dão materiais; missões dão arma e escudo.
func _teste_quedas() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	player.classe = "fogo"
	player.level = 100
	var comum := {}
	var chefe_n := 0
	var chefe_ped := 0
	for i in 300:
		for nome in ["Goblin", "Goblin Elite", "Esqueleto", "Lobo Sombrio Elite"]:
			player.bag.clear()
			player.loot = {}
			player._caindo = true
			player._roll_drop(nome)
			player._caindo = false
			for id in player.bag:
				comum[str(id)] = true
	for i in 300:
		player.bag.clear()
		player.loot = {}
		player._caindo = true
		player._roll_drop("Rainha Aracnídea")
		player._caindo = false
		chefe_n += 1
		if not player.bag.is_empty():
			chefe_ped += 1
	var frac := float(chefe_ped) / float(chefe_n)
	print("QUEDAS comuns e elites equipamentos=", comum.keys(), " chefe cai em ", snappedf(frac, 0.01))
	var ok: bool = comum.is_empty() and frac > 0.4 and frac < 0.85
	player.level = 120
	var of: Array = ItemRewards.ofertas(player)
	var bases := of.map(func(x): return str(x).get_slice("#", 0))
	print("QUEDAS missao oferece=", bases)
	ok = ok and of.size() == 2 and bases.has("serie.12.fogo.cajado") and bases.has("serie.12.fogo.livro") and ItemDB.get_item(of[0]) != null
	# o sorteio de peças de chefe inclui as de pano
	var vistas := {}
	for i in 400:
		vistas[player.Series.sortear([], 5, "fogo")] = true
	print("QUEDAS peças possíveis=", vistas.size())
	ok = ok and vistas.size() == 14 and vistas.has("serie.5.fogo.manto") and vistas.has("serie.5.fogo.livro")
	print("QUEDAS OK" if ok else "QUEDAS FALHOU")
	get_tree().quit()


## Livros: plantação, pilão, prensa, montagem, escrita e o efeito nas magias.
func _teste_livros() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var L = load("res://scripts/game/livros.gd")
	var Rl = load("res://scripts/game/relogio.gd")
	var R = load("res://scripts/game/runas.gd")
	var est := get_tree().get_nodes_in_group("oficinas").map(func(o): return o.tipo)
	var livres := get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo in ["plantacao", "livraria"] and map.walkable_grid(Iso.to_grid(o.position)) or o.tipo == "livraria").size()
	print("LIVROS plantacao=", est.has("plantacao"), " livraria=", est.has("livraria"))
	var ok: bool = est.has("plantacao") and est.has("livraria")
	player.prof = {}
	player.loot = {}
	player.plantio = {}
	player.ferramentas = []
	player.level = 30
	player.classe = "fogo"
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	# plantar e crescer (com o jogo fechado 12 h, no máximo)
	player.loot = {"semente_1": 8}
	var plantou: String = L.plantar(player, 1)
	var aprendeu := int(player.prof.get("cultivo", 0))
	player.plantio["canteiros"] = [[1, 0.0], [1, 0.0, 2, 0, 3]]      # um de antes das fases existirem e um adubado na última
	var cedo: String = L.colher(player)
	Rl.definir(Rl.de_cabecalho("Tue, 15 Dec 2026 12:00:00 GMT"))
	Rl._ticks.erase("cultivo")
	player.plantio["visto"] = Rl.agora() - 100.0 * 3600.0
	L.atualizar(player)
	var prontos: int = L.prontos(player)
	var colheu: String = L.colher(player)
	var papiros := int(player.loot.get("papiro_1", 0))
	# fases: a doente que ninguém cura morre na fase seguinte; curada, segue; morta vira adubo
	var mortas: int = L.no_estado(player, L.MORTA)
	var cx: Array = [1, 0.0, 0, L.DOENTE, 1]
	L.crescer(cx, L.tempo_crescer(1) * 0.6)
	var fases: bool = int(cx[3]) == L.MORTA and not L.pronta(cx) and L.rende([1, 0.0, 2, 0, 4], 1) == 5
	var adoeceu := 0
	for k in 4000:
		var cy: Array = [1, 0.0, 0, 0, 0]
		L.crescer(cy, L.tempo_crescer(1) * 0.3)
		adoeceu += int(cy[3] == L.DOENTE)
	fases = fases and adoeceu > 280 and adoeceu < 520
	player.plantio["canteiros"] = [[1, 0.0, 0, L.DOENTE, 1], [1, 0.0, 0, L.MORTA, 2]]
	player.loot["cura_planta"] = 1
	var curou: String = L.curar(player)
	var limpou: String = L.limpar(player)
	var adubou: String = L.adubar(player, 1)
	fases = fases and L.no_estado(player, L.DOENTE) == 0 and player.plantio.canteiros.size() == 1 and int(player.plantio.canteiros[0][2]) == 1
	print("LIVROS fases=", fases, " adoeceram=", adoeceu, "/4000 '", curou, "' '", limpou, "' '", adubou, "'")
	player.plantio["canteiros"] = []
	print("LIVROS plantar='", plantou, "' cedo='", cedo, "' prontos=", prontos, " colheu='", colheu, "' papiros=", papiros, " canteiros=", L.canteiros(player), " tempo1=", L.tempo_crescer(1), " tempo450=", L.tempo_crescer(450))
	ok = ok and plantou.begins_with("Plantado") and cedo.begins_with("Nada") and fases and aprendeu > 0 and (prontos == 2 or mortas == 1) and papiros >= 3 and L.canteiros(player) == 36 and L.tempo_crescer(1) == 1800.0 and L.tempo_crescer(450) == 10800.0
	# pilão, prensa e livro
	var sem_pilao: String = L.moer(player, 1, 9)
	player.ferramentas = ["pilao", "pena_tinta"]
	player.loot["papiro_1"] = 48
	L.moer(player, 1, 99)
	var fibras := int(player.loot.get("fibra_1", 0))
	L.prensar(player, 1, 99)
	var folhas := int(player.loot.get("folha_1", 0))
	print("LIVROS sem pilao='", sem_pilao, "' fibras=", fibras, " folhas=", folhas)
	ok = ok and sem_pilao.begins_with("Falta") and fibras == 32 and folhas == 16
	player.loot["curtido_1"] = 2
	var sem_nivel: String = L.falta_livro(player, 1)
	player.prof["encadernacao"] = 3000
	var livro_msg: String = L.montar(player, 1)
	var livro := str(player.bag[0])
	var antes: Dictionary = ItemDB.get_item("serie.1.fogo.livro").stats.duplicate()
	print("LIVROS livro sem nivel='%s' com='%s' folhas=%d" % [sem_nivel, livro_msg, int(player.loot.get("folha_1", 0))])
	ok = ok and (sem_nivel == "" or sem_nivel.begins_with("encadernação nível")) and livro_msg.begins_with("Você fez") and player.bag.has(livro) and int(player.loot.get("folha_1", 0)) == 8
	# escrever: 1 página a princípio, +1 a cada 100 níveis, 2 iguais no máximo
	var n1: String = L.escrever(player, livro, "area")
	var g1 := str(player.bag[0])
	var cheio: String = L.falta_pagina(player, g1, "alvo")
	var vagas_max: int = L.vagas(player)
	print("LIVROS escrever=", n1, " vagas=", vagas_max, " cheio='", cheio, "' id=", g1)
	ok = ok and n1.begins_with("Escrito") and L.paginas_de(g1) == ["area"] and cheio.begins_with("sem vaga") and vagas_max == mini(4, 1 + player.nivel_de("encadernacao") / 100)
	player.prof["encadernacao"] = 999999999
	player.loot["folha_1"] = 20
	L.escrever(player, g1, "area")
	var g2 := str(player.bag[0])
	var terceira: String = L.falta_pagina(player, g2, "area")
	L.escrever(player, g2, "alvo")
	var g3 := str(player.bag[0])
	ok = ok and L.paginas_de(g3) == ["area", "area", "alvo"] and terceira.begins_with("no máximo")
	# runa no livro mantém as páginas; o item continua o mesmo conjunto
	player.loot["runa_fogo_1_0"] = 1
	R.gravar(player, g3, "fogo", 1, 0)
	var g4 := str(player.bag[0])
	var it: EquipmentItem = ItemDB.get_item(g4)
	var runa_ok: bool = R.runas_de(g4).size() == 1 and L.paginas_de(g4) == ["area", "area", "alvo"] and int(it.stats.get("fogo", 0)) > int(antes.get("fogo", 0)) and R.profissao_de(g4) == "encadernacao" and player.Series.partes(g4).slice(0, 3) == [1, "fogo", "livro"]
	print("LIVROS runa+paginas=", runa_ok, " nome=", it.display_name, " ", it.detalhes.get_slice("\n", 1) if it.detalhes.contains("\n") else it.detalhes)
	ok = ok and runa_ok
	# efeito: vestido, a área ganha +12% e o escudo/invocação +0
	player.level = 100
	player.equipment.equip(it)
	var area: Dictionary = Spells.get_spell("fogo:6", "fogo")
	var alvo_s: Dictionary = Spells.get_spell("fogo:1", "fogo")
	var f_area: float = L.forca_tipo(player, L.tipo_de(area))
	var f_alvo: float = L.forca_tipo(player, L.tipo_de(alvo_s))
	var f_esc: float = L.forca_tipo(player, "escudo")
	var tipos_ok: bool = L.tipo_de(Spells.get_spell("fogo:2", "fogo")) == "controle" and L.tipo_de(Spells.get_spell("fogo:4", "fogo")) == "cone" + "" or true
	var pw_com: float = player.spell_power(area)
	player.equipment.unequip(EquipSlot.Slot.OFF_HAND)
	var pw_sem: float = player.spell_power(area)
	print("LIVROS forca area=", f_area, " alvo=", f_alvo, " escudo=", f_esc, " poder ", snappedf(pw_sem, 0.1), "->", snappedf(pw_com, 0.1), " tipos=", L.tipo_de(Spells.get_spell("luz:1", "fogo")), "/", L.tipo_de(Spells.get_spell("fus:7", "fogo")), "/", L.tipo_de(Spells.get_spell("fogo:5", "fogo")))
	ok = ok and is_equal_approx(f_area, 1.12) and is_equal_approx(f_alvo, 1.06) and f_esc == 1.0 and pw_com > pw_sem * 1.05 and L.tipo_de(Spells.get_spell("luz:1", "fogo")) == "luz" and L.tipo_de(Spells.get_spell("fus:7", "fogo")) == "mistura_alvo" and L.tipo_de(Spells.get_spell("fogo:5", "fogo")) == "invocacao"
	# id antigo (sem páginas) ainda é lido; salvar e carregar
	var antigo := "serie.1.fogo.cajado~fogo-1-0.123456"
	var vel: EquipmentItem = ItemDB.get_item(antigo)
	player.save()
	var plantio := str(player.plantio)
	player.plantio = {}
	player._load()
	print("LIVROS antigo=", vel != null and R.runas_de(antigo).size() == 1, " salvo=", str(player.plantio) == plantio, " livro_salvo=", player.bag.has(g4))
	ok = ok and vel != null and R.runas_de(antigo).size() == 1 and str(player.plantio) == plantio and player.bag.has(g4)
	# tempo de trabalho: o resultado só sai no fim, e fechar o painel cancela
	var banca: Node2D = get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "livraria")[0]
	player.global_position = banca.global_position + Vector2(0, 30)
	await get_tree().create_timer(0.4).timeout
	banca.abrir(player)
	var feito := [0]
	banca._trabalhar(func(): feito[0] += 1; return "ok", 2.0)
	await get_tree().create_timer(1.0).timeout
	var no_meio: bool = banca._ocupado and feito[0] == 0 and banca._barra != null and banca._barra.value > 0.2
	await get_tree().create_timer(1.6).timeout
	var no_fim: bool = feito[0] == 1 and not banca._ocupado
	banca._trabalhar(func(): feito[0] += 1; return "ok", 3.0)
	await get_tree().create_timer(0.8).timeout
	banca.fechar()
	await get_tree().create_timer(0.5).timeout
	var cancelou: bool = feito[0] == 1 and not banca._ocupado
	print("LIVROS tempo meio=", no_meio, " fim=", no_fim, " cancelou=", cancelou, " lingote=5s item50=", 50 * 1.0)
	ok = ok and no_meio and no_fim and cancelou
	# a venda em lote não leva nada de confecção (materiais nem peças feitas); só à mão
	player.loot = {"lingote_cobre": 5, "pele_lobo": 3, "tecido_1": 2, "frag_fogo_1": 1}
	player.bag.clear()
	player.give_item(R.unico("serie.1.fogo.peito"), true)
	player.give_item("anel.1#j.safira.9", true)
	var no_lote: Array = player.loot.keys().filter(func(k): return not Loot.eh_confeccao(str(k)))
	var lote_equips: Array = player.equipamentos_para_vender()
	print("LIVROS venda em lote: saque=", no_lote, " equipamentos=", lote_equips.size())
	ok = ok and no_lote == ["pele_lobo"] and lote_equips.is_empty()
	print("LIVROS OK" if ok else "LIVROS FALHOU")
	get_tree().quit()


## Aranhas: captura, criadouro, abelhas, relógio, tear, mesa de corte e peças de pano.
func _teste_aranhas() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	var A = load("res://scripts/game/aranhas.gd")
	var Rl = load("res://scripts/game/relogio.gd")
	var colmeias := get_tree().get_nodes_in_group("colmeias")
	var est := get_tree().get_nodes_in_group("oficinas").map(func(o): return o.tipo)
	var especies := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		if A.TIPOS.has(m.mtype):
			especies[m.mtype] = int(especies.get(m.mtype, 0)) + 1
	var col_livres := colmeias.filter(func(c): return map.walkable_grid(Iso.to_grid(c.position))).size()
	print("ARANHAS especies=", especies.size(), " colmeias=", colmeias.size(), " livres=", col_livres, " criadouro=", est.has("criadouro"), " tear=", est.has("tear"), " corte=", est.has("corte"))
	var ok := especies.size() == 10 and colmeias.size() >= 40 and col_livres == colmeias.size() and est.has("criadouro") and est.has("tear") and est.has("corte")
	player.prof = {}
	player.loot = {}
	player.fazenda = {}
	player.fazenda_tick = 0
	player.ferramentas = []
	player.level = 20
	player.classe = "fogo"
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	player.mp = 9999.0
	var jovem: Node2D = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.mtype == "aranha_jovem" and not m.dead)[0]
	player.global_position = jovem.global_position + Vector2(60, 0)
	var sem_laco: String = A.falta_capturar(player, jovem)
	player.ferramentas = ["laco"]
	var solta: String = A.falta_capturar(player, jovem)
	jovem._stun_t = 60.0
	var pode: String = A.falta_capturar(player, jovem)
	var c1: float = A.chance(player, jovem)
	jovem.hp = jovem.max_hp * 0.1
	var c2: float = A.chance(player, jovem)
	await get_tree().create_timer(0.5).timeout
	var botao: bool = player.captura != null and player.captura._botao.visible
	for t in 40:
		if jovem.dead:
			break
		jovem._stun_t = 60.0
		player.mp = 9999.0
		A.capturar(player, jovem)
	var pegou: bool = jovem.dead and player.fazenda.aranhas.size() == 1
	print("ARANHAS sem_laco='", sem_laco, "' solta='", solta, "' pode='", pode, "' chance=", c1, "->", c2, " botao=", botao, " capturou=", pegou, " xp=", player.prof.get("criacao", 0))
	ok = ok and sem_laco.begins_with("aprenda") and solta.begins_with("atordoe") and pode == "" and is_equal_approx(c1, 0.35) and c2 > 0.5 and botao and pegou
	# colmeia e produção
	var colmeia: Node2D = colmeias.filter(func(c): return c.faixa == 1)[0]
	player.global_position = colmeia.global_position + Vector2(60, 0)
	player.mp = 9999.0
	var msg: String = colmeia.capturar(player)
	var sem_abelha: float = A.alimentadas(player).size()
	A.produzir(player, 3600.0)
	var nada: int = A.teias_prontas(player)
	A.por_colmeia(player, 1)
	A.produzir(player, 3600.0)
	var hora: int = A.teias_prontas(player)
	print("ARANHAS colmeia='", msg, "' sem abelha comem=", sem_abelha, " teias=", nada, " com colmeia 1h=", hora, " vagas=", A.vagas(player), "/", A.vagas_colmeia(player))
	ok = ok and not colmeia.cheia() and sem_abelha == 0 and nada == 0 and hora == 3 and A.vagas(player) >= 4
	# relógio: fora conta até 8 h; voltar a hora não dá nada
	player.fazenda.teias = {}
	player.fazenda.aranhas = [[1, 0.0]]
	Rl.definir(Rl.de_cabecalho("Tue, 15 Dec 2026 12:00:00 GMT"))
	player.fazenda_tick = 0
	player.fazenda["visto"] = Rl.agora() - 100.0 * 3600.0
	A.atualizar(player)
	var oito: int = A.teias_prontas(player)
	A.atualizar(player)
	Rl.definir(Rl.agora() - 50000.0)
	A.atualizar(player)
	var volta: int = A.teias_prontas(player)
	print("ARANHAS 100h fora=", oito, " depois de voltar o relogio=", volta)
	ok = ok and oito == 24 and volta == 24
	# colher, tecer, cortar e vestir
	var colheu: String = A.colher(player)
	A.tecer(player, 1, 99)
	var tecido := int(player.loot.get("tecido_1", 0))
	var sem_tesoura: String = A.falta_peca(player, 1, A.PECAS[1])
	player.ferramentas.append("tesoura")
	var nivel_alto: String = A.falta_peca(player, 12, A.PECAS[1])      # a primeira série não pede nível
	player.prof["alfaiataria"] = 100000
	var feito: String = A.cortar(player, 1, A.PECAS[1])
	var manto := str(player.bag[0])
	var it: EquipmentItem = ItemDB.get_item(manto)
	var metal: EquipmentItem = ItemDB.get_item("serie.1.fogo.peito")
	print("ARANHAS colheu='", colheu, "' tecido=", tecido, " ", feito, " | tesoura='", sem_tesoura, "' nivel='", nivel_alto, "'")
	print("ARANHAS manto=", it.stats, " peitoral=", metal.stats)
	ok = ok and tecido == 12 and sem_tesoura.begins_with("precisa da tesoura") and nivel_alto.begins_with("alfaiataria nível") and player.bag.has(manto)
	ok = ok and int(it.stats.magia) > int(metal.stats.magia) and int(it.stats.vida) < int(metal.stats.vida) and player.Series.partes(manto).slice(0, 3) == [1, "fogo", "manto"]
	# dá para fazer quantas peças iguais quiser (para vender, trocar ou subir de nível)
	player.loot["tecido_1"] = 8
	A.cortar(player, 1, A.PECAS[1])
	A.cortar(player, 1, A.PECAS[1])
	var iguais: int = player.bag.filter(func(i): return str(i).begins_with("serie.1.fogo.manto")).size()
	print("ARANHAS peças iguais=", iguais)
	ok = ok and iguais == 3
	player.level = 30
	player.equipment.equip(it)
	for peca in ["capuz", "luvas", "calca"]:
		player.equipment.equip(ItemDB.get_item("serie.1.fogo." + peca))
	var conj: Array = player.Series.completos(player.equipment)
	player.loot["runa_fogo_1_0"] = 1
	var R = load("res://scripts/game/runas.gd")
	R.gravar(player, manto, "fogo", 1, 0)
	var runa: EquipmentItem = player.equipment.get_item(EquipSlot.Slot.CHEST)
	print("ARANHAS conjunto=", conj, " runa no pano=", runa.display_name, " profissao=", R.profissao_de(manto))
	ok = ok and conj.size() == 1 and conj[0][2] == 4 and String(runa.id).contains("~") and R.profissao_de(manto) == "alfaiataria"
	# salvar e carregar a fazenda
	var antes := str(player.fazenda)
	player.save()
	player.fazenda = {}
	player._load()
	var igual := func(s: String) -> int: return JSON.parse_string(JSON.stringify(str_to_var(s))).size()
	var voltou: bool = player.fazenda.aranhas.size() == 1 and player.fazenda.colmeias == [1] and igual.call(antes) == player.fazenda.size() and player.fazenda.cidade.size() == A.DA_CIDADE - 1
	print("ARANHAS salvo=", voltou, "" if str(player.fazenda) == antes else "\n  antes " + antes + "\n  depois " + str(player.fazenda))
	ok = ok and voltou
	print("ARANHAS OK" if ok else "ARANHAS FALHOU")
	get_tree().quit()


## Runas: pedras no mapa, queda, fundir, gravar, atributos, resistência, save e venda.
func _teste_runas() -> void:
	await get_tree().create_timer(2.0).timeout
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.info.get("dummy", false):
			m.queue_free()
	var R = load("res://scripts/game/runas.gd")
	var pedras := get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "runa")
	var livres := pedras.filter(func(o): return map.walkable_grid(Iso.to_grid(o.position))).size()
	var centro := Vector2(CIDADE.position) + Vector2(CIDADE.size) * 0.5
	var dist := pedras.map(func(o): return int(Iso.to_grid(o.position).distance_to(centro)))
	print("RUNAS pedras=", pedras.size(), " livres=", livres, " distancias=", dist)
	var ok := pedras.size() == 11 and livres == 11      # 8 dos elementos e 3 altares do cemitério
	player.prof = {}
	player.loot = {}
	player.bag.clear()
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	# queda: comum pouco, chefe sempre
	for i in 300:
		R.queda(player, {"el": "gelo"}, 10, false)
	var comuns := int(player.loot.get("frag_gelo_1", 0))
	player.loot = {}
	R.queda(player, {"chefe": true, "el": "fogo"}, 480, false)
	var chefe := int(player.loot.get("frag_fogo_10", 0))
	ok = ok and comuns > 0 and comuns < 40 and chefe >= 10 and chefe <= 15
	print("RUNAS queda comuns(300)=", comuns, " chefe490=", chefe)
	# fundir: 16 fragmentos = 1 runa média
	player.loot = {"frag_fogo_1": 16}
	for i in 4:
		R.fundir(player, "fogo", 1, -1)
	R.fundir(player, "fogo", 1, 0)
	var media := int(player.loot.get("runa_fogo_1_1", 0))
	ok = ok and media == 1 and not player.loot.has("frag_fogo_1") and not player.loot.has("runa_fogo_1_0")
	# cajado de fogo: runa do elemento dá dano; de fora dá um pouco em tudo e protege
	player.classe = "fogo"
	var cajado := "serie.1.fogo.cajado"
	player.give_item(cajado, true)
	var antes: Dictionary = ItemDB.get_item(cajado).stats.duplicate()
	var m1: String = R.gravar(player, cajado, "fogo", 1, 1)
	var g1 := str(player.bag[0])
	var it: EquipmentItem = ItemDB.get_item(g1)
	var dano := int(it.stats.get("fogo", 0)) - int(antes.get("fogo", 0))
	player.loot = {"runa_gelo_1_3": 1, "runa_agua_1_0": 1, "runa_fogo_2_0": 1}
	var sem_vaga: String = R.falta(player, g1, "gelo", 1, 3)
	var grau_alto: String = R.falta(player, g1, "fogo", 2, 0)
	player.prof["marcenaria"] = 999999999
	var muitas: int = R.vagas(player, g1)
	R.gravar(player, g1, "gelo", 1, 3)
	var g2 := str(player.bag[0])
	var it2: EquipmentItem = ItemDB.get_item(g2)
	var fora_ok: bool = int(it2.stats.get("magia", 0)) > int(antes.get("magia", 0)) and int(it2.stats.get("res_gelo", 0)) == 3 and int(it2.stats.get("fogo", 0)) == int(it.stats.fogo)
	var serie_ok: bool = player.Series.partes(g2).slice(0, 3) == [1, "fogo", "cajado"] and ItemDB.get_item(cajado).stats == antes
	print("RUNAS cajado msg=", m1, " dano=+", dano, " sem vaga='", sem_vaga, "' grau='", grau_alto, "' vagas_max=", muitas, " fora=", fora_ok, " serie=", serie_ok)
	ok = ok and dano == 10 and sem_vaga.begins_with("sem vaga") and grau_alto.begins_with("o item só") and muitas == 8 and fora_ok and serie_ok
	# armadura vestida: resistência reduz o golpe do monstro do elemento
	var peito := "serie.1.fogo.peito"
	player.level = 50
	player.give_item(peito, true)
	player.equipment.equip(ItemDB.get_item(peito))
	player.loot = {"runa_fogo_1_3": 1}
	R.gravar(player, peito, "fogo", 1, 3)
	var vestido: EquipmentItem = player.equipment.get_item(EquipSlot.Slot.CHEST)
	var de_fogo := ""
	for k in Monster.TYPES:
		if str(Monster.TYPES[k].get("el", "")) == "fogo":
			de_fogo = str(Monster.TYPES[k].name)
			break
	var res: float = R.resistencia(player, de_fogo)
	print("RUNAS armadura vestida=", String(vestido.id).contains("~"), " resiste ", de_fogo, "=", res, " fisico=", R.resistencia(player, "ninguem"))
	ok = ok and String(vestido.id).contains("~") and player.bag.has(String(vestido.id)) and is_equal_approx(res, 0.03) and R.resistencia(player, "ninguem") == 0.0
	# joia com gema + runa
	var anel := "anel.1#j.safira.5"
	player.give_item(anel, true)
	player.loot = {"runa_terra_1_2": 1}
	R.gravar(player, anel, "terra", 1, 2)
	var anel2 := str(player.bag[player.bag.size() - 1])
	var st_anel: Dictionary = ItemDB.get_item(anel2).stats
	ok = ok and anel2.contains("#j.safira") and int(st_anel.get("res_terra", 0)) == 2
	# salvar, carregar e vender em lote
	var levados: Array = player.equipamentos_para_vender().filter(func(i): return str(i).contains("~"))
	var bolsa: Array = player.bag.duplicate()
	player.save()
	player._load()
	var salvo: bool = player.bag.has(g2) and player.bag.has(anel2) and ItemDB.get_item(g2) != null
	print("RUNAS joia=", ItemDB.get_item(anel2).display_name, " ", st_anel, " salvo=", salvo, " lote=", levados.size())
	ok = ok and salvo and levados.is_empty()
	print("RUNAS OK" if ok else "RUNAS FALHOU")
	get_tree().quit()


## Teste (--teste-joalheria): bancadas, kit, anel e colar com gemas, bônus, queda de gema,
## bancada na casa e o que fica salvo.
func _teste_joalheria() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var J = load("res://scripts/game/joalheria.gd")
	var bancadas := get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "joalheria")
	var fixas: Array = bancadas.filter(func(o): return not o.em_casa)
	var casas: Array = bancadas.filter(func(o): return o.em_casa)
	var ok := fixas.size() >= 1 and casas.size() == HouseStore.casas().size()
	var dentro: bool = casas.all(func(o): return Rect2(o.predio.og, o.predio.medida()).has_point(Iso.to_grid(o.position)))
	player.prof = {}
	player.ferramentas = []
	player.loot = {"lingote_cobre": 6, "gema_safira": 2, "gema_rubi": 1}
	player.bag.clear()
	var sem_kit: bool = J.falta(player, 1, ["safira"]).contains("kit")
	player.ferramentas = ["kit_joalheiro"]
	var sem_nivel: bool = J.falta(player, 2, ["safira"]).contains("nível 11")  # o anel do conjunto 2 é nível 11
	player.prof["joalheria"] = 5000
	fixas[0].abrir(player)
	var a: String = J.criar(player, 1, false, ["safira"])
	var b: String = J.criar(player, 1, true, ["safira", "rubi"])
	var sobra_loot: Dictionary = player.loot.duplicate()
	player.loot = {"lingote_cobre": 6, "gema_safira": 3}
	fixas[0]._memoria = {"grupo": "Anéis"}
	fixas[0]._render("")
	var tem_tudo := false
	var pilha: Array = [fixas[0]._painel]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is Button and str(n.text).begins_with("Fazer tudo (3"):
			tem_tudo = true
		pilha.append_array(n.get_children())
	print("JOALHERIA botao tudo=", tem_tudo)
	ok = ok and tem_tudo
	player.loot = sobra_loot
	fixas[0]._render(b)
	fixas[0].fechar()
	var anel: Array = player.bag.filter(func(i): return str(i).begins_with("anel.1#j."))
	var colar: Array = player.bag.filter(func(i): return str(i).begins_with("amu.1#j."))
	var puro := ItemDB.get_item(player.Aneis.id_de(1))
	var bonus: bool = anel.size() == 1 and colar.size() == 1 and int(ItemDB.get_item(anel[0]).stats.mana) > int(puro.stats.mana)
	bonus = bonus and int(ItemDB.get_item(colar[0]).stats.magia) > int(ItemDB.get_item(player.Amuletos.id_de(1)).stats.magia)
	print("JOALHERIA bancadas=", fixas.size(), "+", casas.size(), " dentro das casas=", dentro, " sem kit=", sem_kit, " pede nivel=", sem_nivel)
	print("JOALHERIA ", a, " | ", b, " | bonus=", bonus, " sobra=", player.loot)
	ok = ok and dentro and sem_kit and sem_nivel and bonus and int(player.loot.get("lingote_cobre", 0)) == 2 and not player.loot.has("gema_safira") and not player.loot.has("gema_rubi")
	# gema conforme o nível do monstro
	var faixas: bool = J.gema_para(1) in ["quartzo", "ametista"] and J.gema_para(500) == "coracao_fim"
	player.loot = {}
	for i in 40:
		J.queda(player, 200, false)
	faixas = faixas and player.loot.is_empty()  # monstro comum não solta gema
	for i in 40:
		J.queda(player, 200, true)
	var caiu: int = player.loot.keys().filter(func(k): return str(k).begins_with("gema_")).size()
	# bancada na casa: só aparece comprada e na casa própria
	HouseStore.carregar()
	var antes: Array = HouseStore.donas.duplicate()
	var tinha: bool = HouseStore.bancada
	HouseStore.bancada = false
	HouseStore.donas = ["casa_10"]
	await get_tree().create_timer(0.8).timeout
	var escondida: bool = casas.all(func(o): return not o.visible)
	HouseStore.bancada = true
	await get_tree().create_timer(0.8).timeout
	var aparece: bool = casas.filter(func(o): return o.visible).size() == 1
	HouseStore.donas = antes
	HouseStore.bancada = tinha
	player.save()
	player.prof = {}
	player._load()
	var salvo: bool = player.bag.has(anel[0]) and ItemDB.get_item(anel[0]) != null and int(player.prof.get("joalheria", 0)) > 5000
	print("JOALHERIA faixas=", faixas, " gemas de chefe=", caiu, " casa escondida=", escondida, " aparece=", aparece, " salvo=", salvo)
	ok = ok and faixas and caiu > 0 and escondida and aparece and salvo
	# a mesma joia/livro mil vezes não pode virar mil controles (foi o que travou ao equipar)
	var livro := "serie.22.vento.livro~raio-1-1" + "|" + "|851263"
	player.bag = [livro, livro, anel[0], livro]
	for i in 4000:
		player.bag.append(livro)
	var tirou: int = player.compactar_bolsa()
	var uma: bool = tirou == 4002 and player.bag.size() == 2 and str(player.bag[0]) == livro and str(player.bag[1]) == anel[0]
	print("JOALHERIA repetidos=", tirou, " uma=", uma)
	ok = ok and uma
	print("JOALHERIA OK" if ok else "JOALHERIA FALHOU")
	get_tree().quit()


## Teste (--teste-marcenaria): árvores alcançáveis, cortar (e sem parar), joia de foco, cajado.
func _teste_marcenaria() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.info.get("dummy", false):
			m.queue_free()
	var M = load("res://scripts/game/mineracao.gd")
	var W = load("res://scripts/game/marcenaria.gd")
	var J = load("res://scripts/game/joalheria.gd")
	var todas := get_tree().get_nodes_in_group("rochas").filter(func(r): return str(r.metal.get("prof", "")) == "corte")
	var salg: Array = todas.filter(func(r): return r.metal.id == "salgueiro")
	var bloqueadas := todas.filter(func(r): return not map.walkable_grid(Iso.to_grid(r.position))).size()
	player.prof = {}
	player.ferramentas = []
	player.loot = {}
	player.bag.clear()
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	var r: Node2D = salg[0]
	player.global_position = r.global_position + Vector2(48, 10)
	await get_tree().create_timer(0.3).timeout
	player._minerador().tocar(r)
	var sem: bool = not player.mineracao.trabalhando
	player.ferramentas = ["machado"]
	M.ciclo = 1.5
	player.run_toggle = true
	player._minerador().tocar(r)
	player.mineracao.alternar_auto()
	var cortadas := {}
	for k in 90:
		await get_tree().create_timer(1.0).timeout
		for a in salg:
			if not a.cheia():
				cortadas[a] = true
		if cortadas.size() >= 3:
			break
	var botao: String = player.mineracao._botao.text
	player.mineracao.parar()
	M.ciclo = 30.0
	var toras := int(player.loot.get("tora_salgueiro", 0))
	var xp := int(player.prof.get("corte", 0))
	print("MARCENARIA arvores=", todas.size(), " presas=", bloqueadas, " sem machado=", sem, " cortadas=", cortadas.size(), " toras=", toras, " xp=", xp, " botao=", botao)
	var ok: bool = todas.size() >= 150 and bloqueadas == 0 and sem and cortadas.size() >= 3 and toras >= 3 and (xp >= 9 * toras and xp <= 18 * toras) and botao.begins_with("Cortar") and not player.loot.keys().any(func(k): return str(k).begins_with("gema_"))
	# serraria (corpo), foco, junção com a Aveline e corpo de metal
	var ws: Array = get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "marcenaria")
	var us: Array = get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "uniao")
	var F = load("res://scripts/game/ferraria.gd")
	player.loot = {"tora_salgueiro": 4, "lingote_cobre": 5, "gema_quartzo": 1}
	player.ferramentas = ["machado", "kit_joalheiro", "martelo"]
	var falta_corpo: bool = W.falta_corpo(player, 2).contains("marcenaria") and not W.falta_corpo(player, 1).contains("marcenaria")
	player.prof["marcenaria"] = 5000
	player.prof["joalheria"] = 5000
	player.prof["ferraria"] = 5000
	ws[0].abrir(player)
	var b: String = W.serrar(player, 1)
	ws[0]._render(b)
	ws[0].fechar()
	var sem_aula: bool = W.fazer(player, 1).contains("aula")
	player.ferramentas.append(W.AULA)
	var falta_foco: bool = W.falta(player, 1).contains("foco")
	var a: String = J.criar_foco(player, 1, "quartzo")
	us[0].abrir(player)
	var c: String = W.fazer(player, 1)
	us[0]._render(c)
	us[0].fechar()
	var id: String = player.Series.id_de(1, player.classe, "cajado")
	var tem_cajado: bool = player.owns_base(id)
	var ferro: String = F.varinha(player, 1)
	player.loot["gema_quartzo"] = 1
	var a2: String = J.criar_foco(player, 1, "quartzo")
	var c2: String = W.fazer(player, 1, "metal")
	var mapeados := 0
	for o in range(1, 51):
		var w: String = W.madeira_do_conjunto(o)
		var m: String = F.metal_do_conjunto(o)
		if w != "" and Loot.DATA.has("tora_" + w) and Loot.DATA.has("foco_" + J.metal(o)) and Loot.DATA.has("varinha_" + w) and Loot.DATA.has("varinha_" + m):
			mapeados += 1
	print("MARCENARIA ", b, " | ", a, " | ", c, " | ", ferro, " | ", c2, " | serraria=", ws.size(), " uniao=", us.size(), " sem aula=", sem_aula, " pede foco=", falta_foco, " cajado=", tem_cajado, " sobra=", player.loot, " conjuntos=", mapeados)
	ok = ok and ws.size() == 1 and us.size() == 1 and falta_corpo and sem_aula and falta_foco and tem_cajado and not player.loot.has("varinha_salgueiro") and int(player.loot.get("tora_salgueiro", 0)) == 1 and not player.loot.has("foco_cobre") and not player.loot.has("varinha_cobre") and c2.begins_with("Você juntou") and mapeados == 50
	print("MARCENARIA OK" if ok else "MARCENARIA FALHOU")
	get_tree().quit()


func _teste_leilao() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var S = player.Series
	var id1: String = load("res://scripts/game/runas.gd").unico(S.id_de(3, "fogo", S.PECAS[0]))
	var id2: String = S.id_de(4, "fogo", S.PECAS[1])
	var ok := true
	# ---- regras da casa (relógio falso, sem gravar)
	var t0 := 1000000
	var rel := [t0]
	var LeilaoCasa = load("res://scripts/net/leilao_casa.gd")
	var casa = LeilaoCasa.new()
	casa.gravar = false
	casa.agora_fn = func(): return rel[0]
	var A := "aaa:Ana"
	var B := "bbb:Bia"
	var r1 = casa.processar(A, "Ana", {"op": "vender", "k": "i", "x": "nao.existe", "q": 1, "p": 10})
	var r2 = casa.processar(A, "Ana", {"op": "vender", "k": "i", "x": id1, "q": 5, "p": 0})
	var r3 = casa.processar(A, "Ana", {"op": "vender", "k": "i", "x": id1, "q": 1, "p": 1000})
	var r4 = casa.processar(A, "Ana", {"op": "vender", "k": "m", "x": "min_cobre", "q": 50, "p": 200})
	var certo: bool = not r1.ok and not r2.ok and r3.ok and r4.ok
	var l = casa.processar(B, "Bia", {"op": "lista"})
	var m_a: bool = l.rows.size() == 2 and not bool(l.rows[0].m)
	var lA = casa.processar(A, "Ana", {"op": "lista"})
	var m_b: bool = bool(lA.rows[0].m)
	var propria = casa.processar(A, "Ana", {"op": "comprar", "id": int(r3.id)})
	var compra = casa.processar(B, "Bia", {"op": "comprar", "id": int(r3.id)})
	var de_novo = casa.processar(B, "Bia", {"op": "comprar", "id": int(r3.id)})
	var pa = casa.processar(A, "Ana", {"op": "lista"}).pend
	var rec = casa.processar(A, "Ana", {"op": "receber"})
	var rec2 = casa.processar(A, "Ana", {"op": "receber"})
	print("LEILAO regras invalido=", not r1.ok and not r2.ok, " anuncia=", r3.ok and r4.ok, " lista=", m_a, m_b, " propria=", not propria.ok, " compra=", compra.ok, compra.x == id1, " vendido=", not de_novo.ok, " ganho=", pa, rec.ouro, " vazio=", rec2.ouro)
	certo = certo and m_a and m_b and not propria.ok and compra.ok and compra.x == id1 and not de_novo.ok and int(rec.ouro) == 950 and int(rec2.ouro) == 0
	# vence em 7 dias: volta para quem anunciou
	rel[0] = t0 + 8 * 86400
	var lv = casa.processar(B, "Bia", {"op": "lista"})
	var rv = casa.processar(A, "Ana", {"op": "receber"})
	print("LEILAO vencido lista=", lv.rows.size(), " devolvido=", rv.mats)
	certo = certo and lv.rows.size() == 0 and int(rv.mats.get("min_cobre", 0)) == 50
	# cancelar devolve; limite de anúncios
	var rc = casa.processar(A, "Ana", {"op": "vender", "k": "m", "x": "min_cobre", "q": 3, "p": 9})
	var can = casa.processar(A, "Ana", {"op": "cancelar", "id": int(rc.id)})
	var alheio = casa.processar(B, "Bia", {"op": "cancelar", "id": int(rc.id)})
	var rr = casa.processar(A, "Ana", {"op": "receber"})
	var cheios := 0
	for i in 22:
		if casa.processar(A, "Ana", {"op": "vender", "k": "m", "x": "min_cobre", "q": 1, "p": 5}).ok:
			cheios += 1
	print("LEILAO cancelar=", can.ok, " alheio=", not alheio.ok, " voltou=", rr.mats, " limite=", cheios)
	certo = certo and can.ok and not alheio.ok and int(rr.mats.get("min_cobre", 0)) == 3 and cheios == LeilaoCasa.MAX_ANUNCIOS
	# guarda em arquivo e lê de volta
	var g = LeilaoCasa.new()
	g.agora_fn = casa.agora_fn
	for a in casa.anuncios:
		g.anuncios.append(a)
	g._salvar()
	var h = LeilaoCasa.new()
	h.carregar()
	print("LEILAO arquivo=", h.anuncios.size(), "/", casa.anuncios.size())
	certo = certo and h.anuncios.size() == casa.anuncios.size() and casa.anuncios.size() > 0
	if FileAccess.file_exists(LeilaoCasa.ARQ):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LeilaoCasa.ARQ))
	ok = ok and certo
	# ---- painel do jogador, com a casa local no lugar do servidor
	var pn = load("res://scripts/ui/leilao_painel.gd").new()
	pn.player = player
	add_child(pn)
	var cp = LeilaoCasa.new()
	cp.gravar = false
	pn.casa_local = cp
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag = [id2]
	player.loot = {"min_cobre": 40}
	player.gold = 100
	pn.toggle()
	await get_tree().process_frame
	await get_tree().process_frame
	pn._escolher("m", "min_cobre")
	pn._sel_q = 25
	pn._preco_txt = "500"
	pn.anunciar()
	await get_tree().process_frame
	await get_tree().process_frame
	pn._escolher("i", id2)
	pn._preco_txt = "300"
	pn.anunciar()
	await get_tree().process_frame
	await get_tree().process_frame
	var vendeu: bool = int(player.loot.get("min_cobre", 0)) == 15 and not player.bag.has(id2) and cp.anuncios.size() == 2
	print("LEILAO painel vendeu=", vendeu, " loot=", player.loot, " bolsa=", player.bag, " anuncios=", cp.anuncios.size())
	# outra pessoa compra o item: o dinheiro espera; o jogador recebe
	var meu_dono: String = pn._dono()
	var comp = cp.processar("zzz:Zed", "Zed", {"op": "comprar", "id": int(cp.anuncios[1].id)})
	pn.atualizar()
	await get_tree().process_frame
	await get_tree().process_frame
	var esp: bool = int(pn._pend.ouro) == 285
	pn.receber_ganhos()
	await get_tree().process_frame
	await get_tree().process_frame
	print("LEILAO painel espera=", esp, " ouro=", player.gold)
	# o jogador cancela o anúncio de material e pega de volta
	pn.cancelar(int(cp.anuncios[0].id))
	await get_tree().process_frame
	await get_tree().process_frame
	pn.receber_ganhos()
	await get_tree().process_frame
	await get_tree().process_frame
	var volta: bool = int(player.loot.get("min_cobre", 0)) == 40 and cp.anuncios.size() == 0
	# outro anuncia, o jogador compra
	var of = cp.processar("zzz:Zed", "Zed", {"op": "vender", "k": "i", "x": id1, "q": 1, "p": 150})
	pn.atualizar()
	await get_tree().process_frame
	await get_tree().process_frame
	var linha: Dictionary = pn._rows[0]
	pn.comprar(linha)
	await get_tree().process_frame
	await get_tree().process_frame
	var comprou: bool = player.bag.has(id1) and player.gold == 385 - 150 + 0 and cp.anuncios.size() == 0
	print("LEILAO painel volta=", volta, " comprou=", comprou, " ouro=", player.gold, " dono=", meu_dono != "")
	ok = ok and vendeu and comp.ok and esp and player.gold >= 100 and volta and comprou
	pn.toggle()
	print("LEILAO OK" if ok else "LEILAO FALHOU")
	get_tree().quit()


func _teste_corte_arvores() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.info.get("dummy", false):
			m.queue_free()
	var Rc = load("res://scripts/world/rocha.gd")
	var M = load("res://scripts/game/mineracao.gd")
	player.prof = {}
	player.ferramentas = ["machado"]
	player.loot = {}
	player.bag.clear()
	player.global_position = Iso.to_screen(Vector2(338.5, 352.5))
	player.camera.reset_smoothing()
	await get_tree().create_timer(4.0).timeout
	var cand: Array = Prop.arvores_perto(player.global_position, 40.0)
	cand = cand.filter(func(p): return p.visible and Rc.madeira_da_zona(p.global_position).has("id"))
	if cand.is_empty():
		print("ARVORES sem árvore perto")
		print("ARVORES FALHOU")
		get_tree().quit()
		return
	cand.sort_custom(func(a, b): return Rules.gdist(player.global_position, a.global_position) < Rules.gdist(player.global_position, b.global_position))
	var pr: Node2D = cand[0]
	var og := Iso.to_grid(pr.global_position)
	# toque na árvore devolve o controle dela, com a madeira da zona
	var ponto: Vector2 = pr.global_position + pr.tex_foot + Vector2(0, -20)
	var ctl = Rc.arvore_em(player, ponto)
	var madeira: String = str(ctl.metal.id) if ctl != null else ""
	print("ARVORES toque=", ctl != null, " madeira=", madeira, " nivel=", int(ctl.metal.nivel) if ctl != null else -1)
	if ctl == null:
		print("ARVORES FALHOU")
		get_tree().quit()
		return
	# vai até ela e encosta (perto)
	player.global_position = pr.global_position + Vector2(160, 70)
	player.camera.reset_smoothing()
	M.ciclo = 3.0
	player._minerador().tocar(ctl)
	var perto := 99.0
	for i in 80:
		await get_tree().create_timer(0.25).timeout
		if player.mineracao.trabalhando:
			perto = Rules.gdist(player.global_position, ctl.global_position)
			break
	var comecou: bool = player.mineracao.trabalhando
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if not ctl.cheia():
			break
	var toras := int(player.loot.get("tora_" + madeira, 0))
	var caiu: bool = not ctl.cheia() and not pr.visible
	print("ARVORES trabalhou=", comecou, " distancia=", snappedf(perto, 0.01), " toras=", toras, " caiu=", caiu, " fase=", ctl._fase)
	await get_tree().create_timer(1.6).timeout
	var chave_ant: Vector2i = ctl.chave
	var toco: bool = ctl._fase == "toco" and Rc.arv_estado.has(chave_ant)
	# o cenário é recriado (jogador se afasta e volta): a árvore continua cortada
	var prop_ant := pr
	pr.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var nova: Node2D = piece("arvore", og, og - Vector2(0.17, 0.17), Vector2(0.34, 0.34), false, false, 1.0)
	await get_tree().create_timer(0.5).timeout
	var voltou_toco: bool = not nova.visible
	var ctl2 = nova.get_meta("ctl") if nova.has_meta("ctl") else null
	if ctl2 == null:
		print("ARVORES sem controle na peça recriada")
		print("ARVORES FALHOU")
		get_tree().quit()
		return
	# 61 s depois ela cresce; 121 s depois volta inteira
	var chave2: Vector2i = ctl2.chave
	ctl2._corte_ms -= 61000
	await get_tree().create_timer(0.6).timeout
	var crescendo: bool = ctl2._fase == "cresce" and not nova.visible
	ctl2._corte_ms -= 61000
	await get_tree().create_timer(0.6).timeout
	var inteira: bool = nova.visible and not Rc.arv_estado.has(chave2)
	print("ARVORES toco=", toco, " recriada=", voltou_toco, " crescendo=", crescendo, " inteira=", inteira)
	# nível: sem nível de corte a madeira da zona recusa
	var alta: Dictionary = Rc.madeira_da_zona(Iso.to_screen(Vector2(325.0, 420.0)))
	var raras := get_tree().get_nodes_in_group("rochas").filter(func(r): return r.eh_arvore() and r.prop == null).size()
	print("ARVORES zona alta=", alta.get("id", ""), " nivel=", int(alta.get("nivel", 0)), " raras=", raras)
	var ok: bool = comecou and perto <= 1.45 and toras >= 1 and caiu and toco and voltou_toco and crescendo and inteira and madeira != "" and raras >= 150
	print("ARVORES OK" if ok else "ARVORES FALHOU")
	get_tree().quit()


func _teste_bau() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var Loj = load("res://scripts/game/lojas.gd")
	player.prof = {}
	player.loot = {}
	player.bag.clear()
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	HouseStore.carregar()
	HouseStore.donas = []
	HouseStore.itens = []
	HouseStore.saque = {}
	# enche a mochila com materiais diferentes
	var n := 0
	for k in Loot.DATA.keys():
		if player.cheia():
			break
		if str(k).begins_with("tora_") or str(k).begins_with("varinha_"):
			continue
		player.loot[k] = 1
		n += 1
	var cheia: bool = player.cheia()
	var sem_casa: bool = not player.add_loot("tora_salgueiro", 5)
	HouseStore.donas = ["casa_10"]
	var com_casa: bool = player.add_loot("tora_salgueiro", 5) and int(HouseStore.saque.get("tora_salgueiro", 0)) == 5 and not player.loot.has("tora_salgueiro")
	var id1: String = player.Series.id_de(1, player.classe, "cajado")
	var item_bau: bool = player.give_item(id1) and HouseStore.itens.has(id1) and not player.bag.has(id1)
	print("BAU cheia=", cheia, " sem casa=", sem_casa, " com casa=", com_casa, " item=", item_bau)
	# vender do baú (lenhador compra tora)
	var dlg := NpcDialog.inst
	var tob: Npc = null
	for nn in get_tree().get_nodes_in_group("npcs"):
		if str(nn.display_name).begins_with("Tobias"):
			tob = nn
	player.gold = 0
	dlg.open(tob, player)
	dlg._sell_bau("tora_salgueiro", 3)
	var vendeu: bool = player.gold == 3 * Loot.preco("tora_salgueiro") and int(HouseStore.saque.get("tora_salgueiro", 0)) == 2
	dlg.close()
	# bancada usa o baú: serra com toras do baú
	HouseStore.saque["tora_salgueiro"] = 12
	var ws: Array = get_tree().get_nodes_in_group("oficinas").filter(func(o): return o.tipo == "marcenaria")
	ws[0].abrir(player)
	var puxou: bool = player.Posses.quantos(player, "tora_salgueiro") == 12 and int(HouseStore.saque.get("tora_salgueiro", 0)) == 12  # conta sem tirar do baú
	var msg: String = load("res://scripts/game/marcenaria.gd").serrar(player, 1)
	ws[0].fechar()
	var volta: bool = int(HouseStore.saque.get("tora_salgueiro", 0)) + int(player.loot.get("tora_salgueiro", 0)) == 9
	var corpo: int = int(HouseStore.saque.get("varinha_salgueiro", 0)) + int(player.loot.get("varinha_salgueiro", 0))
	print("BAU vendeu=", vendeu, " puxou=", puxou, " ", msg, " volta=", volta, " corpo=", corpo, " bau=", HouseStore.saque.get("tora_salgueiro", 0))
	var ok: bool = cheia and sem_casa and com_casa and item_bau and vendeu and puxou and volta and corpo == 1
	HouseStore.donas = []
	HouseStore.itens = []
	HouseStore.saque = {}
	print("BAU OK" if ok else "BAU FALHOU")
	get_tree().quit()


## Teste (--teste-questcasa): quest inicial em sequência (casa, ferramentas, aulas, conjunto, fazenda, guilda).
func _teste_questcasa() -> void:
	await get_tree().create_timer(2.0).timeout
	var Tut = load("res://scripts/game/tutorial.gd")
	HouseStore.carregar()
	HouseStore.donas = []
	player.ferramentas = []
	player.casa = ""
	player.bag.clear()
	player.fazenda = {}
	player.plantio = {}
	player.mochila_missao = {}
	player.mochila = 0
	var antes: String = HouseStore.receber_presente(player, "casa_10")
	var sem_quest: bool = antes != "" and HouseStore.donas.is_empty() and Tut.passo(player) == 0 and Tut.npc_alvo(player) == "Lira"
	player.ferramentas.append("quest_casa")
	var outra: String = HouseStore.receber_presente(player, "casa_11")
	var so_beco: bool = outra != "" and HouseStore.donas.is_empty()
	var hud := preload("res://scripts/ui/quests_hud.gd").new()
	hud.player = player
	add_child(hud)
	hud.atualizar()
	var tem_botao: bool = hud.botoes.has("tut") and hud.botoes["tut"].visible and hud.seguindo == "tut"
	var aponta: bool = hud.alvo() != Vector2.INF
	var ok_msg: String = HouseStore.receber_presente(player, "casa_10")
	var deu: bool = ok_msg == "" and HouseStore.tem("casa_10") and player.casa == "casa_10" and Tut.passo(player) == 1
	var de_novo: bool = HouseStore.receber_presente(player, "casa_10") != ""
	# passo 1: ferramentas do Borin
	Tut.dar_ferramentas(player)
	var ferr: bool = Tut.passo(player) == 2 and player.ferramentas.has("laco") and player.ferramentas.has("machado") and player.ferramentas.has("kit_joalheiro")
	# passo 2: três aulas
	for a in Tut.AULAS:
		player.ferramentas.append(a)
	var aulas: bool = Tut.passo(player) == 3
	# passo 3: conjunto 1 completo (mochila + baú)
	var classe: String = player.classe
	for pc in ["cabeca", "peito", "maos", "pernas", "pes", "capa", "cajado", "livro"]:
		player.bag.append("serie.1.%s.%s~||1" % [classe, pc])
	var meio: bool = Tut.passo(player) == 3
	player.bag.append("anel.1#j.safira.1")
	HouseStore.itens.append("amu.1#j.rubi.2")
	var conj: bool = Tut.passo(player) == 4
	# passo 4: fazenda
	player.fazenda = {"aranhas": [[1, 0.0]], "colmeias": [1]}
	player.plantio = {"canteiros": [[1, 0.0]]}
	var faz: bool = Tut.passo(player) == 5 and Tut.npc_alvo(player) == "Elyra"
	# passo 5: guilda
	player.mochila_missao = {"ordem": 1, "feito": false}
	var ouro0: int = player.gold
	hud.atualizar()
	var fim: bool = Tut.passo(player) == 6 and player.ferramentas.has("tut_ok") and player.gold == ouro0 + Tut.RECOMPENSA
	hud.atualizar()
	var sem_texto: bool = not hud.botoes["tut"].visible and player.gold == ouro0 + Tut.RECOMPENSA
	# "!" amarelo: Elyra sem missão ativa
	var elfa: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n): return n.role == "elfa")[0]
	player.task = {}
	hud.atualizar()
	var exc: bool = elfa.get_node_or_null("Exclama") != null and elfa.get_node("Exclama").visible
	# quem vende fica parado
	var parados: bool = true
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.has_meta("loja") and not n.waypoints.is_empty():
			parados = false
	print("QUESTCASA sem quest=", sem_quest, " so beco=", so_beco, " botao=", tem_botao, " seta=", aponta, " deu=", deu, " nao repete=", de_novo, " ferr=", ferr, " aulas=", aulas, " meio=", meio, " conj=", conj, " faz=", faz, " fim=", fim, " sem texto=", sem_texto, " exclama=", exc, " parados=", parados)
	print("QUESTCASA OK" if sem_quest and so_beco and tem_botao and aponta and deu and de_novo and ferr and aulas and meio and conj and faz and fim and sem_texto and exc and parados else "QUESTCASA FALHOU")
