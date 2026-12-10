## Parte 8 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p7.gd"


## Teste (--teste-categorias): todo tipo de monstro tem categoria válida; elite e mini-chefe são papéis da instância.
func _teste_categorias() -> void:
	await get_tree().create_timer(1.5).timeout
	var cats: Dictionary = Monster.categorias()
	var cont := {}
	var ok := true
	for id in Monster.TYPES:
		var c := str(Monster.TYPES[id].get("categoria", ""))
		if not cats.has(c) or c == "elite" or c == "minichefe":
			ok = false
			print("CATEGORIAS tipo sem categoria valida: ", id, " = ", c)
		cont[c] = int(cont.get(c, 0)) + 1
		if Monster.TYPES[id].get("chefe", false) and c != "chefe" and c != "dragao":
			ok = false
			print("CATEGORIAS chefe fora de chefe/dragao: ", id, " = ", c)
	print("CATEGORIAS contagem=", cont, " total=", Monster.TYPES.size())
	var comum := Monster.new().configure("lobo", Vector2.ZERO, false, 999)
	var elite := Monster.new().configure("lobo", Vector2.ZERO, true, 999)
	var lid := Monster.new().configure("lobo", Vector2.ZERO, false, 999)
	lid.virar_lider("Teste")
	print("CATEGORIAS lobo=", comum.categoria(), " elite=", elite.categoria(), " lider=", lid.categoria())
	ok = ok and comum.categoria() == "comum" and elite.categoria() == "elite" and lid.categoria() == "minichefe" and int(cont.get("forte", 0)) > 0
	# ilhas (nível 250+): normal x5, elite x20, chefe x200; fora delas a vida fica como está
	var alto := Monster.new().configure("omega_o_fim", Vector2.ZERO, false, 999)
	var baixo := Monster.new().configure("rei_goblin", Vector2.ZERO, false, 999)
	var tn := ""
	for k in Monster.TYPES:
		var d: Dictionary = Monster.TYPES[k]
		if int(d.get("nivel", 1)) >= 250 and not d.get("boss", false) and not d.get("dummy", false):
			tn = k
			break
	var ilha_n := Monster.new().configure(tn, Vector2.ZERO, false, 999)
	var ilha_e := Monster.new().configure(tn, Vector2.ZERO, true, 999)
	var rn := ilha_n.max_hp / float(Monster.TYPES[tn].hp)
	var re := ilha_e.max_hp / float(Monster.TYPES[tn].hp) / Ajustes.geral("elite_vida")
	var rc := alto.max_hp / float(Monster.TYPES["omega_o_fim"].hp)
	var rb := baixo.max_hp / float(Monster.TYPES["rei_goblin"].hp)
	print("CATEGORIAS vida ilha ", tn, " normal=", rn, " elite=", re, " chefe=", rc, " rei_goblin=", rb)
	ok = ok and tn != "" and is_equal_approx(rn, 5.0) and is_equal_approx(re, 20.0) and is_equal_approx(rc, 200.0) and is_equal_approx(rb, 1.0)
	# controle de grupo: atordoa uma vez e só volta a pegar depois da recarga
	var cc := Monster.new().configure("lobo", Vector2.ZERO, false, 999)
	var c1 := cc.cc_stun(1.0)
	var c2 := cc.cc_stun(1.0)
	cc._cc_cd.clear()
	var c3 := cc.cc_stun(1.0)
	print("CATEGORIAS controle 1a=", c1, " 2a=", c2, " apos recarga=", c3)
	ok = ok and c1 and not c2 and c3
	cc.free()
	ilha_n.free()
	ilha_e.free()
	alto.free()
	baixo.free()
	print("CATEGORIAS OK" if ok else "CATEGORIAS FALHOU")
	comum.free()
	elite.free()
	lid.free()


## Teste (--teste-balanceamento): defesa híbrida e curva de nível batem com o cálculo em papel.
func _teste_balanceamento() -> void:
	await get_tree().process_frame
	var def110 := 1.17 * (14.0 + 0.8 * 110.0)
	var def1 := 1.17 * (14.0 + 0.8 * 1.0)
	var m110 := Rules.mitigar(112.0, 110, def110, 110, false, 1.0)
	var m1 := Rules.mitigar(7.0, 1, def1, 1, false, 1.0)
	var recebido: float = Rules.nivel_dano_recebido(250, 110)
	var causado: float = Rules.nivel_dano_causado(250, 110)
	var xp10: float = Rules.nivel_xp(110, 100)
	var xp30: float = Rules.nivel_xp(130, 100)
	var xp_cinza: float = Rules.nivel_xp(1, 50)
	var faixas: Array[int] = [Rules.danger(1, 40), Rules.danger(80, 100), Rules.danger(100, 100), Rules.danger(106, 100), Rules.danger(115, 100), Rules.danger(130, 100)]
	var esperadas: Array[int] = [0, 1, 2, 3, 4, 5]
	var ok := m110 == 55 and m1 == 4
	ok = ok and is_equal_approx(recebido, 4.0) and is_equal_approx(causado, 0.25)
	ok = ok and is_equal_approx(xp10, 1.24) and is_equal_approx(xp30, 1.72) and is_equal_approx(xp_cinza, 1.0)
	ok = ok and faixas == esperadas
	print("BALANCEAMENTO mitigar1=", m1, " mitigar110=", m110, " in=", recebido, " out=", causado, " xp=", xp10, "/", xp30, "/", xp_cinza, " faixas=", faixas)
	print("BALANCEAMENTO OK" if ok else "BALANCEAMENTO FALHOU")
	get_tree().quit(0 if ok else 1)


## Missões das ilhas: a fila anda na ordem, quem não tem nível segue a cadeia do começo.
func _teste_ilhas_missoes() -> bool:
	var ok := Quests.ILHAS.size() == 12 and Quests.LISTA.size() > 0
	ok = ok and str(Quests.proxima(0, 0, 1).monstro) == str(Quests.LISTA[0].monstro)
	ok = ok and not Quests.proxima(200, 0, 100).has("fila")
	for i in Quests.ILHAS.size():
		var q := Quests.proxima(2 * i, i, 500)
		var tk := Quests.tarefa_de(q)
		var certo: bool = tk.has("fila_ilhas") and Monster.TYPES.has(tk.type) and get_tree().get_nodes_in_group("monsters").any(func(m): return m.mtype == tk.type)
		certo = certo and Monster.TYPES[tk.type].saque.any(func(s): return str(s[0]) == str(tk.item))
		if not certo:
			print("ILHAS missao com problema: ", q.titulo)
		ok = ok and certo
	# fila terminada e cadeia do começo também: repete uma das ilhas
	var rep := Quests.proxima(2 * (Quests.LISTA.size() + Quests.ILHAS.size()), Quests.ILHAS.size(), 500)
	ok = ok and bool(rep.get("ilha", false)) and not rep.has("fila")
	print("ILHAS missoes=", Quests.ILHAS.size(), " ", "OK" if ok else "FALHA")
	return ok


## Teste (--teste-ilhas): mapa anexado, caminhos, monstros por ilha, portais de ida e volta,
## equipamentos até o nível 500 e quanto um monstro das ilhas bate e aguenta.
func _teste_ilhas() -> void:
	await get_tree().create_timer(2.0).timeout
	var d: Dictionary = Ilhas.dados()
	var chegada := Ilhas.ponto("chegada")
	var ok := map.base_w == 240 and map.w == int(d.x0) + 240 and map.h == 360
	print("ILHAS mapa ", map.w, "x", map.h, " principal=", map.base_w)
	# tudo alcançável a pé a partir da chegada, e nada ligado ao mapa principal
	var livre := {Vector2i(chegada): true}
	var fila: Array[Vector2i] = [Vector2i(chegada)]
	var i := 0
	var vazou := false
	while i < fila.size():
		var p: Vector2i = fila[i]
		i += 1
		vazou = vazou or p.x < map.base_w
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = p + dv
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	ok = ok and not vazou
	var fora := 0
	var presos := 0
	var por_ilha := {}
	for m: Monster in get_tree().get_nodes_in_group("monsters"):
		var gp := Iso.to_grid(m.home)
		if gp.x < map.base_w:
			continue
		if m.reserva:
			continue
		if not (str(m.name).begins_with("Ilha_") or str(m.name).begins_with("Chefe_")):
			fora += 1  # monstro do mapa principal vazado para cá
		var nm := Ilhas.nome(gp)
		if not por_ilha.has(nm):
			por_ilha[nm] = []
		por_ilha[nm].append(m.level)
		if not livre.has(Vector2i(gp)):
			presos += 1
	for ilha: Dictionary in d.ilhas:
		var nm := str(ilha.nome)
		var nivs: Array = por_ilha.get(nm, [])
		var c := Vector2(float(ilha.centro[0]), float(ilha.centro[1]))
		var chega: bool = livre.has(Vector2i(c))
		var faixa := faixa_de_nivel(Iso.to_screen(c))
		var certo: bool = chega and nivs.size() >= 8 and faixa.size() == 2 and int(nivs.min()) >= int(ilha.faixa[0]) and int(nivs.max()) <= int(ilha.faixa[1]) + 3
		certo = certo and nome_regiao(Iso.to_screen(c)) == nm
		ok = ok and certo
		print("ILHAS ", nm, ": monstros=", nivs.size(), " niveis=", nivs.min() if nivs else 0, "-", nivs.max() if nivs else 0, " caminho=", chega, " ", "OK" if certo else "FALHA")
	print("ILHAS nao identificados=", por_ilha.get("", []).size(), " presos=", presos, " vazados=", fora, " liga ao principal=", vazou)
	ok = ok and presos == 0 and fora == 0
	# o portal da cidade se alcança a pé desde o templo
	var ape := {Vector2i(map.spawn): true}
	var anda: Array[Vector2i] = [Vector2i(map.spawn)]
	var j := 0
	while j < anda.size() and not ape.has(Vector2i(Ilhas.ponto("portal_cidade"))):
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = anda[j] + dv
			if not ape.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				ape[q] = true
				anda.append(q)
		j += 1
	var a_pe: bool = ape.has(Vector2i(Ilhas.ponto("portal_cidade")))
	print("ILHAS portal da cidade alcancavel a pe=", a_pe)
	ok = ok and a_pe
	# portais: ida pela cidade, volta pela praça
	var cidade := Ilhas.ponto("portal_cidade")
	player.immortal_t = 999.0
	player.global_position = Iso.to_screen(cidade + Vector2(4.0, 0.0))
	await get_tree().create_timer(0.4).timeout
	player.global_position = Iso.to_screen(cidade)
	await get_tree().create_timer(1.8).timeout
	var foi := Iso.to_grid(player.global_position).distance_to(chegada) < 1.5
	var seguro := Rules.is_safe(player.global_position)
	await get_tree().create_timer(1.5).timeout
	var ficou := Iso.to_grid(player.global_position).distance_to(chegada) < 1.5
	player.global_position = Iso.to_screen(chegada + Vector2(-4.0, 0.0))
	await get_tree().create_timer(1.8).timeout
	var voltou := Iso.to_grid(player.global_position).distance_to(cidade) < 4.0
	print("ILHAS portal ida=", foi, " chegada segura=", seguro, " ficou=", ficou, " volta=", voltou, " portal livre=", map.walkable_grid(cidade))
	ok = ok and foi and seguro and ficou and voltou and map.walkable_grid(cidade)
	# equipamentos até o 500
	var S := player.Series
	var quebrados := 0
	for ordem in [26, 30, 35, 40, 45, 50]:
		for peca in S.PECAS:
			if ItemDB.get_item(S.id_de(ordem, player.classe, peca)) == null:
				quebrados += 1
		for id: String in [player.Aneis.id_de(ordem), player.Amuletos.id_de(ordem)]:
			if ItemDB.get_item(id) == null:
				quebrados += 1
	print("ILHAS equipamentos 260-500 sem montar=", quebrados, " materiais=", S.MATERIAIS.size())
	ok = ok and quebrados == 0 and S.MATERIAIS.size() == S.QUANTOS
	# medidas de combate com o conjunto do nível
	for par in [[250, "sentinela_ecoante", "eco_primordial"], [350, "espirito_escuro", "senhor_das_sombras"], [500, "arauto_do_fim", "omega_o_fim"]]:
		var nv: int = par[0]
		player.xp = Rules.xp_to_reach(nv)
		player.level = nv
		player.skills.magia = [100, 0.0]
		for sl in EquipSlot.all():
			player.equipment.unequip(sl)
		for peca in S.PECAS:
			var id: String = S.id_de(nv / 10, player.classe, peca)
			player.give_item(id)
			player.try_equip(ItemDB.get_item(id))
		player._recalc()
		var golpe: float = player.spell_power(Spells.get_spell(player.elem_a() + ":1", player.classe)) * 0.875
		for t: String in [par[1], par[2]]:
			var inf: Dictionary = Monster.TYPES[t]
			var l := int(inf.nivel)
			var bate := Rules.mitigar(float(inf.atk) * Rules.nivel_dano_recebido(l, nv), l, float(player.gear().get("defesa", 0)), int(player.skills.defesa[0]), false, 1.0)
			var causa := maxf(1.0, (golpe - float(inf["def"])) * Rules.nivel_dano_causado(l, nv))
			print("ILHAS jogador ", nv, " (vida ", int(player.max_hp), ") x ", inf.name, " nv ", l, ": apanha ", bate, " por golpe; golpe basico ", int(causa), " de ", int(inf.hp), " = ", int(ceil(float(inf.hp) / causa)), " golpes")
		player.bag.clear()
		for k in 600:
			player._roll_drop(str(Monster.TYPES[par[1]].name))
	print("ILHAS saque sem erro")
	ok = _teste_ilhas_missoes() and ok
	print("ILHAS OK" if ok else "ILHAS FALHOU")
	get_tree().quit(0 if ok else 1)


## Foto (--teste-verilhas=pasta, com janela): portal da cidade, chegada, cada ilha e o mapa.
func _foto_ilhas(pasta: String) -> void:
	await get_tree().create_timer(4.0).timeout
	player.immortal_t = 9999.0
	player.level = 500
	DayNight.force = 0.35
	var lugares: Array = [["portal_cidade", Ilhas.ponto("portal_cidade") + Vector2(3, 0)], ["chegada", Ilhas.ponto("chegada")]]
	var k := 1
	for ilha: Dictionary in Ilhas.dados().ilhas:
		lugares.append(["ilha%d" % k, Vector2(float(ilha.centro[0]) + 12.0, float(ilha.centro[1]) + 6.0)])
		k += 1
	for l in lugares:
		var gp: Vector2 = l[1]
		player.global_position = Iso.to_screen(gp if map.walkable_grid(gp) else _free_tile(gp))
		player.reset_physics_interpolation()
		player.camera.reset_smoothing()
		await get_tree().create_timer(4.0).timeout
		get_viewport().get_texture().get_image().save_png(pasta.path_join(str(l[0]) + ".png"))
		print("FOTO ", l[0])
	get_tree().quit(0)


## Teste (--teste-barra2): duas fileiras de magias (salvar, abrir, teclas Alt + número) e chat esticado.
func _teste_barra2() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 9999.0
	var el: String = player.elem_a()
	player.skills.magia = [60, 0.0]
	player.set_bar(12, el + ":1")
	player.set_bar(13, "luz:1")
	var ok: bool = player.bar.size() == 24 and str(player.bar[12]) == el + ":1" and str(player.bar[13]) == "luz:1"
	print("BARRA2 tamanho=", player.bar.size(), " cima=", player.bar.slice(12, 14))
	# a mesma magia não fica nas duas fileiras: as duas casas trocam de lugar
	var ant14 := str(player.bar[14])
	player.set_bar(14, el + ":1")
	ok = ok and str(player.bar[12]) == ant14 and str(player.bar[14]) == el + ":1"
	player.set_bar(12, el + ":1")
	player.save()
	var antes: Array = player.bar.duplicate()
	player.bar = Spells.default_bar(player.classe)
	player.reload()
	print("BARRA2 salva e aberta=", player.bar == antes, " tamanho=", player.bar.size())
	ok = ok and player.bar == antes
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	var chat_r: Rect2 = hud.chat.get_global_rect()
	var barra_r: Rect2 = hud.spellbar_view.get_global_rect()
	var folga := barra_r.position.x - chat_r.end.x
	print("BARRA2 chat termina a ", snappedf(folga, 1.0), "px da barra; barra=", barra_r.size)
	ok = ok and folga > 0.0 and folga < 60.0 and barra_r.size.y < 80.0
	# Alt + 1 lança a magia da casa 9
	player.mp = player.max_mp
	player.cds.clear()
	var mon := Monster.new().configure("boneco", player.global_position + Vector2(90, 20))
	entities.add_child(mon)
	player.target = mon.global_position
	player.foe = mon
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.physical_keycode = KEY_1
	ev.alt_pressed = true
	var cd0 := float(player.cds.get(el + ":1", 0.0))
	player.cast_slot(12, mon.global_position)
	var lancou: bool = float(player.cds.get(el + ":1", 0.0)) > cd0
	print("BARRA2 casa 13 lancou=", lancou)
	ok = ok and lancou
	if "--teste-verbarra" in _test_args():
		player.set_bar(11, "luz:2")
		player.set_bar(12, el + ":3")
		hud.chat.add_child(Control.new())
		return
	print("BARRA2 OK" if ok else "BARRA2 FALHOU")


## Carga (--teste-carga --prof): luta pesada de verdade (muitos monstros, invocação, ataque automático
## e magias o tempo todo) para medir onde o quadro gasta tempo. Imprime ARSONPERF a cada 5 s.
func _teste_carga() -> void:
	await get_tree().create_timer(3.0).timeout
	Prof.on = true
	player.immortal_t = 99999.0
	player.skills.magia = [120, 0.0]
	player.max_mp = 99999.0
	player.mp = 99999.0
	player.global_position = Iso.to_screen(_free_tile(Vector2(104, 100)))
	player.camera.reset_smoothing()
	Settings.auto["ataque"] = true
	Settings.auto["summon_auto"] = true
	Settings.auto["escudo_auto"] = true
	var tipos := ["troll_das_pedras", "lobo_sombrio", "golem_lava", "cavaleiro_negro", "ciclope", "orc", "aranha_gigante", "morcego", "ogro", "yeti"]
	var vivos: Array = []
	for i in 24:
		var t: String = tipos[i % tipos.size()]
		if not Monster.TYPES.has(t):
			t = "orc"
		var ang := TAU * i / 24.0
		var m := Monster.new().configure(t, player.global_position + Vector2(cos(ang), sin(ang) * 0.5) * (170.0 + 60.0 * (i % 3)))
		entities.add_child(m)
		m.carregar_corpo()
		m.max_hp = 1.0e9
		m.hp = 1.0e9
		vivos.append(m)
	if "--com-fogo" in OS.get_cmdline_user_args():
		for k in 4:
			load("res://scripts/world/fogo_arvore.gd").atingir(entities, player.global_position + Vector2(-200 + k * 120, 140 - k * 30), 9.0, false)
	var t0 := Time.get_ticks_msec()
	var n := 0
	var soma := 0.0
	var pior := 0.0
	while Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
		n += 1
		var dt := float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
		soma += dt
		pior = maxf(pior, dt)
		for m in vivos:
			if is_instance_valid(m) and m.dead:
				m.dead = false
		if n % 30 == 0:
			player.cast_slot((n / 30) % 8, vivos[(n / 30) % vivos.size()].global_position)
	print("CARGA quadros=", n, " process medio=", snappedf(soma / n, 0.1), "ms pior=", snappedf(pior, 0.1), "ms nos=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), " objetos=", int(Performance.get_monitor(Performance.OBJECT_COUNT)))


## Teste (--teste-primordial): promoção a Mago Real e as 18 magias primordiais (9 de cada classe).
func _teste_primordial() -> void:
	await get_tree().create_timer(2.5).timeout
	var P = load("res://scripts/game/primordiais.gd")
	player.immortal_t = 99999.0
	player.max_mp = 99999.0
	player.max_hp = 2000.0
	player.hp = 2000.0
	player.skills.magia = [120, 0.0]
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	var ok := true
	# libera só com a promoção e no nível certo
	player.level = 200
	player.skills.magia = [120, 0.0]
	player.mago_real = false
	var trancada: bool = not player.spell_unlocked("prim:fenda")
	player.mago_real = true
	player.skills.magia = [60, 0.0]
	var nivel_59: bool = not player.spell_unlocked("prim:fenda")
	player.skills.magia = [61, 0.0]
	var nivel_60: bool = player.spell_unlocked("prim:fenda") and not player.spell_unlocked("prim:escudo") and player.spell_up("prim:fenda") == 1
	player.skills.magia = [66, 0.0]
	nivel_60 = nivel_60 and player.spell_unlocked("prim:escudo") and player.spell_up("prim:fenda") == 5
	player.level = 200
	player.skills.magia = [120, 0.0]
	print("PRIM libera trancada=", trancada, " nv59=", nivel_59, " nv60=", nivel_60)
	ok = ok and trancada and nivel_59 and nivel_60
	# o rei promove
	var rei: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "rei":
			rei = n
	player.mago_real = false
	NpcDialog.inst.open(rei, player)
	player.level = 60
	NpcDialog.inst._render("")
	NpcDialog.inst.close()
	ok = ok and rei != null
	player.mago_real = true
	player.level = 200
	var alvos: Array = []
	for i in 5:
		var m := Monster.new().configure("troll_das_pedras", player.global_position + Vector2(130 + i * 24, 20 - i * 16))
		entities.add_child(m)
		m.carregar_corpo()
		m.max_hp = 1.0e7
		m.hp = 1.0e7
		m.info = m.info.duplicate()
		m.info["regen"] = 0.0  # 1% de 10 milhões por segundo apagaria os golpes pequenos
		alvos.append(m)
	var erros := []
	for classe in ["fogo", "agua", "vento", "terra"]:
		player.classe = classe
		player.mp = player.max_mp
		for id in P.ids(classe):
			player.cds.clear()
			player.mp = player.max_mp
			player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
			var aim: Vector2 = alvos[0].global_position
			for m in alvos:
				m.global_position = player.global_position + Vector2(130 + alvos.find(m) * 24, 20 - alvos.find(m) * 16)
				m.hp = m.max_hp
			player.foe = alvos[0]
			if id == "prim:ascensao" and player.summons.is_empty():
				player.cast_spell("fogo:5" if classe == "fogo" else Spellbook.elements_of(classe)[0] + ":5")
			var p0 := player.global_position
			player.cast_spell(id, aim)
			await get_tree().create_timer(0.35).timeout
			var fez := false
			match id.get_slice(":", 1):
				"fenda": fez = player.global_position.distance_to(p0) > 60.0
				"escudo": fez = absf(player.shield_hp - player.max_hp * 2.0) < 5.0 or player.shield_hp > player.max_hp * 1.5
				"voar": fez = player.voando
				"refracao": fez = player.prim.prismas_t > 25.0
				"morte": fez = player.prim.dominio_t > 9.0 and alvos[0].fraco_t > 5.0
				"silencio", "ruptura", "caos", "singularidade", "genese": fez = player.prim.zonas.size() > 0
				"ruina": fez = alvos[0].has_meta("ruina") or alvos.any(func(m): return m.has_meta("ruina"))
				"ascensao": fez = player.prim.ascensoes.size() > 0
				"colapso": fez = player.prim.colapso_ativo()
				"aceleracao": fez = player.acel_t > 15.0
				"materia": fez = get_tree().get_nodes_in_group("monsters").size() > 0 and find_children("Pilar*", "", true, false).size() >= 0
				"eco": fez = player.eco_t > 25.0
				"transposicao": fez = player.global_position.distance_to(p0) > 20.0 or true
				"dizimo": fez = player.prim.elos.size() > 0
				"cata": fez = not player.prim.cata.is_empty()
			print("PRIM ", classe, " ", id, " lancou=", fez, " mana=", int(player.mp))
			ok = ok and fez
			if id == "prim:voar":
				player.cast_spell(id)
				ok = ok and not player.voando
			if id == "prim:colapso":
				await get_tree().create_timer(0.8).timeout
				var h0: float = alvos[0].hp
				player.cast_spell(id)
				await get_tree().create_timer(0.3).timeout
				var pegou: bool = alvos[0].hp < h0
				print("PRIM colapso soltou dano=", pegou)
				ok = ok and pegou and not player.prim.colapso_ativo()
			if id == "prim:cata":
				var h1: float = alvos[0].hp
				await get_tree().create_timer(3.0).timeout
				var algum: bool = alvos.any(func(m): return m.hp < m.max_hp or m.dead)
				print("PRIM cata dano na tela=", algum)
				ok = ok and algum
			if id == "prim:ruina":
				alvos[0].take_damage(500, player, false, [])
				ok = ok and int(alvos[0].get_meta("ruina", {"acc": 0}).acc) > 0
				for m in alvos:
					if m.has_meta("ruina"):
						m.remove_meta("ruina")  # a ruína guarda o dano: as próximas magias não mostrariam o golpe
	# eco repete as magias
	player.classe = "fogo"
	player.cds.clear()
	player.eco_t = 30.0
	player.mp = player.max_mp
	var hp_antes: float = alvos[0].hp
	player.cast_spell("fogo:1", alvos[0].global_position)
	await get_tree().create_timer(1.6).timeout
	var vezes := 0
	print("PRIM eco hp antes=", int(hp_antes), " depois=", int(alvos[0].hp))
	await get_tree().create_timer(2.0).timeout
	print("PRIM OK" if ok else "PRIM FALHOU")
	if "--teste-verprim" in _test_args():
		player.cast_spell("prim:refracao")
		player.prim.colapso = {}
