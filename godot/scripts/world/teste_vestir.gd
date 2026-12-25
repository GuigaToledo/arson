extends RefCounted
## Teste (--teste-vestir): os conjuntos por classe (equipment/item_classe.gd). Confere os itens de todos os níveis publicados, o
## começo de um personagem novo, a folha única, as camadas soltas, a loja e a mochila. Com janela e --saida=<pasta>, fotografa as
## 8 direções de cada animação. --classe=necromancer e --nivel=25 escolhem um só. Imprime "VESTIR OK" ou o que falhou.

const C := preload("res://scripts/equipment/item_classe.gd")
const ANIMS := ["idle", "walk", "run", "cast", "mine", "collect", "damage", "death"]


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	var classes := ["necromancer", "arcanista", "druida"]
	var so_nivel := 0
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		elif str(a).begins_with("--classe="):
			classes = [str(a).split("=")[1]]
		elif str(a).begins_with("--nivel="):
			so_nivel = int(str(a).split("=")[1])
	await tree.create_timer(2.0).timeout
	var p: Player = ilha.player
	var falhas := []
	p.photo_mode = true
	# só interessa a roupa: Grande Sábio e invocações desligados, missões recolhidas
	for k: String in ["alvo", "ataque", "sabio", "cura", "summon_auto", "summon_agressivo"]:
		Settings.auto[k] = false
	Settings.missoes_fechadas = true
	p.immortal_t = 1.0e9
	p.global_position = Iso.to_screen(WorldMap.CAMPO_MEIO)
	p.camera.position_smoothing_enabled = false
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 40.0:
			m.global_position += Vector2(9000, 0)
	for voc: String in classes:
		var niveis: Array = C.niveis(voc)
		if niveis.is_empty():
			falhas.append("%s sem conjunto" % voc)
		for nv: int in niveis:
			for id: String in C.kit(nv, voc):
				var it := ItemDB.get_item(id)
				if it == null or it.display_name == "" or it.stats.is_empty() or (nv != 10 and ItemSlot.icon_tex(id) == null) or it.level_req != nv:
					falhas.append("item ruim: " + id)
				elif p.Runas.base_de(id) == "":
					falhas.append("sem base: " + id)
		# personagem novo
		Chars.delete(4)
		Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste " + voc, voc)
		Chars.use(4)
		p.classe = str(Chars.info(4).classe)
		p.reload()
		p.bag = []
		p._bolsa_inicial()
		p._recalc()
		if p.equipment.all().size() != 12 or C.completos(p.equipment) != [[1, voc, 12, 12]]:
			falhas.append("%s novo veste %d peças: %s" % [voc, p.equipment.all().size(), C.completos(p.equipment)])
		if p.espacos() != p.Mochilas.espacos(p.mochila):
			falhas.append("mochila não deu espaços: %d" % p.espacos())
		for x: String in C.kit(1, voc):
			if p.de_outro_elemento(ItemDB.get_item(x)):
				falhas.append("alheio para a própria classe: " + x)
		var de_outra: EquipmentItem = ItemDB.get_item(C.id_de(1, "druida" if voc != "druida" else "arcanista", "peito"))
		if p.try_equip(de_outra) or not p.de_outro_elemento(de_outra):
			falhas.append("%s vestiu peça de outra classe" % voc)
		var melhores: Dictionary = p.melhores_equipamentos()
		if melhores.size() < 11:
			falhas.append("equipar melhores achou só %d" % melhores.size())
		for nv: int in ([so_nivel] if so_nivel > 0 else niveis):
			if nv == 10 and not C.Arte.existe("%s_10" % voc):
				continue      # ainda com o desenho antigo
			p.level = maxi(p.level, nv)
			for id: String in C.kit(nv, voc):
				if not p.bag.has(id):
					p.bag.append(id)
				if not p.try_equip(ItemDB.get_item(id)):
					falhas.append("não vestiu " + id)
			var ok := await _espera(tree, func(): return p.visual.conjunto != null and p.visual.conjunto == C.Arte.folha("%s_%d/completo" % [voc, nv]), 60.0)
			if not ok:
				falhas.append("%s %d: a folha inteira não chegou" % [voc, nv])
				continue
			var corpo: EquipLayer = p.visual.layers[-1]
			if (corpo.item != p.visual.conjunto and p.visual.armadura == null) or p.visual.layers[EquipSlot.Slot.CHEST]._lay_spr != null:
				falhas.append("%s %d: camadas repetidas (corpo certo=%s, inteiro=%d, peito=%s)" % [voc, nv, corpo.item == p.visual.conjunto, p.visual.layers[EquipSlot.Slot.CHEST].inteiro, p.visual.layers[EquipSlot.Slot.CHEST]._veio])
			for s: int in [EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND, EquipSlot.Slot.BACKPACK]:
				if not await _espera(tree, func(): return str(p.visual.layers[s]._veio).begins_with("conj:"), 20.0):
					falhas.append("%s %d: sem desenho em %s" % [voc, nv, EquipSlot.slot_name(s)])
			if saida != "":
				await _fotos(ilha, p, saida, "%s_%d" % [voc, nv], ANIMS)
			# tira o peito: voltam as peças soltas, na folha própria de cada uma
			p.equipment.unequip(EquipSlot.Slot.CHEST)
			if p.visual.conjunto != null:
				falhas.append("%s %d: sem o peito continua a folha inteira" % [voc, nv])
			for s: int in [EquipSlot.Slot.HEAD, EquipSlot.Slot.SHOULDERS, EquipSlot.Slot.HANDS, EquipSlot.Slot.LEGS, EquipSlot.Slot.FEET, EquipSlot.Slot.CAPE]:
				if not await _espera(tree, func(): return str(p.visual.layers[s]._veio).begins_with("conj:"), 20.0):
					falhas.append("%s %d: sem peça solta em %s" % [voc, nv, EquipSlot.slot_name(s)])
			if saida != "":
				await _fotos(ilha, p, saida, "%s_%d_solto" % [voc, nv], ["idle", "walk", "cast"])
			p.equipment.equip(ItemDB.get_item(C.id_de(nv, voc, "peito")))
			await _espera(tree, func(): return p.visual.conjunto != null, 10.0)
			if p.visual.conjunto == null:
				falhas.append("%s %d: a folha inteira não voltou" % [voc, nv])
		print("VESTIR %s níveis=%s vida=%d mana=%d defesa=%s magia=%s" % [voc, niveis, p.max_hp, p.max_mp, p.gear().get("defesa"), p.gear().get("magia")])
		if saida != "":
			var painel = _acha(tree.root, "panel", "_bt_mochila")
			if painel != null:
				painel.toggle() if painel.has_method("toggle") else painel.open()
				await tree.create_timer(1.2).timeout
				await _foto(tree, saida + "/painel_%s.png" % voc)
				painel.toggle() if painel.has_method("toggle") else painel.close()
			else:
				print("VESTIR painel não achado")
	# painel das missões: aberto e recolhido
	var qh = tree.get_first_node_in_group("quests_hud")
	if qh != null:
		for fechada: bool in [false, true]:
			Settings.missoes_fechadas = not fechada
			qh.recolher()
			await tree.create_timer(0.6).timeout
			var vis: int = qh.botoes.values().filter(func(b): return b.visible).size()
			if not qh.cabeca.visible or (vis > 0) == fechada:
				falhas.append("missões recolhidas=%s mostra %d quadros" % [fechada, vis])
			if saida != "":
				await _foto(tree, saida + "/missoes_%s.png" % ("fechadas" if fechada else "abertas"))
	else:
		falhas.append("painel de missões não achado")
	print("VESTIR OK" if falhas.is_empty() else "VESTIR FALHOU: " + " | ".join(falhas))
	tree.quit()


static func _acha(n: Node, a: String, b: String) -> Node:
	if a in n and b in n:
		return n
	for f in n.get_children():
		var r := _acha(f, a, b)
		if r != null:
			return r
	return null


static func _espera(tree: SceneTree, pronto: Callable, limite: float) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000.0)
	while not pronto.call():
		if Time.get_ticks_msec() > fim:
			return false
		await tree.process_frame
	return true


static func _foto(tree: SceneTree, arq: String) -> void:
	await RenderingServer.frame_post_draw
	tree.root.get_texture().get_image().save_png(arq)


## Uma foto por animação, com 8 bonecos vestidos como o jogador (uma direção cada) em dois quadros diferentes.
static func _fotos(ilha, p: Player, saida: String, nome: String, anims: Array) -> void:
	var tree: SceneTree = ilha.get_tree()
	var bonecos := []
	var meio := p.global_position
	p.visible = false
	for k in p.summons.keys():
		if is_instance_valid(p.summons[k]):
			p.summons[k].queue_free()
		p.summons.erase(k)
	var telas: Array = ilha.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande") and n.visible)
	for t in telas:
		t.visible = false
	p.camera.zoom = Vector2.ONE * 0.92
	load("res://scripts/world/day_night.gd").force = 0.35      # meio-dia, céu limpo
	Weather.inst.forcar(0)
	await tree.create_timer(4.0).timeout
	for li in anims.size():
		for d in 8:
			var raiz := Node2D.new()
			var eq := EquipmentComponent.new()
			raiz.add_child(eq)
			var v := CharacterVisual.new()
			v.body_item = Actor.sprite_body(Actor.CORPO_BASE)
			v.is_main = true
			v.retrato = true
			raiz.add_child(v)
			ilha.entities.add_child(raiz)
			raiz.global_position = meio + Vector2(-560 + d * 150, -200 + (li % 4) * 150)
			raiz.visible = li < 4
			eq.load_ids(p.equipment.to_ids())
			v.setup(eq)
			bonecos.append([raiz, v, Actor.SPRITE_DIRS[d], str(anims[li]), li])
	for b in bonecos:
		await _espera(tree, func(): return p.visual.conjunto == null or b[1].conjunto != null, 10.0)
	for parte in int(ceil(anims.size() / 4.0)):
		for b in bonecos:
			b[0].visible = int(b[4]) / 4 == parte
		for i in 6:
			for b in bonecos:
				b[1].tick(1.0 / 12.0, b[2], b[3], 100.0)
			await tree.process_frame
		await _foto(tree, saida + "/%s_%d.png" % [nome, parte])
	for b in bonecos:
		b[0].queue_free()
	p.visible = true
	for t in telas:
		t.visible = true
	p.camera.zoom = Vector2.ONE * Settings.ZOOM_MIN
