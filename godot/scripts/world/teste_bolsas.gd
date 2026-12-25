extends RefCounted
## Teste (--teste-bolsas): as 50 missões de chefe dão bolsas certas nas três classes (nome, ícone, espaços, desenho e efeito) e a
## bolsa vestida acompanha a missão. Com --saida=<pasta> e --bolsas=necromancer:260,druida:20, fotografa cada uma nas costas.

const Mochilas := preload("res://scripts/game/mochilas.gd")
const BolsaFx := preload("res://scripts/character/bolsa_fx.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	var quais := []
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
		if str(a).begins_with("--bolsas="):
			quais = Array(str(a).split("=")[1].split(","))
	await tree.create_timer(3.0).timeout
	var C = ItemDB.Classe
	var p: Player = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("BO %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	for voc: String in C.ESTILOS:
		var nomes := {}
		var ruins := []
		var antes := 0
		for ordem in range(0, Mochilas.QUANTAS + 1):
			var it: EquipmentItem = Mochilas.item(ordem, voc)
			var n: int = C.nivel_da_bolsa(ordem, voc)
			if it == null or it.slot != EquipSlot.Slot.BACKPACK or C.icone(String(it.id)) == null or it.level_req > maxi(1, ordem * 10) or not C.Arte.existe(C.conjunto(String(it.id))) or n < antes:
				ruins.append(ordem)
				continue
			antes = n
			nomes[it.display_name] = true
			if ordem * 10 - n > 5 and ordem > 0:
				ruins.append("%d usa a de %d" % [ordem * 10, n])
		ve.call(ruins.is_empty(), "%s: %d bolsas diferentes; faltam %s" % [voc, nomes.size(), str(ruins)])
	ve.call(C.partes("classe.20.druida.peito").is_empty() and C.partes("classe.15.druida.mochila").is_empty() and not C.partes("classe.20.druida.mochila").is_empty(), "só a bolsa tem os níveis das missões")
	if not C.ESTILOS.has(p.vocacao):
		p.vocacao = "necromancer"
	var voc_p: String = p.vocacao
	for o in [0, 2, 26, 50]:
		p.mochila = o
		p.vestir_mochila()
		var it: EquipmentItem = p.equipment.get_item(EquipSlot.Slot.BACKPACK)
		ve.call(it != null and String(it.id) == C.id_de(C.nivel_da_bolsa(o, voc_p), voc_p, "mochila") and p.espacos() >= Mochilas.espacos(o), "missão %d veste %s" % [o, it.display_name if it != null else "nada"])
	await tree.create_timer(3.0).timeout
	var camada: EquipLayer = p.visual.layers[EquipSlot.Slot.BACKPACK]
	ve.call(camada._fx != null and camada._fx.nivel == 500, "a de nível 500 tem os efeitos")
	for d: String in Actor.SPRITE_DIRS:
		for an in ["idle", "run", "cast", "sit", "death"]:
			p.visual.tick(1.0, d, an, 100.0)
	if saida != "":
		await _fotos(ilha, saida, quais)
	print("BOLSAS %s" % ("OK" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()


static func _fotos(ilha, saida: String, quais: Array) -> void:
	var tree: SceneTree = ilha.get_tree()
	var C = ItemDB.Classe
	var tela := CanvasLayer.new()
	tela.layer = 120
	ilha.add_child(tela)
	var fundo := ColorRect.new()
	fundo.color = Color(0.17, 0.18, 0.19)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(fundo)
	Settings.level_now = 10
	var vis := []
	var dirs := ["N", "NW", "E", "S"]
	for i in quais.size():
		var voc := str(quais[i]).get_slice(":", 0)
		var nv := int(str(quais[i]).get_slice(":", 1))
		for k in dirs.size():
			var b := Node2D.new()
			b.position = Vector2(60 + (i % 3) * 310 + k * 72, 165 + (i / 3) * 165)
			b.scale = Vector2.ONE * 1.5
			tela.add_child(b)
			var eq := EquipmentComponent.new()
			b.add_child(eq)
			var x := CharacterVisual.new()
			x.body_item = Actor.sprite_body(Actor.CORPO_BASE)
			x.is_main = true
			x.retrato = true
			b.add_child(x)
			x.setup(eq)
			var n: int = C.nivel_para(nv, voc)
			for pc in C.ARMADURA:
				eq.equip(ItemDB.get_item(C.id_de(n, voc, pc)))
			eq.equip(ItemDB.get_item(C.id_de(nv, voc, "mochila")))
			vis.append([x, dirs[k], b])
	for t in 90:
		for v in vis:
			v[0].tick(0.05, v[1], "idle", 0.0)
		await tree.create_timer(0.05).timeout
	for foto in 3:
		for t in 14:
			for v in vis:
				v[0].tick(0.05, v[1], "idle" if foto == 0 else "run", 100.0)
				if foto == 2:
					v[2].position.x += 3.0
			await tree.create_timer(0.05).timeout
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/bolsas_%d.jpg" % [saida, foto], 0.93)
	tela.queue_free()
