## Parte 13 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p12.gd"


func _teste_summon() -> void:
	await get_tree().create_timer(0.3).timeout
	for k in player.skills:
		player.skills[k] = [150, 0.0]  # nível mágico alto: libera as invocações
	player.level = 60
	player._recalc()
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype != "boneco":
			m = c
			break
	player.global_position = m.global_position + Vector2(200, 60)
	player.foe = m
	var xp0 := player.xp
	player.mp = player.max_mp
	player.cast_spell(player.elem_a() + ":5")
	player.mp = player.max_mp
	player.cast_spell(player.elem_b() + ":5")
	print("TESTE summon invocados=", player.summons.keys())
	await get_tree().create_timer(8.0).timeout
	var info := []
	for k in player.summons:
		var sm = player.summons[k]
		info.append([k, sm.display_name, int(sm.hp), int(sm.max_hp)])
	print("TESTE summon depois=", info, " xp_ganho=", player.xp - xp0)
	player.mp = player.max_mp
	player.cds.clear()
	player.cast_spell("fus:5")
	await get_tree().create_timer(0.5).timeout
	print("TESTE summon fundido=", player.summons.keys(), " rede=", load("res://scripts/net/aliados_rede.gd").meus(player).size())
	for k in player.summons:
		var f = player.summons[k]
		print("TESTE summon corpo=", f.body_path.get_base_dir().get_file(), " anims=", f.visual.body_item.animations if f.visual.body_item else [])


## Anda de verdade (clique para mover) até cada prédio: fora → porta → dentro → fora, e tenta
## atravessar as paredes. Imprime PASS/FAIL por prédio e um resumo no final.
func _andar_ate(g: Vector2, tol: float = 24.0, max_frames: int = 900) -> bool:
	player.target = Iso.to_screen(g)
	for i in max_frames:
		player.immortal_t = 999.0
		await get_tree().physics_frame
		if player.global_position.distance_to(Iso.to_screen(g)) < tol:
			player.target = null
			return true
		if player.target == null:
			return player.global_position.distance_to(Iso.to_screen(g)) < tol * 2.0
	player.target = null
	return false


func _teste_predios() -> void:
	await get_tree().create_timer(0.5).timeout
	var falhas := 0
	for id in predios:
		var b: Building = predios[id]
		var og: Vector2 = b.rect.position
		var w := b.medida().x  # como foi desenhado (vale também girado e com a porta nos fundos)
		var h := b.medida().y
		var du: float = b.door_u
		var no := func(u: float, v: float) -> Vector2: return og + b.local(Vector2(u, v))
		var fora := func(f: float) -> Vector2: return no.call(du, -f if b.atras else h + f)
		var erros: Array = []
		player.global_position = Iso.to_screen(fora.call(2.2))
		await get_tree().physics_frame
		var ok_frente: bool = await _andar_ate(fora.call(0.6))
		if not ok_frente:  # um morador pode estar parado no caminho: tenta de novo uma vez
			player.global_position = Iso.to_screen(fora.call(2.2))
			await get_tree().create_timer(1.0).timeout
			ok_frente = await _andar_ate(fora.call(0.6))
		if not ok_frente:
			erros.append("não chegou na frente da porta")
		if not await _andar_ate(fora.call(-1.4)):
			erros.append("não atravessou a porta")
		var sp := b.npc_spot()
		if not await _andar_ate(sp + Vector2(0, 0.8), 40.0):
			erros.append("não chegou ao morador")
		var gp: Vector2 = Iso.to_grid(player.global_position)
		if not Rect2(og, b.rect.size).has_point(gp):
			erros.append("fora do prédio depois de entrar")
		# volta pelo corredor da porta (o clique anda em linha reta, sem desviar de móveis)
		player.global_position = Iso.to_screen(fora.call(-1.4))
		await get_tree().physics_frame
		if not await _andar_ate(fora.call(1.4)):
			erros.append("não saiu pela porta")
		# parede: da rua em frente a uma parede lateral, tentando ir direto ao interior
		for lado in [Vector2(-1.5, h * 0.5), Vector2(w + 1.5, h * 0.5), Vector2(w * 0.5, h + 1.5 if b.atras else -1.5)]:
			player.global_position = Iso.to_screen(no.call(lado.x, lado.y))
			await get_tree().physics_frame
			await _andar_ate(no.call(w * 0.5, h * 0.5), 24.0, 240)
			var q: Vector2 = Iso.to_grid(player.global_position)
			if Rect2(og, b.rect.size).grow(-0.3).has_point(q):
				erros.append("atravessou a parede em %s" % [lado])
		if erros.is_empty():
			print("TESTE_PREDIO PASS ", id)
		else:
			falhas += 1
			print("TESTE_PREDIO FAIL ", id, " ", erros)
	print("TESTE_PREDIOS RESUMO falhas=", falhas, " de ", predios.size())
	get_tree().quit()


func _teste_morte_dragao() -> void:
	await get_tree().create_timer(0.5).timeout
	var d := Monster.new().configure("dragao_rubro", player.global_position + Vector2(200, 0), false, 999)
	entities.add_child(d)
	await get_tree().create_timer(0.3).timeout
	d._die(player)
	var antes := d.visible
	await get_tree().create_timer(2.0).timeout
	print("TESTE dragao morreu=", d.dead, " visivel_2s=", d.visible, " (antes=", antes, ") cor=", d.visual.modulate)
	await get_tree().create_timer(7.5).timeout
	print("TESTE dragao visivel_9s=", d.visible, " fx_filhos=", d.get_children().filter(func(c): return c.get_class() == "Node2D" and c.get_script() != null).size())
	get_tree().quit()


## Dragões do vulcão: cria cada tipo, confere nível/corpo/tinta, vê se persegue o jogador e se morre.
func _teste_dragoes() -> void:
	await get_tree().create_timer(0.5).timeout
	var falhas := 0
	for t in ["dragao_filhote", "dragao_cinzento", "dragao_rubro", "dragao_magma", "dragao_obsidiana", "ignarion"]:
		var base := Iso.to_screen(_free_tile(CAMPO_TESTE))  # fora da área segura
		var d := Monster.new().configure(t, base, false, 999)
		entities.add_child(d)
		await get_tree().create_timer(0.3).timeout
		if d.drag != null:
			d.drag._voo = 1.0e9  # este teste é das magias no chão; o voo tem o teste dele
			d.drag.estado = "chao"
		var tinta = d.body_colors.get("tinta", null)
		player.immortal_t = 999.0
		player.global_position = base + Vector2(-150, 0)
		var d0 := d.global_position.distance_to(player.global_position)
		var cd0: Dictionary = d._scd.duplicate()
		var usou := false
		var ant: Dictionary = cd0
		for k in 48:
			await get_tree().create_timer(0.25).timeout
			for i in ant:
				if float(d._scd[i]) > float(ant[i]) + 0.5:
					usou = true
			ant = d._scd.duplicate()
		var d1 := d.global_position.distance_to(player.global_position)
		var ok := d.body_path.ends_with(".json") and d.level >= 46 and d.max_hp > 1000.0 and usou
		print("TESTE dragao ", t, " nivel=", d.level, " vida=", int(d.max_hp), " atk=", d.info.atk, " tinta=", tinta, " dist ", int(d0), "->", int(d1), " usou_habilidade=", usou, " ", "OK" if ok else "FALHA")
		if not ok:
			falhas += 1
		d._die(player)
		await get_tree().create_timer(0.5).timeout
		if not d.dead:
			print("TESTE dragao ", t, " nao morreu"); falhas += 1
	print("TESTE dragoes falhas=", falhas)
	get_tree().quit(falhas)


func _teste_npc() -> void:
	await get_tree().create_timer(0.3).timeout
	var brann: Npc = null
	var lira: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador": brann = n
		elif n.role == "sacerdotisa": lira = n
	print("TESTE npc brann=", Iso.to_grid(brann.position), " lira=", Iso.to_grid(lira.position), " spawn=", map.spawn)
	player.gold = 100
	var p0 := player.hp_pot
	NpcDialog.inst.open(brann, player)
	NpcDialog.inst._buy("hp", 5)
	NpcDialog.inst._buy("mp", 1)
	print("TESTE npc compra pocoes_vida=", player.hp_pot - p0, " ouro=", player.gold)
	# cadeia de missões da Elyra: caçar e coletar, em pares
	var elyra: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa": elyra = n
	player.task = {}
	player.quests_done = 0
	player.level = 60
	var feitas := 0
	for i in Quests.LISTA.size():
		player.premios = []  # a recompensa especial não faz parte deste teste
		player.loot = {}  # saque dos monstros mortos não pode encher a bolsa no teste
		NpcDialog.inst.open(elyra, player)
		NpcDialog.inst._task()
		var tk: Dictionary = player.task
		if tk.is_empty():
			print("TESTE quest FAIL: não aceitou a missão ", i)
			break
		if str(tk.kind) == "matar":
			var nm: String = Monster.TYPES[tk.type].name
			for k in int(tk.need):
				player.gain_xp(1, 0, nm)
			if tk.has("need_item"):
				player.loot = {}
				player.bag = []
				player.add_loot(str(tk.item), int(tk.need_item))
		else:
			player.add_loot(str(tk.item), int(tk.need))
		var xp0 := player.xp
		NpcDialog.inst._task()
		if not player.task.is_empty() or player.xp - xp0 <= 0:
			print("TESTE quest FAIL: não entregou ", tk)
			break
		feitas += 1
	print("TESTE quest cadeia entregues=", feitas, " de ", Quests.LISTA.size(), " feitas=", player.quests_done)
	NpcDialog.inst.close()
	player.global_position = brann.global_position + Vector2(0, 40)
	NpcDialog.inst.open(brann, player)


func _teste_etapa1() -> void:
	await get_tree().create_timer(0.3).timeout
	for k in player.skills:
		player.skills[k] = [5, 0.0]
	player.level = 20
	player._recalc()
	player.hp = player.max_hp
	player.mp = player.max_mp
	player.cast_spell(player.elem_a() + ":3")
	print("TESTE escudo elementos=", player.shield_els, " absorcao=", int(player.shield_hp))
	player.shield_hp = 0.0
	var dm: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "boneco":
			dm = c
	player.global_position = dm.global_position + Vector2(160, 40)
	player.bar[4] = player.elem_a() + ":5"
	player.bar[5] = player.elem_b() + ":5"
	Settings.auto.summon_auto = true
	await get_tree().create_timer(6.0).timeout
	var hp0 := player.hp
	print("TESTE auto invocacoes=", player.summons.keys(), " vida_jogador=", int(player.hp), "/", int(player.max_hp))
	var sm = player.summons.values()[0]
	var shp: float = sm.hp
	await get_tree().create_timer(4.0).timeout
	print("TESTE boneco bate jogador_perdeu=", int(hp0 - player.hp), " (1%=", int(ceil(player.max_hp * 0.01)), ") invocacao_perdeu=", int(shp - sm.hp), " (1%=", int(ceil(sm.max_hp * 0.01)), ")")
	sm._die()
	player.cds.clear()
	player.mp = player.max_mp
	await get_tree().create_timer(2.0).timeout
	print("TESTE reinvoca depois de morrer=", player.summons.keys(), " boneco_no_lugar=", dm.global_position == dm.home)
	Settings.auto.summon_auto = false
