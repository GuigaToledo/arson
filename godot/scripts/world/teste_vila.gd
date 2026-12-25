extends RefCounted
## --teste-vila[=classe]: faz o treinamento da Vila do Cais Velho inteiro, chamando as mesmas funções das oficinas, e confere cada passo.
## Com --saida=pasta tira fotos da vila e do quadro.

const Vila := preload("res://scripts/game/vila.gd")
static var falhas: Array = []


static func run(isl) -> void:
	var tree: SceneTree = isl.get_tree()
	var voc := "necromancer"
	var saida := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--teste-vila="):
			voc = str(a).get_slice("=", 1)
		if str(a).begins_with("--saida="):
			saida = str(a).get_slice("=", 1)
	await tree.create_timer(1.5).timeout
	Chars.create(3, str(Pilares.VOCACOES[voc].kit), "Novato", voc, {}, true)
	var pl = isl.player
	Chars.use(3)
	pl.classe = str(Pilares.VOCACOES[voc].kit)
	pl.bag = []
	pl.equipment.load_ids({})
	pl.xp = 0
	pl.level = 1
	pl.gold = 0
	pl.loot = {}
	pl.prof = {}
	pl._load()
	if pl.bag.is_empty():
		pl._bolsa_inicial()
	pl._recalc()
	load("res://scripts/world/vila_mundo.gd").chegar(isl)
	pl.reset_physics_interpolation()
	pl.camera.reset_smoothing()
	pl.immortal_t = 9999.0
	_ver(Vila.ativa(pl), "ativa")
	_ver(pl.bag.size() == 1 and pl.equipment.get_item(EquipSlot.Slot.MAIN_HAND) == null, "bolsa inicial %s" % [pl.bag])
	_ver(Rules.is_safe(pl.global_position), "chegada segura")
	var guia = load("res://scripts/ui/vila_guia.gd").new()
	guia.player = pl
	isl.add_child(guia)
	_mapa(isl)
	if saida != "":
		await _fotos(isl, saida, guia)
		tree.quit()
		return
	var ultimo := ""
	var voltas := 0
	while Vila.ativa(pl) and voltas < 90:
		voltas += 1
		var id := str(Vila.passo(pl).id)
		if id != ultimo:
			var al: Vector2 = Vila.alvo(pl, tree)
			print("VILA passo ", Vila.n_passo(pl) + 1, "/", Vila.total(pl), " ", id, " nivel=", pl.level, " alvo=", Iso.to_grid(al).round() if al != Vector2.INF else "-", " | ", Vila.frase(pl, Vila.passo(pl)))
			for k: String in ["quem", "bicho", "oficina", "rocha"]:
				if Vila.passo(pl).has(k):
					_ver(al != Vector2.INF and Vila.na_ilha(Iso.to_grid(al)), "seta do passo " + id)
			_ver(not Vila.frase(pl, Vila.passo(pl)).contains("{"), "tecla no texto de " + id)
			ultimo = id
		await _fazer(isl, pl, id, guia)
		await tree.create_timer(0.3).timeout
	_ver(not Vila.ativa(pl), "terminou (parou em %s)" % ultimo)
	_ver(pl.ferramentas.has("tut_set") and pl.ferramentas.has("tut_ferr"), "marcas da missão da cidade")
	_ver(not Vila.na_ilha(Iso.to_grid(pl.global_position)), "desembarcou na cidade %s" % Iso.to_grid(pl.global_position))
	_ver(load("res://scripts/game/tutorial.gd").npc_alvo(pl) == "Lira", "próxima missão é a Lira")
	_ver(pl.level >= 4, "nível final %d" % pl.level)
	print("VILA fim nivel=", pl.level, " ouro=", pl.gold, " vestido=", pl.equipment.to_ids().values().size(), " bolsa=", pl.usados(), "/", pl.espacos())
	print("VILA ERROS ", falhas)
	print("VILA %s %s" % [voc, "OK" if falhas.is_empty() else "FALHOU"])
	tree.quit()


static func _ver(certo: bool, o_que: String) -> void:
	if not certo:
		falhas.append(o_que)


## Tudo da vila se alcança a pé a partir da chegada?
static func _mapa(isl) -> void:
	var ini := Vector2i(Vila.ponto("chegada").floor())
	var visto := {ini: true}
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var q: Vector2i = fila.pop_back()
		for v: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not visto.has(q + v) and isl.map.walkable_grid(Vector2(q + v) + Vector2(0.5, 0.5)):
				visto[q + v] = true
				fila.append(q + v)
	var perdidos := []
	for grupo in ["npcs", "monsters", "rochas", "oficinas", "cardumes"]:
		for n in isl.get_tree().get_nodes_in_group(grupo):
			var g := Iso.to_grid(n.global_position)
			if not Vila.na_ilha(g) or (grupo == "rochas" and n.is_in_group("cardumes")):
				continue
			var perto := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					perto = perto or visto.has(Vector2i(g.floor()) + Vector2i(dx, dy))
			if not perto:
				perdidos.append([grupo, g])
	print("VILA chao=", visto.size(), " fora de alcance=", perdidos)
	_ver(visto.size() > 2500 and visto.size() < 9000, "ilha fechada pelo mar (%d)" % visto.size())
	_ver(perdidos.is_empty(), "coisas fora de alcance")
	var ofs := []
	for o in isl.get_tree().get_nodes_in_group("oficinas"):
		var g := Iso.to_grid(o.global_position)
		if Vila.na_ilha(g):
			for x: Array in ofs:
				_ver(g.distance_to(x[1]) > 1.1, "oficinas juntas: %s e %s" % [o.tipo, x[0]])
			ofs.append([o.tipo, g.snapped(Vector2(0.1, 0.1))])
	print("VILA oficinas ", ofs)


static func _fazer(isl, pl, id: String, guia) -> void:
	var tree: SceneTree = isl.get_tree()
	var Fe = load("res://scripts/game/ferraria.gd")
	var Ar = load("res://scripts/game/aranhas.gd")
	var Li = load("res://scripts/game/livros.gd")
	var Jo = load("res://scripts/game/joalheria.gd")
	var Ma = load("res://scripts/game/marcenaria.gd")
	var Co = load("res://scripts/game/coleta.gd")
	var r := ""
	match id:
		"andar":
			pl.global_position += Iso.to_screen(Vector2(1.6, 0)) - Iso.to_screen(Vector2.ZERO) if randi() % 2 == 0 else Iso.to_screen(Vector2(-1.6, 0)) - Iso.to_screen(Vector2.ZERO)
		"zoom":
			await tree.create_timer(0.3).timeout
			pl.set_zoom(Settings.zoom * 0.9)
		"tome", "fim": _falar(isl, "Mestre Tomé")
		"arma": pl.try_equip(ItemDB.get_item(str(pl.bag[0])))
		"mapa": _tecla(pl, "mapa")
		"ficha": _tecla(pl, "ficha")
		"menu":
			var k := InputEventKey.new()
			k.physical_keycode = KEY_ESCAPE
			k.pressed = true
			guia._input(k)
		"boneco", "magias":
			var b: Vector2 = Vila.alvo(pl, tree)
			pl.global_position = b + Vector2(90, 40)
			for m in tree.get_nodes_in_group("monsters"):
				if m.mtype == "boneco" and m.global_position == b:
					pl.foe = m
			pl.mp = pl.max_mp
			await tree.create_timer(1.3).timeout
			if id == "magias":
				pl.cds.clear()
				pl.cast_slot(0)
		"pocao":
			pl.hp = 1.0
			pl.mp = 0.0
			for k in ["hp", "mp"]:
				pl._pot_cd = 0.0
				pl.use_pot(k)
		"comer":
			pl._come_cd = 0.0
			pl.comer("pao")
		"esquiva": pl.esquivar()
		"ratos": Vila.matou(pl, "rato")
		"ataque": Vila.matou(pl, "bandido_novato")
		"sabio": pl.alternar_automacao()
		"ferr": _falar(isl, "Gonçalo")
		"lenha": pl.add_loot("tora_salgueiro")
		"minerio": pl.add_loot("min_cobre")
		"peixe": pl.add_loot("peixe_lambari")
		"assar": r = Co.assar(pl, load("res://scripts/world/cardume.gd").especie("lambari"), 1)
		"rede":
			var a = tree.get_nodes_in_group("monsters").filter(func(m): return m.mtype == "aranha_jovem" and Vila.na_ilha(Iso.to_grid(m.global_position)))[0]
			pl.global_position = a.global_position + Vector2(60, 20)
			a.take_damage(999999, pl)
			await tree.create_timer(0.2).timeout
			var fc: String = Ar.falta_capturar(pl, a)
			_ver(fc == "", "rede: " + fc)
			Ar.guardar(pl, 1)
		"teia": _abrir(isl, pl, "criadouro")
		"fundir": r = Fe.fundir(pl, "cobre", 2)
		"curtir": r = load("res://scripts/game/couro.gd").curtir(pl, 1, 2)
		"tecer": r = Ar.tecer(pl, 1, 2)
		"armadura":
			if pl.vocacao == "necromancer":
				for p in Fe.pecas(pl):
					r += Fe.forjar(pl, 1, p) + " "
			else:
				for p in Ar.pecas(pl):
					r += Ar.cortar(pl, 1, p) + " "
		"capa": r = Ar.cortar(pl, 1, Ar.pecas(pl)[0])
		"corpo": r = Fe.varinha(pl, 1) if pl.vocacao == "necromancer" else Ma.serrar(pl, 1)
		"foco": r = Jo.criar_foco(pl, 1, Vila.GEMA_DA[pl.vocacao])
		"junta": r = Ma.fazer(pl, 1, "metal" if pl.vocacao == "necromancer" else "madeira")
		"planta": r = Li.plantar(pl, 1, 0, 4)
		"papel": r = Li.prensar(pl, 1, 8)
		"livro": r = Li.montar(pl, 1)
		"joias":
			r = Jo.criar(pl, 1, false, [Vila.GEMA_DA[pl.vocacao]]) + " " + Jo.criar(pl, 1, true, [Vila.GEMA_DA[pl.vocacao]])
		"runa":
			var peca := str(Vila._pecas_feitas(pl).get("peito"))
			r = load("res://scripts/game/runas.gd").gravar(pl, peca, Vila.RUNA_DA[pl.vocacao], 1, 0)
		"vestir":
			for i in Vila._pecas_feitas(pl).values():
				pl.try_equip(ItemDB.get_item(str(i)))
		"barco":
			_falar(isl, "Raul")
			await tree.create_timer(0.3).timeout
			NpcDialog.inst._barco(true)
	if Vila.ativa(pl) and Vila.passo(pl).has("oficina") and id != "teia":
		var tipo := str(Vila.passo(pl).oficina)
		var of := tree.get_nodes_in_group("oficinas").filter(func(o): return o.tipo == tipo and Vila.na_ilha(Iso.to_grid(o.global_position)))
		_ver(not of.is_empty(), "sem oficina " + tipo)
	if r != "":
		print("VILA   ", r.strip_edges())
		_ver(not r.contains("Falta") and not r.contains("Sem espaço") and not r.contains("Não deu"), id + ": " + r)
	if NpcDialog.inst != null and NpcDialog.inst.is_open():
		NpcDialog.inst.close()


static func _tecla(pl, acao: String) -> void:
	Vila.evento(pl, acao)


static func _falar(isl, nome: String) -> void:
	for n in isl.get_tree().get_nodes_in_group("npcs"):
		if str(n.display_name).begins_with(nome):
			NpcDialog.inst.open(n, isl.player)
			return
	falhas.append("sem " + nome)


static func _abrir(isl, pl, tipo: String) -> void:
	for o in isl.get_tree().get_nodes_in_group("oficinas"):
		if o.tipo == tipo and Vila.na_ilha(Iso.to_grid(o.global_position)):
			o.abrir(pl)
			o.fechar()
			return
	falhas.append("sem oficina " + tipo)


static func _fotos(isl, pasta: String, guia) -> void:
	var tree: SceneTree = isl.get_tree()
	var pl = isl.player
	DirAccess.make_dir_recursive_absolute(pasta)
	DayNight.force = 0.3
	var lista := []
	for b in isl.predios.values():
		if str(b.id).begins_with("vila_"):
			lista.append([str(b.id), b.og + b.rect.size * Vector2(0.9, 0.55), 0.95])
	lista += [["praca", Vector2(418.5, 552.5), 0.62], ["norte", Vector2(418.5, 528), 0.55], ["hortas", Vector2(418.5, 572), 0.55], ["cais", Vector2(451, 545), 0.6]]
	pl.immortal_t = 0.0
	for f: Array in lista:
		if str(f[0]) == "norte":
			pl.cidade["vila"] = {"p": Vila.total(pl) - 3}
		pl.global_position = Iso.to_screen(f[1])
		pl.reset_physics_interpolation()
		Settings.zoom = f[2]
		pl.camera.zoom = Vector2.ONE * Settings.zoom_camera()
		if f[2] < 0.7:
			pl.camera.zoom = Vector2.ONE * float(f[2])
		pl.camera.reset_smoothing()
		guia.visible = str(f[0]) in ["praca", "norte"]
		await tree.create_timer(3.0).timeout
		tree.root.get_viewport().get_texture().get_image().save_jpg(pasta + "/" + f[0] + ".jpg", 0.85)
	print("VILAFOTO OK")
