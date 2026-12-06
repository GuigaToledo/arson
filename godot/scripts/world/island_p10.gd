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
	var junto: Array = G.dividem(player, player.global_position, todos)
	amigo.global_position = player.global_position + Vector2(5000, 0)
	var longe: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "todos"
	amigo.grupo = "todos"
	var todos_longe: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "g1"
	print("GRUPO sozinho=", sozinho.size(), " no grupo=", junto.size(), " amigo longe=", longe.size(), " grupo automatico (longe entra)=", todos_longe.size())
	var ok: bool = sozinho.size() == 1 and junto.size() == 2 and longe.size() == 1 and todos_longe.size() == 2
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
	player.level = 80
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
	player._recalc()
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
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
			player.hot_t = 0.0
			player.buff_t = 0.0
			player.spirit_t = 0.0
			for k in ["luz:2", "luz:5", "luz:6"]:
				player.cds[k] = 0.0
		if player.hot_t > 0.5:
			vistos["bencao"] = true
		if player.buff_t > 0.5:
			vistos["aura"] = true
		if player.spirit_t > 0.5:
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
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	nb.revelar(Iso.to_grid(player.global_position))
	tecla.call(KEY_T)
	await get_tree().create_timer(4.5).timeout
	print("CONTROLES T templo=", Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0)
	ok = ok and Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0
	hud.net.say("teste de fala")
	await get_tree().create_timer(0.5).timeout
	print("CONTROLES fala=", player.fala, " resta=", (player.fala_ate - Time.get_ticks_msec()) / 1000)
	ok = ok and player.fala == "teste de fala" and player.fala_ate - Time.get_ticks_msec() > 13000
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))  # fora da área segura
	player.shield_hp = 100.0
	player.shield_max = 100.0
	player.shield_els = [player.elem_a()]
	var vida := player.hp
	player.take_damage(40, "Rato")
	print("CONTROLES escudo segura o golpe inteiro=", player.hp == vida and player.shield_hp < 100.0)
	ok = ok and player.hp == vida and player.shield_hp < 100.0
	nb.salvar()
	print("CONTROLES mapa salvo=", FileAccess.file_exists("user://arson_mapa_p%d.bin" % Chars.slot))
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
	var onde := _free_tile(Vector2(100, 215))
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


## Teste (--teste-msgrede): o pior caso da mensagem do anfitrião cabe no limite do navegador.
func _teste_msg_rede() -> void:
	await get_tree().create_timer(2.0).timeout
	var todos: Array = []
	for m in get_tree().get_nodes_in_group("monsters"):
		todos.append([m.idx, snappedf(m.global_position.x, 0.1), snappedf(m.global_position.y, 0.1), m.facing, m.anim, 100, 0])
	var pior := 0
	var mais := 0
	var sync := NetSync.new()
	add_child(sync)
	var amigos: Array = []
	for i in 4:
		var r := Node2D.new()
		r.add_to_group("remote_players")
		entities.add_child(r)
		amigos.append(r)
	# amigos em cima de cada monstro, um de cada vez
	for m in get_tree().get_nodes_in_group("monsters"):
		for r in amigos:
			r.global_position = m.global_position
		var ms := sync.monstros_para_os_outros()
		pior = maxi(pior, JSON.stringify(ms).length())
		mais = maxi(mais, ms.size())
	print("MSGREDE antes (todos os ", todos.size(), " monstros)=", JSON.stringify(todos).length(), " bytes; agora pior caso=", pior, " bytes com até ", mais, " monstros")
	print("MSGREDE OK" if pior + 650 * 5 < 16000 and mais > 0 else "MSGREDE FALHOU")
	for r in amigos:
		r.queue_free()
	sync.queue_free()
