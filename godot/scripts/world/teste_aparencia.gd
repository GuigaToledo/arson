extends RefCounted
## Teste (--teste-aparencia): cabelo, barba, raça, pele e elmo desenhados no jogador, em todas as escolhas da tela de criação, e o
## código curto da rede. Com --saida=<pasta>, fotografa uma grade de personagens (com janela).

const Arte := preload("res://scripts/equipment/conj_arte.gd")


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	var saida := ""
	var nv_conj := 75
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--nivel="):
			nv_conj = int(str(a).split("=")[1])
		if str(a).begins_with("--saida="):
			saida = str(a).split("=", true, 1)[1]
	await tree.create_timer(3.0).timeout
	var p: Player = ilha.player
	p.immortal_t = 9999.0
	var f := []
	var ve := func(ok: bool, o_que: String) -> void:
		print("AP %s: %s" % ["ok" if ok else "ERRO", o_que])
		if not ok:
			f.append(o_que)
	var espera := func(s: float) -> void: await tree.create_timer(s).timeout
	# rede: ida e volta de todas as escolhas, e lixo vira o padrão
	var ruins := 0
	for raca in Aparencia.opcoes("raca"):
		for campo in ["pele", "cabelo", "cor_cabelo", "barba", "olhos", "elmo"]:
			for o in Aparencia.opcoes(campo, raca.id):
				var a := Aparencia.valida({"raca": raca.id, campo: o.id})
				if Aparencia.ler(Aparencia.codigo(a)) != a or Aparencia.codigo(a).length() > 24:
					ruins += 1
	ve.call(ruins == 0, "código da rede vai e volta igual")
	ve.call(Aparencia.ler("99.x.-3.;;") == Aparencia.valida({}), "código estragado vira o padrão")
	for s in EquipSlot.all():
		p.equipment.unequip(s)
	var v: CharacterVisual = p.visual
	Aparencia.aplicar(v, {"raca": "humano", "cabelo": "longo", "cor_cabelo": "ruivo", "barba": "cheia", "pele": "clara"})
	await espera.call(1.5)
	var ap = v.aparencia
	ve.call(ap != null and ap._sp.size() == 3, "cabelo longo e barba montados (%d folhas)" % (ap._sp.size() if ap != null else 0))
	var mostra := func() -> Array: return ap._sp.keys().filter(func(k): return ap._sp[k].visible)
	ve.call(mostra.call().size() == 3, "aparecem: %s" % str(mostra.call()))
	ve.call(v.layers[-1]._sprite.material != null, "a pele tem a máscara do corpo")
	var falta := []
	for d: String in Actor.SPRITE_DIRS:
		for an in ["idle", "walk", "run", "cast", "damage", "death", "cast_walk", "cast_run", "mine", "sit", "craft", "collect", "chop", "saw"]:
			v.tick(1.0, d, an, 100.0)
			for k in ap._sp:
				if not ap._sp[k].visible:
					falta.append("%s %s %s" % [k, an, d])
			if v.layers[-1]._sprite.material == null:
				falta.append("pele %s %s" % [an, d])
	ve.call(falta.is_empty(), "todas as animações e direções %s" % str(falta.slice(0, 6)))
	v.tick(1.0, "S", "idle", 0.0)
	ve.call(ap._sp.longo_tras.get_index() < v.layers[-1].get_index() and ap._sp.longo_topo.get_index() > v.layers[-1].get_index(), "de frente, as costas do cabelo ficam atrás do corpo")
	var elmo: EquipmentItem = null
	for it: EquipmentItem in ItemDB.for_slot(EquipSlot.Slot.HEAD):
		if elmo == null:
			elmo = it
	if elmo != null:
		p.equipment.equip(elmo)
		v.tick(1.0, "S", "idle", 0.0)
		ve.call(mostra.call().is_empty() and v.layers[EquipSlot.Slot.HEAD].visible, "com elmo o cabelo some")
		Aparencia.aplicar(v, {"raca": "humano", "cabelo": "longo", "elmo": "esconder"})
		v.tick(1.0, "S", "idle", 0.0)
		ve.call(mostra.call().size() >= 1 and not v.layers[EquipSlot.Slot.HEAD].visible, "elmo escondido: o cabelo volta")
		p.equipment.unequip(EquipSlot.Slot.HEAD)
	for raca in Aparencia.opcoes("raca"):
		Aparencia.aplicar(v, {"raca": raca.id})
		await espera.call(0.7)
		v.tick(1.0, "S", "idle", 0.0)
		ve.call(ap._sp.size() == (raca.pecas as Array).size(), "%s: %d peças da raça" % [raca.nome, ap._sp.size()])
	# esconder peça por peça: some do corpo, os atributos ficam, vai pela rede e volta
	var antes_ids: Dictionary = p.equipment.to_ids()
	for pc in ItemDB.Classe.PECAS:
		var pe: EquipmentItem = ItemDB.get_item("classe.1.necromancer.%s" % pc)
		if pe != null:
			p.equipment.equip(pe)
	await espera.call(2.0)
	var soma := str(p.equipment.total_stats())
	for s: int in Aparencia.OCULTAVEIS:
		if p.equipment.get_item(s) == null:
			continue
		p.aparencia = Aparencia.esconder(p.aparencia, s, true)
		Aparencia.aplicar(v, p.aparencia)
		v.tick(1.0, "S", "idle", 0.0)
		var so_ela: bool = v.layers.keys().all(func(k): return k == -1 or k == v.CAPE_FRONT or (v.layers[k].visible == (k != s and v.layers[k].item != null)))
		ve.call(so_ela and v.conjunto == null or s in [EquipSlot.Slot.MAIN_HAND, EquipSlot.Slot.OFF_HAND, EquipSlot.Slot.BACKPACK] and not v.layers[s].visible, "%s escondida, o resto à vista" % EquipSlot.slot_name(s))
		ve.call(Aparencia.ler(Aparencia.codigo(p.aparencia)) == p.aparencia and str(p.equipment.total_stats()) == soma, "%s: atributos e rede" % EquipSlot.slot_name(s))
		p.aparencia = Aparencia.esconder(p.aparencia, s, false)
		Aparencia.aplicar(v, p.aparencia)
		v.tick(1.0, "S", "idle", 0.0)
	# a folha inteira tem a pele pintada: só serve para quem tem a pele de referência
	for raca_pele: Array in [["humano", "parda", true], ["humano", "escura", false], ["morto_vivo", "palida", false]]:
		var ap2: Dictionary = p.aparencia.duplicate(true)
		ap2.raca = raca_pele[0]
		ap2.pele = raca_pele[1]
		Aparencia.aplicar(v, ap2)
		v.tick(1.0, "S", "idle", 0.0)
		ve.call((v._conj_nome != "") == raca_pele[2], "%s de pele %s: folha inteira = %s" % raca_pele)
	Aparencia.aplicar(v, p.aparencia)
	p.equipment.load_ids(antes_ids)
	# o boneco do inventário é o mesmo personagem
	p.aparencia = Aparencia.valida({"raca": "orc", "cabelo": "longo"})
	Aparencia.aplicar(v, p.aparencia)
	var inv = load("res://scripts/world/teste_vestir.gd")._acha(tree.root, "panel", "_bag_title")
	inv.toggle()
	await espera.call(0.6)
	ve.call(inv._boneco._vis != null and inv._boneco._vis.aparencia != null and inv._boneco._vis.aparencia.a == p.aparencia, "o inventário mostra a aparência")
	if saida != "":
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg(saida + "/inventario.jpg", 0.93)
	inv.toggle()
	# "Mudar aparência" do menu: abre, troca e guarda
	var E = load("res://scripts/ui/espelho.gd")
	E.abrir(ilha, p)
	await espera.call(0.4)
	var esp = ilha.get_children().filter(func(c): return c.get_script() == E)[0]
	esp._raca("orc")
	esp._sortear()
	await espera.call(0.8)
	if saida != "":
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg(saida + "/espelho.jpg", 0.93)
	var quer: Dictionary = Aparencia.valida(esp._a)
	esp._aplicar()
	await espera.call(0.4)
	ve.call(quer.raca == "orc" and p.aparencia == quer and Chars.info(Chars.slot).aparencia == quer and p.visual.aparencia.a == quer, "mudar aparência veste e guarda")
	if saida != "":
		for conj in ["arcanista", "druida", "necromancer"]:
			for pc in ItemDB.Classe.PECAS:
				var peca: EquipmentItem = ItemDB.get_item("classe.%d.%s.%s" % [nv_conj, conj, pc])
				if peca != null:
					p.equipment.equip(peca)
			await espera.call(3.0)
			for modo in ["mostrar", "esconder"]:
				Aparencia.aplicar(p.visual, {"raca": "elfo", "cabelo": "longo", "cor_cabelo": "ruivo", "barba": "curta", "elmo": modo})
				await espera.call(1.2)
				await RenderingServer.frame_post_draw
				var im: Image = ilha.get_viewport().get_texture().get_image()
				im.get_region(Rect2i(im.get_width() / 2 - 160, im.get_height() / 2 - 200, 320, 300)).save_png("%s/vest_%s_%s.png" % [saida, conj, modo])
		await _fotos(ilha, saida)
	print("APARENCIA %s" % ("OK" if f.is_empty() else "FALHOU " + str(f)))
	tree.quit()


static func _fotos(ilha, saida: String) -> void:
	var tree: SceneTree = ilha.get_tree()
	var tela := CanvasLayer.new()
	tela.layer = 120
	ilha.add_child(tela)
	var fundo := ColorRect.new()
	fundo.color = Color(0.30, 0.33, 0.29)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(fundo)
	var vis := []
	var racas := Aparencia.opcoes("raca")
	var cab := Aparencia.opcoes("cabelo")
	var cores := Aparencia.opcoes("cor_cabelo")
	var barbas := Aparencia.opcoes("barba")
	for l in racas.size():
		for c in cab.size():
			var b := Node2D.new()
			b.position = Vector2(60 + c * 118, 150 + l * 148)
			b.scale = Vector2.ONE * 1.25
			tela.add_child(b)
			var eq := EquipmentComponent.new()
			b.add_child(eq)
			var x := CharacterVisual.new()
			x.body_item = Actor.sprite_body(Actor.CORPO_BASE)
			x.is_main = true
			x.retrato = true
			b.add_child(x)
			x.setup(eq)
			var peles := Aparencia.opcoes("pele", racas[l].id)
			Aparencia.aplicar(x, {"raca": racas[l].id, "pele": peles[c % peles.size()].id, "cabelo": cab[c].id, "cor_cabelo": cores[(c + l * 3) % cores.size()].id, "barba": barbas[(c + l) % barbas.size()].id,
				"olhos": Aparencia.opcoes("olhos")[(c + l) % 7].id})
			vis.append(x)
	await tree.create_timer(2.0).timeout
	for d: String in Actor.SPRITE_DIRS:
		for x in vis:
			x.tick(1.0, d, "idle", 0.0)
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/apar_%s.jpg" % [saida, d], 0.93)
	# de perto: cada cabelo nas 8 direções, 4 por foto
	for x in vis:
		x.get_parent().queue_free()
	for c0 in range(1, cab.size(), 4):
		var linha := []
		for c in range(c0, mini(c0 + 4, cab.size())):
			for k in Actor.SPRITE_DIRS.size():
				var b := Node2D.new()
				b.position = Vector2(64 + k * 128, 330 + (c - c0) * 190)
				b.scale = Vector2.ONE * 3.2
				tela.add_child(b)
				var eq := EquipmentComponent.new()
				b.add_child(eq)
				var x := CharacterVisual.new()
				x.body_item = Actor.sprite_body(Actor.CORPO_BASE)
				x.is_main = true
				x.retrato = true
				b.add_child(x)
				x.setup(eq)
				Aparencia.aplicar(x, {"raca": "humano", "cabelo": cab[c].id, "cor_cabelo": cores[1 + c % 4].id, "barba": barbas[0].id})
				b.z_index = c - c0
				linha.append([x, Actor.SPRITE_DIRS[k]])
		await tree.create_timer(1.2).timeout
		for y in linha:
			y[0].tick(1.0, y[1], "idle", 0.0)
		await RenderingServer.frame_post_draw
		ilha.get_viewport().get_texture().get_image().save_jpg("%s/cab_%02d.jpg" % [saida, c0], 0.93)
		for y in linha:
			y[0].get_parent().queue_free()
	# o morto-vivo (esqueleto): sem roupa, só túnica e calça, e os três conjuntos inteiros, nas 8 direções; depois em movimento
	var trajes := [[], [], ["classe.1.arcanista.peito", "classe.1.arcanista.pernas"]]
	for v in ["arcanista", "druida", "necromancer"]:
		trajes.append(["cabeca", "peito", "ombros", "maos", "pernas", "pes", "capa"].map(func(q): return "classe.1.%s.%s" % [v, q]))
	var ossos := []
	for l in trajes.size():
		for k in Actor.SPRITE_DIRS.size():
			var b := Node2D.new()
			b.position = Vector2(60 + k * 125, 235 + (l % 3) * 240)
			b.scale = Vector2.ONE * 2.4
			tela.add_child(b)
			var eq := EquipmentComponent.new()
			b.add_child(eq)
			var x := CharacterVisual.new()
			x.body_item = Actor.sprite_body(Actor.CORPO_BASE)
			x.is_main = true
			x.retrato = true
			b.add_child(x)
			for id: String in trajes[l]:
				var it: EquipmentItem = ItemDB.get_item(id)
				if it != null:
					eq.equip(it)
			x.setup(eq)
			Aparencia.aplicar(x, {"raca": "morto_vivo", "pele": ["palida", "esverdeada", "osso"][l % 3], "cabelo": "longo" if l == 1 else "nenhum"})
			ossos.append([b, x, Actor.SPRITE_DIRS[k], l])
	await tree.create_timer(6.0).timeout
	for an in ["idle", "walk", "cast", "death", "sit", "mine"]:
		for parte in (2 if an in ["idle", "walk"] else 1):
			for o in ossos:
				o[0].visible = int(o[3]) / 3 == parte
				for i in 5:
					o[1].tick(1.0 / 12.0, o[2], an, 100.0)
			await RenderingServer.frame_post_draw
			ilha.get_viewport().get_texture().get_image().save_jpg("%s/osso_%s_%d.jpg" % [saida, an, parte], 0.93)
	tela.queue_free()
