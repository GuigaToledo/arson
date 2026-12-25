## Parte 7 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p6.gd"


## Teste (--teste-ajustes): o que o editor muda vale no jogo; sem mudanças, nada muda.
func _teste_ajustes() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [40, 0.0]
	var ok := true
	var antes := Ajustes.tudo().duplicate(true)
	Ajustes.usar({})
	player._recalc()
	var vida := player.max_hp
	var ea: String = player.elem_a()
	var poder := player.spell_power(Spells.get_spell(ea + ":1", player.classe))
	var rato := Monster.new().configure("rato", Vector2.ZERO)
	var preco := NpcDialog.item_price("capuz_aprendiz")
	Ajustes.usar({"classes": {player.classe: {"vida_base": 500, "dano": 2.0}}, "magias": {ea + ":1": {"mana": 99, "nome": "Teste"}},
		"geral": {"vida_monstros": 3.0, "dano_monstros": 0.5, "preco_pocao": 7}, "itens": {"capuz_aprendiz": {"preco": 777},
		"capuz_novo": {"base": "capuz_aprendiz", "display_name": "Capuz Novo", "stats": {"vida": 50}}},
		"combos": {"shield": {"dano": 5.0}}, "variantes": {"dupla": {"dano": 0.9}}, "casas": {"casa_10": {"preco": 1}}})
	ItemDB._aplicar_ajustes()
	player._recalc()
	var rato2 := Monster.new().configure("rato", Vector2.ZERO)
	var s := Spells.get_spell(ea + ":1", player.classe)
	var res := [player.max_hp - vida, snappedf(player.spell_power(s) / poder, 0.01), int(s.mana), s.nome, snappedf(rato2.max_hp / rato.max_hp, 0.01),
		snappedf(float(rato2.info.atk) / float(rato.info.atk), 0.01), NpcDialog.preco_pocao(), NpcDialog.item_price("capuz_aprendiz"),
		ItemDB.get_item("capuz_novo").stats, Combos.dados("shield").dano, Variantes.dano("dupla"), HouseStore.dados("casa_10")[1]]
	print("AJUSTES ", res)
	ok = res[0] == 400.0 and res[1] == 2.0 and res[2] == 99 and res[3] == "Teste" and res[4] == 3.0 and res[5] == 0.5 and res[6] == 7 and res[7] == 777 and res[9] == 5.0 and res[10] == 0.9 and res[11] == 1
	# item extra caindo de um monstro
	var tipo: Dictionary = Monster.TYPES["rato"]
	tipo["itens_caem"] = [["capuz_novo", 1.0]]
	player.bag.erase("capuz_novo")
	player._roll_drop(str(tipo.name))
	print("AJUSTES drop extra=", player.bag.has("capuz_novo"))
	ok = ok and player.bag.has("capuz_novo")
	tipo.erase("itens_caem")
	player.bag.erase("capuz_novo")
	rato.free()
	rato2.free()
	# monstro posto à mão
	var f := FileAccess.open("user://spawns_teste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify([{"tipo": "golem", "pos": [20, 20], "elite": true, "respawn": 33}]))
	f.close()
	SPAWNS = "user://spawns_teste.json"
	var total := get_tree().get_nodes_in_group("monsters").size()
	_spawn_fixos(90000)
	await get_tree().process_frame
	var novo: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.idx == 90000)
	SPAWNS = "res://data/spawns.json"
	var okm: bool = novo.size() == 1 and novo[0].elite and novo[0].respawn_fixo == 33.0 and get_tree().get_nodes_in_group("monsters").size() == total + 1
	print("AJUSTES monstro fixo=", okm)
	ok = ok and okm
	Ajustes.usar(antes)
	player.save()
	print("AJUSTES OK" if ok else "AJUSTES FALHOU")


## Foto (--teste-verasas: 8 magos virados para os 8 lados com a Ascensão; --teste-verinfo:
## o menu de magias com as informações).
func _teste_verasas() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.15
	if "--teste-verinfo" in _test_args():
		for k in player.skills:
			player.skills[k] = [60, 0.0]
		var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
		hud.game_menu.toggle()
		hud.game_menu._show(1)
		await get_tree().create_timer(0.5).timeout
		var arvore: Node = hud.game_menu.find_children("*", "", true, false).filter(func(n): return n.has_method("_draw_desc"))[0]
		arvore._sel_id = "%s:1" % player.elem_a()
		arvore.queue_redraw()
		for c in arvore.get_children():
			if c is CanvasItem:
				c.queue_redraw()
		return
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.camera.reset_smoothing()
	player.set_zoom(1.15)
	await get_tree().create_timer(1.5).timeout
	for p in entities.get_children():
		if p is Prop and Rules.gdist(p.global_position, player.global_position) < 12.0:
			p.visible = false
	var dirs := ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
	var copias: Array = []
	for i in 8:
		var c := Player.new()
		c.classe = player.classe
		c.body_path = player.body_path
		c.start_items = player.start_items
		c.position = player.position + Vector2((i % 4 - 1.5) * 190.0, -90.0 if i < 4 else 120.0)
		entities.add_child(c)
		c.remove_from_group("player")
		c.set_process(false)
		c.set_physics_process(false)
		c.camera.enabled = false
		c.facing = dirs[i]
		c.immortal_t = 900.0
		copias.append(c)
	player.camera.make_current()
	player.visible = false
	for volta in 200:
		await get_tree().create_timer(0.1).timeout
		for c in copias:
			c.visual.tick(0.1, c.facing, "idle", 0.0)


## Foto (--teste-vitrine: fala e sangue; --teste-vermapa: mapa grande depois de andar).
func _teste_vitrine() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.1
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	if "--teste-vermapa" in _test_args():
		for p in [Vector2(20, 105), Vector2(35, 100), Vector2(40, 125), Vector2(30, 150), Vector2(45, 175), Vector2(60, 200), Vector2(90, 215), Vector2(100, 215)]:
			player.global_position = Iso.to_screen(_free_tile(p))
			await get_tree().create_timer(0.5).timeout
		hud.mapa_grande()
		return
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.camera.reset_smoothing()
	player.set_zoom(1.0)
	hud.net.say("Vamos caçar o dragão do vendaval antes que anoiteça, pessoal!")
	var alvos: Array = []
	for i in 3:
		var m := Monster.new().configure("orc", player.global_position + Vector2(-140 + i * 140, 60))
		entities.add_child(m)
		m.carregar_corpo()
		m.max_hp = 1e7
		m.hp = 1e7
		alvos.append(m)
	for volta in 60:
		await get_tree().create_timer(0.35).timeout
		for m in alvos:
			m.take_damage(int(m.max_hp * 0.06), player)
		player.fala_ate = Time.get_ticks_msec() + 15000


## Foto (?teste=orcs ou ?teste=orcs,lista=ogro.yeti): monstros parados lado a lado,
## atacando em revezamento. No terminal, confere que as animações existem.
func _teste_orcs() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.1
	Settings.auto["ataque"] = false
	Settings.auto["summon_auto"] = false
	Settings.auto["escudo_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var chao := Iso.to_screen(_free_tile(Vector2(28, 104)))
	player.global_position = chao + Vector2(-520, 0)
	player.camera.offset = chao - player.global_position + Vector2(0, -30)
	player.camera.zoom = Vector2(2.6, 2.6)
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	var lista := ["goblin", "goblin_lanceiro", "orc", "capitao_grumak", "chefe_orc", "lorde_orc"]
	var bichos: Array = []
	var x := [-210.0, -140.0, -65.0, 25.0, 125.0, 235.0]
	for a in _test_args():
		if str(a).begins_with("--teste-lista="):
			lista = Array(str(a).split("=")[1].split("."))
	for i in lista.size():
		var m := Monster.new().configure(lista[i], chao + Vector2(x[i], 20))
		entities.add_child(m)
		m.carregar_corpo()
		m.set_physics_process(false)
		bichos.append(m)
	await get_tree().create_timer(0.5).timeout
	var corpo = bichos[mini(2, bichos.size() - 1)].visual.body_item
	print("MODELOS anims=", corpo.animations if corpo else [])
	var volta := 0
	while is_instance_valid(bichos[0]) and volta < 600:
		for i in bichos.size():
			var m = bichos[i]
			m.global_position = chao + Vector2(x[i], 20)
			if volta % 3 == i % 3:
				m.play_action("punch" if i % 2 == 0 else "kick", 0.45)
		for k in 30:
			for m in bichos:
				m.move(Vector2.ZERO, false, 1.0 / 60.0)
			await get_tree().process_frame
		volta += 1


## Teste (--teste-aneis): os dois espaços de anel (troca, personagem antigo, melhores e venda).
func _teste_aneis() -> void:
	await get_tree().create_timer(1.5).timeout
	player.level = 60
	var R1 := EquipSlot.Slot.RING_1
	var R2 := EquipSlot.Slot.RING_2
	var eq := player.equipment
	for s in EquipSlot.all():
		eq.unequip(s)
	var a := "anel.3"
	var b := "anel.4"
	for id in [a, b]:
		if not player.bag.has(id):
			player.bag.append(id)
	# personagem salvo antes: o anel estava no espaço das luvas
	eq.load_ids({EquipSlot.Slot.HANDS: a})
	var ok: bool = eq.get_item(EquipSlot.Slot.HANDS) == null and eq.get_item(R1) != null
	print("ANEIS antigo no espaco novo=", ok)
	player.try_equip(ItemDB.get_item(b))
	var dois: bool = eq.get_item(R1) != null and eq.get_item(R2) != null and eq.get_item(R1) != eq.get_item(R2)
	print("ANEIS dois dedos=", dois)
	eq.equip_to(R2, ItemDB.get_item(a))
	var sem_copia: bool = eq.get_item(R1) == null and String(eq.get_item(R2).id) == a
	print("ANEIS sem copia=", sem_copia)
	var salvo := eq.to_ids()
	eq.load_ids({})
	eq.load_ids({R1: b, R2: a})
	var volta: bool = String(eq.get_item(R1).id) == b and String(eq.get_item(R2).id) == a
	print("ANEIS salvar e abrir=", volta, " antes=", salvo)
	eq.unequip(R1)
	eq.unequip(R2)
	var m := player.melhores_equipamentos()
	var melhores: bool = m.has(R1) and m.has(R2) and m[R1] != m[R2]
	print("ANEIS melhores=", melhores)
	var painel: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n is EquipmentPanel)[0]
	painel.toggle()
	painel._equip_best()
	var vestiu: bool = eq.get_item(R1) != null and eq.get_item(R2) != null
	painel._cycle(R2)
	painel._cycle(R2)
	print("ANEIS painel=", vestiu, " dedo2=", eq.get_item(R2).display_name if eq.get_item(R2) else "vazio")
	painel._equip_best()
	# anéis por nível: dois iguais, compra repetida e o "equipar melhores"
	for s in EquipSlot.all():
		eq.unequip(s)
	player.bag.assign(["anel.3#11", "anel.3#22", "anel.2#33", "anel_energia"])
	player.level = 60
	var m2 := player.melhores_equipamentos()
	var iguais: bool = m2.has(R1) and m2.has(R2) and String(m2[R1].id).begins_with("anel.3") and String(m2[R2].id).begins_with("anel.3") and m2[R1] != m2[R2]
	painel._equip_best()
	var dois_iguais: bool = eq.get_item(R1) != null and eq.get_item(R2) != null and String(eq.get_item(R1).id).begins_with("anel.3") and String(eq.get_item(R2).id).begins_with("anel.3")
	print("ANEIS iguais melhores=", iguais, " vestidos=", dois_iguais, " ", eq.get_item(R1).display_name if eq.get_item(R1) else "-", " nv", eq.get_item(R1).level_req if eq.get_item(R1) else 0)
	var Ane = load("res://scripts/equipment/aneis.gd")
	var ferreiro: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Borin"):
			ferreiro = n
	player.bag.clear()
	player.gold = 100000
	var dlg := NpcDialog.inst
	dlg.open(ferreiro, player)
	dlg._buy_item("anel.6", NpcDialog.item_price("anel.6"))
	dlg._buy_item("anel.6", NpcDialog.item_price("anel.6"))
	dlg.close()
	var copias: int = player.bag.filter(func(x): return String(x).begins_with("anel.6")).size()
	var pr: int = NpcDialog.item_price("anel.6")
	print("ANEIS compra repetida copias=", copias, " preco=", pr, " nome=", ItemDB.get_item("anel.6").display_name, " stats=", ItemDB.get_item("anel.6").stats)
	var Amu = load("res://scripts/equipment/amuletos.gd")
	var amu := ItemDB.get_item("amu.7")
	print("ANEIS amuleto nome=", amu.display_name if amu else "-", " nv", amu.level_req if amu else 0, " slot=", amu.slot if amu else -1, " stats=", amu.stats if amu else {})
	ok = ok and amu != null and amu.slot == EquipSlot.Slot.ACCESSORIES and amu.level_req == 70 and Amu.ordem("amu.25") == 25 and Amu.ordem("amu.%d" % (Amu.QUANTOS + 1)) == 0
	ok = ok and iguais and dois_iguais and copias == 2 and Ane.ordem("anel.25#9") == 25 and Ane.ordem("anel.%d" % (Ane.QUANTOS + 1)) == 0
	if "--teste-veraneis" in _test_args():
		eq.equip(ItemDB.get_item("turbante_mistico"))
	if ok and dois and sem_copia and volta and melhores and vestiu:
		print("ANEIS OK")
	else:
		print("ANEIS FALHOU")


## Teste (--teste-lojas; ?teste=verloja,qual=casa_tarek,quem=Joana abre a loja para a foto).
func _teste_lojas() -> void:
	await get_tree().create_timer(2.0).timeout
	DayNight.force = 0.3
	var dlg := NpcDialog.inst
	var donos := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		var loja: String = Lojas.loja_de(n.display_name)
		if loja != "" and not VilaIni.na_ilha(Iso.to_grid(n.global_position)):
			donos[n.display_name.get_slice(",", 0)] = n
	var casas := {"Otília": "casa_oficios", "Brann": "loja", "Nadira": "loja", "Borin": "ferraria", "Joana": "casa_tarek", "Mara": "casa_tarek", "Dona Berta": "casa_nadira", "Corvin": "casa_elyra", "Zaira": "casa_zaira", "Tobias": "casa_12", "Aveline": "casa_lira", "Selene": "botica", "Rubi": "joalheiro", "Iara": "peixaria"}
	var qual := ""
	var quem := ""
	for a in _test_args():
		if str(a).begins_with("--teste-qual="):
			qual = str(a).split("=")[1]
		if str(a).begins_with("--teste-quem="):
			quem = str(a).split("=")[1]
	if qual != "":
		var b: Building = predios[qual]
		player.global_position = Iso.to_screen(b.npc_spot() + b.local(Vector2(0.5, 2.0)))
		player.camera.reset_smoothing()
		player.gold = 2000000
		player.level = 60
		await get_tree().create_timer(1.0).timeout
		if donos.has(quem):
			dlg.open(donos[quem], player)
		return
	var ok := donos.size() == 14
	print("LOJAS donos=", donos.keys())
	for nome in donos:
		var n: Npc = donos[nome]
		var b: Building = predios[casas[nome]]
		var dentro := Rect2(b.og, b.rect.size).grow(6.0).has_point(Iso.to_grid(n.global_position))  # moradores saem e voltam da casa
		var vende: Array = []
		for voc in ItemDB.Classe.ESTILOS:
			vende += ItemDB.Classe.kit(1, voc).map(func(i): return ItemDB.get_item(i)).filter(func(i): return Lojas.vende(n.get_meta("loja", "mercador"), i))
		print("LOJAS ", nome, " na casa=", dentro, " itens=", vende.size(), " papel=", n.role)
		ok = ok and dentro and (not vende.is_empty() or n.get_meta("loja", "") in ["padaria", "papelaria", "lenhador", "botica", "joalheiro", "peixaria", "oficios"])
	# cada loja só compra o que é dela
	player.level = 60
	player.gold = 0
	for s in EquipSlot.all():
		player.equipment.unequip(s)
	player.bag.assign(["classe.1.arcanista.cabeca", "classe.1.necromancer.cabeca"])
	dlg.open(donos["Joana"], player)
	dlg._sell_item("classe.1.necromancer.cabeca")
	dlg._sell_item("classe.1.necromancer.cabeca")
	var recusou := player.bag.has("classe.1.necromancer.cabeca")
	dlg._sell_item("classe.1.arcanista.cabeca")
	var pediu := player.bag.has("classe.1.arcanista.cabeca")
	dlg._sell_item("classe.1.arcanista.cabeca")
	var vendeu := not player.bag.has("classe.1.arcanista.cabeca") and player.gold > 0
	print("LOJAS tecelagem recusa metal=", recusou, " confirma=", pediu, " vende=", vendeu)
	for t in ["itens", "vender"]:
		for nome in donos:
			dlg.open(donos[nome], player)
			dlg._tab = t
			dlg._render("")
	dlg.close()
	ok = ok and recusou and pediu and vendeu
	var Mini = load("res://scripts/ui/minimap.gd")
	var marcas := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		if Mini.servico(n) != "":
			marcas[Mini.servico(n)] = true
	var placas := find_children("Placa_*", "", true, false).size()
	var enfeites := get_tree().get_nodes_in_group("enfeites").size()
	print("LOJAS marcas=", marcas.keys(), " placas=", placas, " enfeites=", enfeites)
	# quantos enfeites e placas há depende do que foi arrumado no editor de mapas
	var quer_enfeites := 0
	var quer_placas := 0
	for c: Building in predios.values():
		quer_enfeites += c.enfeites().size()
		if not c.sem_porta and c.da_pele().is_empty() and (c.nome_placa != "" or Building.loja_de(c.id).has("placa")):
			quer_placas += 1
	ok = ok and marcas.size() == 14 and placas == quer_placas and enfeites == quer_enfeites
	print("LOJAS OK" if ok else "LOJAS FALHOU")


## Teste (--teste-comida): fome, comida, regeneração em dobro, queda dos monstros e a padaria.
func _teste_comida() -> void:
	await get_tree().create_timer(2.0).timeout
	var Co = load("res://scripts/game/comida.gd")
	player.immortal_t = 9999.0
	player.saciedade = 0.0
	player.loot.clear()
	var ok := true
	# regeneração: com e sem comida, longe da cidade (sem o bônus do lugar seguro)
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.max_hp = 1.0e9  # teto alto: no nível alto a vida enchia em 1 s e as duas medidas empatavam
	# vida em 90%: abaixo disso a poção automática e as curas do perfil entram na conta
	var auto_antes: Dictionary = Settings.auto.duplicate()
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false  # sem cura nem poção automáticas durante a medida
	var medir := func() -> float:
		player.hot_t = 0.0
		var h0: float = player.max_hp * 0.9
		player.hp = h0
		await get_tree().create_timer(1.0).timeout
		return player.hp - h0
	var sem: float = await medir.call()
	player.saciedade = 600.0
	player.add_loot("pao", 2)
	var comeu: bool = player.comer("pao")
	var com: float = await medir.call()
	Settings.auto = auto_antes
	print("COMIDA regen sem=", snappedf(sem, 0.01), " com=", snappedf(com, 0.01), " saciedade=", int(player.saciedade), " sobrou=", player.loot.get("pao", 0))
	ok = ok and comeu and com > sem * 1.7 and int(player.loot.get("pao", 0)) == 1 and player.alimentado()
	# aos 10% come e bebe sozinho (a comida só precisa estar na mochila; o cantil tem 10 goles)
	player._come_cd = 0.0
	player.cantil = 10
	player.saciedade = 100.0
	player.sede = 8.0
	await get_tree().create_timer(0.5).timeout
	var bebeu: bool = player.sede > 99.0 and player.cantil == 9
	var tem_fx: bool = player.get_children().any(func(n): return n.has_meta("comer_fx"))
	player._come_cd = 0.0
	await get_tree().create_timer(2.0).timeout
	var comeu_so: bool = player.saciedade > 200.0 and int(player.loot.get("pao", 0)) == 0
	print("COMIDA sozinho bebeu=", bebeu, " animacao=", tem_fx, " comeu=", comeu_so, " saciedade=", int(player.saciedade))
	ok = ok and bebeu and tem_fx and comeu_so
	player.loot.clear()
	player.saciedade = 0.0
	await get_tree().create_timer(0.3).timeout
	ok = ok and player.saciedade == 0.0  # sem comida na mochila: não há o que comer
	# salvar e reabrir guarda a fome
	player.save()
	var antes := player.saciedade
	player.saciedade = 0.0
	player.reload()
	print("COMIDA salva=", int(antes), " voltou=", int(player.saciedade))
	ok = ok and absf(player.saciedade - antes) < 5.0
	# o medidor come o alimento mais simples
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	player.loot.clear()
	player.add_loot("torta")
	player.add_loot("biscoito")
	player.saciedade = 0.0
	var comido: String = hud.fome.comer_algo()
	print("COMIDA medidor comeu=", comido, " restou=", player.loot.keys())
	ok = ok and comido == "biscoito" and player.loot.has("torta")
	# o que cai de cada bicho
	var cai := {}
	for bicho in ["lobo", "rato", "goblin", "esqueleto_guerreiro", "slime_verde", "aranha"]:
		var mt: Dictionary = Monster.TYPES.get(bicho, {})
		var qs: Array = Co.queda(bicho, str(mt.get("body", "humano")), false)
		cai[bicho] = qs[0] if not qs.is_empty() else "-"
	print("COMIDA queda=", cai)
	ok = ok and cai.lobo == "carne" and cai.rato == "queijo" and cai.esqueleto_guerreiro == "-" and cai.slime_verde == "-" and (cai.goblin == "pao" or cai.goblin == "biscoito")
	# padaria
	var berta: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Dona Berta"):
			berta = n
	player.loot.clear()
	player.gold = 100
	var dlg := NpcDialog.inst
	dlg.open(berta, player)
	dlg._comprar_comida("pao", 30)
	dlg._comer_aqui("queijo", 45)
	dlg._comprar_comida("ensopado", 220)
	player._come_cd = 0.0
	print("COMIDA padaria ouro=", player.gold, " bolsa=", player.loot, " saciedade=", int(player.saciedade))
	ok = ok and player.gold == 25 and player.loot.get("pao", 0) == 1 and not player.loot.has("ensopado") and player.alimentado()
	if "--teste-vercomida" in _test_args():
		player.gold = 5000
		player.add_loot("pao", 3)
		player.add_loot("carne", 2)
		player.saciedade = 700.0
		var painel: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n is EquipmentPanel)[0]
		dlg.close()
		painel.toggle()
		return
	dlg.close()
	print("COMIDA OK" if ok else "COMIDA FALHOU")
