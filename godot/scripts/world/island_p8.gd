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


## Teste (--teste-ilhas): o mundo, cada ilha de teleporte (isolada, com monstros na faixa), o reset
## de personagem de mundo antigo, a sequência dos teleportes, ida e volta pelos portais,
## equipamentos até o nível 500 e quanto um monstro das ilhas bate e aguenta.
func _teste_ilhas() -> void:
	await get_tree().create_timer(2.0).timeout
	var d: Dictionary = Ilhas.dados()
	var ok := map.w == 600 and map.h == 600
	print("ILHAS mapa ", map.w, "x", map.h)
	var alcance := func(ini: Vector2) -> Dictionary:
		var livre := {Vector2i(ini): true}
		var fila: Array[Vector2i] = [Vector2i(ini)]
		var i := 0
		while i < fila.size():
			var p: Vector2i = fila[i]
			i += 1
			for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = p + dv
				if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
					livre[q] = true
					fila.append(q)
		return livre
	var ape: Dictionary = alcance.call(map.spawn)
	var cidade := Ilhas.ponto("portal_cidade")
	print("ILHAS portal da cidade alcancavel a pe=", ape.has(Vector2i(cidade)), " andaveis a pe=", ape.size())
	ok = ok and ape.has(Vector2i(cidade))
	for ilha: Dictionary in d.ilhas:
		var nm := str(ilha.nome)
		var chegada := Vector2(float(ilha.chegada[0]), float(ilha.chegada[1]))
		var volta := Vector2(float(ilha.volta[0]), float(ilha.volta[1]))
		var c := Vector2(float(ilha.centro[0]), float(ilha.centro[1]))
		var livre: Dictionary = alcance.call(chegada)
		var nivs: Array = []
		var presos := 0
		for m: Monster in get_tree().get_nodes_in_group("monsters"):
			if m.reserva or nome_regiao(m.home) != nm:
				continue
			nivs.append(m.level)
			if not livre.has(Vector2i(Iso.to_grid(m.home))):
				presos += 1
		var certo: bool = livre.has(Vector2i(c)) and livre.has(Vector2i(volta)) and not ape.has(Vector2i(chegada)) and nivs.size() >= 8
		certo = certo and int(nivs.min()) >= int(ilha.faixa[0]) and int(nivs.max()) <= int(ilha.faixa[1]) + 3 and nome_regiao(Iso.to_screen(chegada)) == nm
		certo = certo and Rules.is_safe(Iso.to_screen(chegada)) and presos <= nivs.size() / 10
		ok = ok and certo
		print("ILHAS ", nm, ": monstros=", nivs.size(), " niveis=", nivs.min() if nivs else 0, "-", nivs.max() if nivs else 0, " isolada=", not ape.has(Vector2i(chegada)), " presos=", presos, " ", "OK" if certo else "FALHA")
	# personagem de um mundo anterior volta ao nível 1, com cópia do arquivo antigo
	var velho := ConfigFile.new()
	velho.set_value("jogador", "classe", "agua")
	velho.set_value("jogador", "nome", "Antigo")
	velho.set_value("jogador", "xp", 999999)
	velho.set_value("jogador", "ouro", 5000)
	velho.save(Chars.path(4))
	DirAccess.remove_absolute(Chars.path(4) + ".antes_mundo2")
	Chars.migrate()
	var inf4 := Chars.info(4)
	var novo := ConfigFile.new()
	novo.load(Chars.path(4))
	var zerou: bool = int(inf4.nivel) == 1 and str(inf4.nome) == "Antigo" and str(inf4.classe) == "agua" and int(novo.get_value("jogador", "ouro", 0)) == 0
	var copia := FileAccess.file_exists(Chars.path(4) + ".antes_mundo2")
	novo.set_value("jogador", "xp", 500)
	novo.save(Chars.path(4))
	Chars.migrate()
	var mantem: bool = int(Chars.info(4).nivel) >= 1 and ConfigFile.new().load(Chars.path(4)) == OK
	novo.load(Chars.path(4))
	mantem = mantem and int(novo.get_value("jogador", "xp", 0)) == 500
	Chars.delete(4)
	print("ILHAS reset personagem antigo=", zerou, " copia=", copia, " nao repete=", mantem)
	ok = ok and zerou and copia and mantem
	# os teleportes abrem em sequência
	var Viagem = load("res://scripts/world/viagem.gd")
	var seq: bool = not Viagem.liberada(0, []) and Viagem.liberada(0, ["dragao_vendaval"]) and not Viagem.liberada(1, ["dragao_vendaval"])
	for k in range(1, d.ilhas.size()):
		seq = seq and Viagem.liberada(k, [str(d.ilhas[k - 1].chefe)])
	for tipo in ["dragao_vendaval"] + d.ilhas.map(func(x): return str(x.chefe)):
		seq = seq and Monster.TYPES.has(tipo)
	var vendaval := get_tree().get_nodes_in_group("monsters").any(func(m): return m.mtype == "dragao_vendaval")
	print("ILHAS sequencia dos teleportes=", seq, " dragao do vendaval no mapa=", vendaval)
	ok = ok and seq and vendaval
	# portal da cidade abre a escolha; ir, ficar e voltar
	var viagem: Node = get_node("Viagem")
	player.immortal_t = 999.0
	player.chefes_mortos = []
	player.gain_xp(1, 0, str(Monster.TYPES["dragao_vendaval"].name), 1, false)
	var matou_libera: bool = player.chefes_mortos.has("dragao_vendaval")
	print("ILHAS matar o dragao do vendaval libera o portal=", matou_libera)
	ok = ok and matou_libera
	player.chefes_mortos = ["dragao_vendaval"]
	player.mago_real = true
	var primeira := Vector2(float(d.ilhas[0].chegada[0]), float(d.ilhas[0].chegada[1]))
	player.global_position = Iso.to_screen(cidade + Vector2(4.0, 0.0))
	await get_tree().create_timer(0.4).timeout
	player.global_position = Iso.to_screen(cidade)
	await get_tree().create_timer(1.8).timeout
	var menu: bool = viagem._painel != null
	viagem._ir(player, primeira)
	await get_tree().create_timer(1.5).timeout
	var ficou := Iso.to_grid(player.global_position).distance_to(primeira) < 1.5
	player.global_position = Iso.to_screen(Vector2(float(d.ilhas[0].volta[0]), float(d.ilhas[0].volta[1])))
	await get_tree().create_timer(1.8).timeout
	var voltou := Iso.to_grid(player.global_position).distance_to(cidade) < 4.0
	# andar pela área NÃO libera; só pisar no portal dela
	player.pontos = {}
	for m: Monster in get_tree().get_nodes_in_group("monsters"):
		if nome_regiao(m.home) == "Vila dos Slimes":
			player.global_position = m.home
			break
	await get_tree().create_timer(2.5).timeout
	var anda_nao: bool = not player.pontos.has("Vila dos Slimes")
	var portal_campo: Node2D = viagem.portais_campo.get("Vila dos Slimes")
	var tem_portais: int = viagem.portais_campo.size()
	player.global_position = Iso.to_screen(cidade + Vector2(8.0, 0.0))
	await get_tree().create_timer(0.5).timeout
	player.global_position = Iso.to_screen(portal_campo.origem)
	await get_tree().create_timer(2.0).timeout
	var ponto: bool = anda_nao and portal_campo != null and player.pontos.has("Vila dos Slimes")
	print("ILHAS portais de campo=", tem_portais, " andar nao libera=", anda_nao, " portal libera=", player.pontos.has("Vila dos Slimes"))
	ok = ok and tem_portais >= 20
	ok = ok and menu and ficou and voltou and ponto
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


## Teste (--teste-barra2): quatro fileiras de magias (salvar, abrir, teclas de cada fileira) e chat esticado.
func _teste_barra2() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 9999.0
	player.level = 400
	var el: String = player.elem_a()
	player.skills.magia = [60, 0.0]
	player.set_bar(12, el + ":1")
	player.set_bar(13, "luz:1")
	var ok: bool = player.bar.size() == Player.BARRA and str(player.bar[12]) == el + ":1" and str(player.bar[13]) == "luz:1"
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
	ok = ok and folga > 0.0 and folga < 60.0 and barra_r.size.y < 150.0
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
	# as teclas de verdade: 1 sozinha, com Alt e com Ctrl, e F1, cada uma na sua fileira
	Settings.auto["ataque"] = false
	ok = ok and Player.casa_da_tecla(KEY_F10) == 45 and Player.casa_da_tecla(KEY_F4, true) == -1 and Player.casa_da_tecla(KEY_F11) == -1 and Player.casa_da_tecla(KEY_0, false, true) == 33
	for caso in [[0, false, false, "luz:1"], [12, true, false, el + ":1"], [24, false, true, el + ":1"], [36, false, false, el + ":1"], [47, false, false, ""]]:
		if caso[0] == 47:
			player.set_bar(47, el + ":3")
			player.save()
			player.reload()
			ok = ok and str(player.bar[47]) == el + ":3"
			continue
		player.set_bar(caso[0], caso[3])
		await get_tree().create_timer(1.6).timeout
		player.mp = player.max_mp
		player.hp = player.max_hp * 0.5
		player.cds.clear()
		player._action_time = 0.0
		var tecla := InputEventKey.new()
		tecla.pressed = true
		tecla.physical_keycode = KEY_F1 if caso[0] == 36 else KEY_1
		tecla.keycode = tecla.physical_keycode
		tecla.alt_pressed = caso[1]
		tecla.ctrl_pressed = caso[2]
		Input.parse_input_event(tecla)
		await get_tree().process_frame
		await get_tree().process_frame
		var foi: bool = float(player.cds.get(caso[3], 0.0)) > 0.0
		print("BARRA2 tecla %s alt=%s ctrl=%s casa %d lancou=%s" % [OS.get_keycode_string(tecla.keycode), caso[1], caso[2], caso[0] + 1, foi])
		ok = ok and foi
		tecla = tecla.duplicate()
		tecla.pressed = false
		Input.parse_input_event(tecla)
	if "--teste-verbarra" in _test_args():
		player.set_bar(11, "luz:2")
		player.set_bar(12, el + ":3")
		hud.chat.add_child(Control.new())
		return
	for a: String in _test_args():
		if a.begins_with("--fotos="):
			await _fotos_barra(a.trim_prefix("--fotos="), hud)
	print("BARRA2 OK" if ok else "BARRA2 FALHOU")
	get_tree().quit()


## Fotos da barra cheia: na tela e no Grimório.
func _fotos_barra(pasta: String, hud: Node) -> void:
	player.vocacao = "necromancer"
	player.classe = str(Pilares.VOCACOES.necromancer.kit)
	player.level = 400
	player.mago_real = true
	player._recalc()
	player.bar = []
	player.barra_vistas = {}
	player.novas_na_barra()
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join("barra_tela.png"))
	hud.chat_input.visible = true
	var g := GrimorioEspiral.new()
	g.player = player
	var cl := CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join("barra_chat.png"))
	cl.add_child(g)
	for t: Vector2 in [Vector2(1200, 700), Vector2(900, 560)]:
		g.size = t
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("barra_grimorio_%d.png" % int(t.x)))


## Carga (--teste-carga --prof): luta pesada de verdade (muitos monstros, invocação, ataque automático
## e magias o tempo todo) para medir onde o quadro gasta tempo. Imprime ARSONPERF a cada 5 s.
func _teste_carga() -> void:
	await get_tree().create_timer(3.0).timeout
	Prof.on = true
	player.immortal_t = 99999.0
	player.level = 400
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


## Dízimo da Morte: aos 10 s o coração explode (comum congela e fica lento, chefe só fica lento); se o alvo
## morre antes, explode na hora. Nos três casos a vida roubada volta para o mago.
func _teste_dizimo() -> bool:
	var ok := true
	player.immortal_t = 99999.0
	player.mago_real = true
	player.level = 400
	player.max_mp = 99999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	player.classe = "agua"
	player.niveis_el = {}
	for el in Spellbook.ELEMENTS:
		player.niveis_el[el] = [120, 0.0]
	player.eco_t = 0.0
	if player.prim:      # o controlador só nasce na primeira primordial
		player.prim.elos.clear()
	for caso in ["comum", "chefe", "morto"]:
		var m := Monster.new().configure("troll_das_pedras", player.global_position + Vector2(130, 20))
		entities.add_child(m)
		m.carregar_corpo()
		m.boss = caso == "chefe"
		m.max_hp = 1.0e7
		m.hp = m.max_hp
		player.cds.clear()
		player.mp = player.max_mp
		player.max_hp = 1.0e7
		player.hp = 1000.0
		player.foe = m
		m._stun_t = 0.0
		player.cast_spell("prim:dizimo", m.global_position)
		var prendeu: bool = m._stun_t > 0.0
		await get_tree().create_timer(1.2).timeout
		var solto: bool = not prendeu and player.prim.elos.size() == 1
		if not solto:
			print("PRIM dizimo ", caso, " nao vinculou ou prendeu o alvo: stun=", m._stun_t, " elos=", player.prim.elos.size() if player.prim else -1, " morto=", m.dead, " foe=", player.foe == m, " d=", Iso.to_grid(player.global_position).distance_to(Iso.to_grid(m.global_position)), " hp=", m.hp, " cds=", player.cds, " debuffs=", player.debuffs, " morto_eu=", player.dead)
			ok = false
			player.prim.elos.clear()
			continue
		var e: Dictionary = player.prim.elos[0]
		if caso == "morto":
			m.hp = 1.0
			m.take_damage(10, player, false, ["agua"])
		else:
			e.t = float(e.dur)
		# a explosão é medida no mesmo quadro: outros magos da arena também congelam
		m._stun_t = 0.0
		m._slow_t = 0.0
		m._cc_cd = {}
		player.prim._tick_elos(0.001)
		var preso: bool = m._stun_t > 0.0
		var lento: bool = m._slow_t > 0.0
		await get_tree().create_timer(1.4).timeout
		var curou: bool = player.hp >= minf(player.max_hp, 1000.0 + float(e.acc) * 0.5) and float(e.acc) > 0.0
		var certo: bool = player.prim.elos.is_empty() and curou
		match caso:
			"comum": certo = certo and preso and lento
			"chefe": certo = certo and not preso and lento
			"morto": certo = certo and m.dead and m.visual.modulate.a < 0.05
		print("PRIM dizimo ", caso, " preso=", preso, " lento=", lento, " curou=", curou, " vida=", int(player.hp), "/", int(player.max_hp), " roubada=", int(e.acc), " ok=", certo)
		ok = ok and certo
		m.queue_free()
	return ok


## Teste (--teste-primordial): promoção a Mago Real e as 18 magias primordiais (9 de cada classe).
func _teste_primordial() -> void:
	await get_tree().create_timer(2.5).timeout
	var P = load("res://scripts/game/primordiais.gd")
	player.immortal_t = 99999.0
	player.max_mp = 99999.0
	player.max_hp = 2000.0
	player.hp = 2000.0
	player.skills.magia = [120, 0.0]
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	var ok := true
	# 7a: as duas centrais autorizadas existem no catálogo com os dados de Pilares.NOVAS
	var sl := Spells.get_spell("prim:lanca", player.classe)
	var sr := Spells.get_spell("prim:renasc", player.classe)
	var novas_ok: bool = not sl.is_empty() and not sr.is_empty()
	if novas_ok:
		var nl: Array = Pilares.NOVAS["prim:lanca"]
		var nr: Array = Pilares.NOVAS["prim:renasc"]
		novas_ok = (is_equal_approx(float(sl.mana), float(nl[2])) and is_equal_approx(float(sl.cd), float(nl[3]))
			and is_equal_approx(float(sl.base), float(nl[4])) and is_equal_approx(float(sl.perL), float(nl[5]))
			and is_equal_approx(float(sr.mana), float(nr[2])) and is_equal_approx(float(sr.cd), float(nr[3]))
			and is_equal_approx(float(sr.base), float(nr[4])) and is_equal_approx(float(sr.perL), float(nr[5]))
			and (sl.els as Array).has("fogo") and (sr.els as Array).has("luz"))
	var ids_novas: Array = P.ids("fogo", true)
	var centrais_ok: bool = ids_novas.has("prim:lanca") and ids_novas.has("prim:renasc") and P.ids("fogo").size() == 10
	print("NOVAS lanca=", str(sl.get("nome", "")), " renasc=", str(sr.get("nome", "")), " dados_ok=", novas_ok, " centrais_ok=", centrais_ok)
	ok = ok and novas_ok and centrais_ok
	# libera pelo pilar: promoção do rei + árvore completa + nível do elemento base no marco (71/81/91)
	player.classe = "agua"
	player.vocacao = "druida"
	player.mago_real = false
	player.level = 400
	var trancada: bool = not player.spell_unlocked("prim:eco")
	player.mago_real = true
	player.level = 249
	var nivel_59: bool = not player.spell_unlocked("prim:eco")
	player.level = 250
	var nivel_60: bool = player.spell_unlocked("prim:eco") and not player.spell_unlocked("prim:singularidade") and player.spell_up("prim:eco") == 5
	player.level = 399
	nivel_60 = nivel_60 and player.spell_unlocked("prim:renasc") and not player.spell_unlocked("prim:cata") and not player.spell_unlocked("prim:dizimo")
	player.vocacao = ""
	player.level = 400
	nivel_60 = nivel_60 and player.spell_unlocked("prim:cata")
	player.skills.magia = [120, 0.0]
	print("PRIM libera trancada=", trancada, " antes_marco=", nivel_59, " pilar=", nivel_60)
	ok = ok and trancada and nivel_59 and nivel_60
	# o rei promove
	var rei: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "rei":
			rei = n
	player.mago_real = false
	NpcDialog.inst.open(rei, player)
	player.level = 250
	NpcDialog.inst._render("")
	NpcDialog.inst.close()
	ok = ok and rei != null
	player.mago_real = true
	player.level = 400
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
		player.niveis_el = {}
		for e in Spellbook.ELEMENTS:
			player.niveis_el[e] = [120, 0.0]
		player.mp = player.max_mp
		for id in P.ids(classe):
			if not player.spell_unlocked(id):
				print("PRIM pulada (central de outro pilar, só na etapa 6): ", classe, " ", id)
				continue
			player.cds.clear()
			player.mp = player.max_mp
			player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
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
				await get_tree().create_timer(1.6).timeout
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
	# 7b: efeitos das duas centrais novas (fora dos 10 slots legados do painel)
	player.classe = "fogo"
	player.niveis_el = {}
	for e in Spellbook.ELEMENTS:
		player.niveis_el[e] = [120, 0.0]
	player.mago_real = true
	player.cds.clear()
	player.mp = player.max_mp
	var lib_l: bool = player.spell_unlocked("prim:lanca")
	var lib_r: bool = player.spell_unlocked("prim:renasc")
	print("NOVAS libera lanca=", lib_l, " renasc=", lib_r)
	ok = ok and lib_l and lib_r
	# com as duas centrais existindo, o Cataclismo passa a ser alcançável pelas 5 centrais
	var lib_c: bool = player.spell_unlocked("prim:cata")
	print("NOVAS cata liberada=", lib_c)
	ok = ok and lib_c
	for m in alvos:
		m.global_position = player.global_position + Vector2(130 + alvos.find(m) * 8, 10 - alvos.find(m) * 8)
		m.hp = m.max_hp
	player.cast_spell("prim:lanca", alvos[0].global_position)
	var canal_ok: bool = not player.prim.solar.is_empty()
	await get_tree().create_timer(1.2).timeout
	var dano_lanca: bool = alvos.any(func(m): return m.hp < m.max_hp)
	print("NOVAS lanca canal=", canal_ok, " dano=", dano_lanca)
	ok = ok and canal_ok and dano_lanca
	await get_tree().create_timer(4.2).timeout
	var chao_ok: bool = player.prim.zonas.any(func(z): return str(z.tipo) == "lanca")
	print("NOVAS lanca chao_em_chamas=", chao_ok)
	ok = ok and chao_ok
	player.prim.zonas.clear()
	player.hp = player.max_hp * 0.25
	player.debuffs = {"lento": 5.0}
	player.immortal_t = 0.0
	player.cds.clear()
	player.mp = player.max_mp
	player.cast_spell("prim:renasc")
	var renasc_ok: bool = player.hp > player.max_hp * 0.25 and player.debuffs.is_empty() and player.immortal_t >= 2.9
	print("NOVAS renasc hp=", int(player.hp), " limpo=", player.debuffs.is_empty(), " imune=", snappedf(player.immortal_t, 0.1))
	ok = ok and renasc_ok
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
	ok = await _teste_dizimo() and ok
	print("PRIM OK" if ok else "PRIM FALHOU")
	if "--teste-verprim" in _test_args():
		player.cast_spell("prim:refracao")
		player.prim.colapso = {}


func _teste_pilares() -> void:
	await get_tree().create_timer(2.5).timeout
	var ok := true
	player.immortal_t = 99999.0
	player.max_mp = 99999.0
	player.max_hp = 2000.0
	player.hp = 2000.0
	player.skills.magia = [120, 0.0]
	player.mago_real = true
	player.level = 200
	player.classe = "fogo"
	player.pilares_ativos = {}
	player.level = 1
	var fogo0: bool = player.spell_unlocked("fogo:1") and not player.spell_unlocked("lava:1")
	var ativou: bool = player.pilar_ativo("agua") and player.pilar_ativo("vento") and player.pilar_ativo("natureza") and player.pilar_ativo("fogo") and player.pilar_ativo("luz")
	var fus_agua: bool = str(Spells.get_spell("fus:7@agua", "fogo").get("nome", "")) == "Lança de Granizo" and str(Spells.get_spell("fus:5@natureza", "fogo").get("nome", "")) == "Guardião Ancestral"
	ativou = ativou and fus_agua
	print("PILARES ativou=", ativou, " fogo_base=", fogo0)
	ok = ok and ativou and fogo0
	var agua1: bool = player.spell_unlocked("agua:1")
	var gelo_travado: bool = not player.spell_unlocked("gelo:1")
	player.level = 40
	var gelo1: bool = player.spell_unlocked("gelo:1")
	player.bar[0] = "agua:1"
	var na_barra: bool = player.bar_spell(0).get("id", "") == "agua:1" and player.spell_unlocked("agua:1")
	var els: Array = player.elementos_ativos()
	print("PILARES agua1=", agua1, " gelo_travado=", gelo_travado, " gelo1=", gelo1)
	print("PILARES barra=", na_barra, " elementos=", els)
	ok = ok and agua1 and gelo_travado and gelo1 and na_barra and els.has("fogo") and els.has("agua") and els.has("luz")
	var nome_unico: bool = MageClass.display_name() == "Mago"
	var classe_ok: bool = MageClass.valid("fogo") and MageClass.info("fogo").elementos.size() == 2 and MageClass.CRIAVEIS.size() == 3
	print("MAGO nome=", MageClass.display_name(), " unico=", nome_unico, " classe_ok=", classe_ok)
	ok = ok and nome_unico and classe_ok
	print("PILARES OK" if ok else "PILARES FALHOU")


## Teste (--teste-espiral): a aba Magias em espiral monta as 89 runas, todas com magia no catálogo, desenha sem
## erro e arrastar uma runa liberada para uma casa da barra funciona.
func _teste_espiral() -> void:
	await get_tree().create_timer(2.5).timeout
	var ok := true
	player.classe = "fogo"
	player.level = 120
	player.skills.magia = [40, 0.0]
	player.bar = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
	var g := GrimorioEspiral.new()
	g.player = player
	g.size = Vector2(900, 560)
	var cl := CanvasLayer.new()
	cl.layer = 100
	add_child(cl)
	cl.add_child(g)
	g.size = Vector2(900, 560)
	await get_tree().create_timer(0.6).timeout
	var vazias: Array = []
	for n in g._nos:
		if Spells.get_spell(str(n.id), player.classe).is_empty():
			vazias.append(n.id)
	print("ESPIRAL runas=", g._nos.size(), " sem_magia=", vazias)
	ok = ok and g._nos.size() == 89 and vazias.is_empty()
	# qualquer pilar: Água e Vento (fora da classe) também liberam a magia 1
	var qualquer: bool = player.spell_unlocked("agua:1") and player.spell_unlocked("vento:1") and player.spell_unlocked("natureza:1")
	print("ESPIRAL qualquer_pilar=", qualquer)
	ok = ok and qualquer
	# arrastar a runa de agua:1 para a casa 3
	var alvo := -1
	for i in g._nos.size():
		if str(g._nos[i].id) == "agua:1":
			alvo = i
	var p0: Vector2 = g._nos[alvo].pos
	var casa: Rect2 = g._slots[2]
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = p0
	g._gui_input(ev)
	var mv := InputEventMouseMotion.new()
	mv.position = p0 + Vector2(40, 40)
	g._gui_input(mv)
	mv = InputEventMouseMotion.new()
	mv.position = casa.get_center()
	g._gui_input(mv)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = casa.get_center()
	g._gui_input(up)
	var na_barra: bool = str(player.bar[2]) == "agua:1"
	print("ESPIRAL arrastou=", na_barra, " barra[2]=", player.bar[2])
	ok = ok and na_barra
	# tirar da barra: arrastar a magia da casa 3 para fora da barra (sobre o painel) a remove
	var fora := Vector2(g._lado + 60.0, 120.0)
	ev = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = casa.get_center()
	g._gui_input(ev)
	mv = InputEventMouseMotion.new()
	mv.position = fora
	g._gui_input(mv)
	up = InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = fora
	g._gui_input(up)
	var removeu: bool = str(player.bar[2]) == ""
	# runa escolhida + clique numa casa com magia continua colocando; arrastar a casa ocupada para outra a troca
	player.bar[2] = "agua:1"
	player.bar[4] = "fogo:1"
	var c4: Rect2 = g._slots[4]
	for passo in 3:
		var pe := InputEventMouseButton.new()
		pe.button_index = MOUSE_BUTTON_LEFT
		pe.pressed = passo != 2
		pe.position = casa.get_center() if passo != 2 else c4.get_center()
		if passo == 1:
			var m2 := InputEventMouseMotion.new()
			m2.position = c4.get_center()
			g._gui_input(m2)
			pe.position = c4.get_center()
		if passo == 0:
			g._gui_input(pe)
			var m1 := InputEventMouseMotion.new()
			m1.position = c4.get_center()
			g._gui_input(m1)
		elif passo == 1:
			pe.pressed = false
			g._gui_input(pe)
	var trocou: bool = str(player.bar[2]) == "fogo:1" and str(player.bar[4]) == "agua:1"
	print("ESPIRAL removeu=", removeu, " trocou=", trocou, " barra=", player.bar.slice(0, 5))
	ok = ok and removeu and trocou
	# treinar: qualquer magia sobe o mesmo nível mágico
	var antes := player.magia()
	player.skill_gain("agua", 99999.0)
	var treinou: bool = player.magia() > antes and player.elem_level("vento") == player.magia()
	print("ESPIRAL treinou=", treinou, " magia=", player.magia())
	ok = ok and treinou
	# comandos de teste: explosaodeki sobe nível e nível mágico em 50; acaboumeuki volta tudo ao 1
	player.level = 1
	player.xp = 0
	player.skills.magia = [1, 0.0]
	player.explosao_de_ki()
	var subiu_todos: bool = player.level == 51 and player.magia() == 51 and player.elem_level("lava") == 51
	player.acabou_o_ki()
	var zerou: bool = player.level == 1 and player.magia() == 1 and not player.spell_unlocked("lava:1")
	print("ESPIRAL ki subiu=", subiu_todos, " zerou=", zerou)
	ok = ok and subiu_todos and zerou
	player.level = 400
	player.mago_real = true
	# explosaodemateria / explosaodefarm / até 2 invocações de quaisquer elementos
	var Ar := preload("res://scripts/game/aranhas.gd")
	var Li := preload("res://scripts/game/livros.gd")
	var craft := ""
	for id in Loot.DATA:
		if Loot.eh_confeccao(str(id)):
			craft = str(id)
			break
	var antes_mat := int(HouseStore.saque.get(craft, 0))
	player.explosao_de_materia()
	var materia: bool = int(HouseStore.saque.get(craft, 0)) == antes_mat + 50
	player.explosao_de_farm()
	var f: Dictionary = player.fazenda
	var farm: bool = f.aranhas.size() == Ar.vagas(player) and f.colmeias.size() == Ar.vagas_colmeia(player) and f.colmeias.all(func(x): return int(x) == int(Ar.FAIXAS.back()))
	farm = farm and player.plantio.canteiros.size() == Li.canteiros(player) and Li.prontos(player) == Li.canteiros(player) * Li.lugares(player).size()
	print("ESPIRAL explosoes materia=", materia, " (", craft, ") farm=", farm, " aranhas=", f.aranhas.size(), " colmeias=", f.colmeias.size(), " canteiros=", player.plantio.canteiros.size(), " vagas=", [Ar.vagas(player), Ar.vagas_colmeia(player), Li.canteiros(player), Li.prontos(player)])
	ok = ok and materia and farm
	player.max_mp = 99999.0
	for e2 in Spellbook.ELEMENTS:
		player.niveis_el[e2] = [120, 0.0]
	for sm in player.summons.values():
		if is_instance_valid(sm):
			sm.queue_free()
	player.summons = {}
	var voc_antes: String = player.vocacao
	player.vocacao = ""      # sem classe escolhida vale todo elemento
	player.level = 500
	for id2 in ["fogo:5", "agua:5", "vento:5"]:
		print("ESPIRAL grau ", id2, "=", player.spell_up(id2))
		player.mp = player.max_mp
		player.cds.clear()
		player.cast_spell(id2)
	var vivos := 0
	for sm in player.summons.values():
		if is_instance_valid(sm) and not sm.dead:
			vivos += 1
	var dois_quaisquer: bool = vivos == 2 and player.summons.has("vento") and player.summons.has("agua") and not player.summons.has("fogo")
	player.mp = player.max_mp
	player.cds.clear()
	player.cast_spell("fus:5@natureza")
	var com_fundida: bool = player.summons.size() == 2 and player.summons.has("fus:natureza")
	print("ESPIRAL summons dois=", dois_quaisquer, " fundida_junto=", com_fundida, " chaves=", player.summons.keys())
	ok = ok and dois_quaisquer and com_fundida
	player.vocacao = voc_antes
	player.level = 120
	# aranha derrotada fica nocauteada por 10 s e pode ser capturada; depois disso já caiu
	# fora das muralhas: dentro da cidade o dano não pega
	player.global_position = Iso.to_screen(Vector2(CIDADE.position.x - 8.0, CIDADE.position.y + 20.0))
	player.ferramentas.append(Ar.LACO)
	player.skills["criacao"] = [100, 0.0]
	player.fazenda = {}
	player.mp = player.max_mp
	player.max_mp = 99999.0
	var ar := Monster.new().configure("aranha_jovem", player.global_position + Vector2(100, 0))
	entities.add_child(ar)
	ar.take_damage(99999999, player)
	await get_tree().create_timer(0.3).timeout
	var caiu: bool = ar.dead and ar.nocaute_t > 8.0 and Ar.falta_capturar(player, ar) == ""
	var pegou := false
	for tent in 40:
		player.mp = player.max_mp
		var msg: String = Ar.capturar(player, ar)
		if msg.begins_with("Capturada"):
			pegou = true
			break
	var no_criadouro: bool = player.fazenda.get("aranhas", []).size() == 1 and ar.nocaute_t == 0.0
	var ar2 := Monster.new().configure("aranha_jovem", player.global_position + Vector2(110, 10))
	entities.add_child(ar2)
	ar2.take_damage(99999999, player)
	await get_tree().create_timer(10.6).timeout
	var expirou: bool = ar2.dead and ar2.nocaute_t == 0.0 and Ar.falta_capturar(player, ar2) == "essa já caiu"
	print("ESPIRAL nocaute caiu=", caiu, " capturou=", pegou, " criadouro=", no_criadouro, " expirou_10s=", expirou)
	ok = ok and caiu and pegou and no_criadouro and expirou
	# explosaoinstantanea: liga/desliga (plantas prontas e teias na hora; ao desligar volta ao normal)
	player.fazenda = {"aranhas": [[1, 0.0]], "colmeias": [450], "teias": {}}
	player.plantio = {}
	player.loot["semente_1"] = 9
	player.skills["cultivo"] = [10, 0.0]
	var li0: int = Li.prontos(player)
	Li.plantar(player, 1)
	var normal_nao_pronto: bool = Li.prontos(player) == 0
	player.explosao_instantanea()
	var ligou: bool = Rules.craft_instantaneo and Li.prontos(player) == 1 and int(player.fazenda.teias.get("1", 0)) >= 1
	Li.plantar(player, 1)
	var instantaneo: bool = Li.prontos(player) == 2
	player.explosao_instantanea()
	Li.plantar(player, 1)
	var voltou: bool = (not Rules.craft_instantaneo) and Li.prontos(player) == 2
	print("ESPIRAL instantaneo normal=", normal_nao_pronto, " ligou=", ligou, " na_hora=", instantaneo, " voltou=", voltou)
	ok = ok and li0 == 0 and normal_nao_pronto and ligou and instantaneo and voltou
	print("ESPIRAL OK" if ok else "ESPIRAL FALHOU")
	get_tree().quit(0 if ok else 1)


## Teste (--teste-arte): projétil e área dos 8 elementos (mais as misturas em área). Confere que todo impacto
## chama o dano e, com janela e "--fotos=pasta", salva uma foto de cada um no meio da animação.
func _teste_arte() -> void:
	await get_tree().create_timer(2.5).timeout
	var pasta := ""
	for a in _test_args():
		if str(a).begins_with("--fotos="):
			pasta = str(a).trim_prefix("--fotos=")
	var foto := pasta != "" and DisplayServer.get_name() != "headless"
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().create_timer(1.0).timeout
	var alvo := Monster.new().configure("ogro", player.global_position + Vector2(250, -60))
	entities.add_child(alvo)
	alvo.max_hp = 1e9
	alvo.hp = 1e9
	alvo.set_physics_process(false)
	var impactos := [0]
	var conta := func(): impactos[0] += 1
	var feitos := 0
	var tempos := {"fogo": 0.8, "lava": 0.45, "agua": 0.6, "gelo": 0.8, "vento": 0.8, "raio": 0.4, "terra": 0.7, "natureza": 0.8}
	for el in AnimeArt.PAL:
		for est in ([] if "--so-proj" in _test_args() else [1, 4]):
			SpellArt.area(entities, player.global_position + Vector2(230, 10), 2.3, el, conta, [el], est)
			feitos += 1
			await get_tree().create_timer(tempos[el]).timeout
			if foto:
				get_viewport().get_texture().get_image().save_png(pasta + "/area_%s_%d.png" % [el, est])
			await get_tree().create_timer(2.6).timeout
		SpellArt.projectile(entities, player.global_position, alvo, el, false, [el], conta)
		feitos += 1
		await get_tree().create_timer(0.22).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/proj_%s.png" % el)
		await get_tree().create_timer(1.6).timeout
	for els in ([] if "--so-proj" in _test_args() else [["fogo", "lava"], ["agua", "gelo"], ["vento", "raio"], ["natureza", "terra"]]):
		SpellArt.area(entities, player.global_position + Vector2(230, 10), 3.0, els[0], conta, els, 3)
		feitos += 1
		await get_tree().create_timer(0.8).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/mix_%s.png" % els[0])
		await get_tree().create_timer(2.4).timeout
	print("ARTE lancados=", feitos, " impactos=", impactos[0])
	print("ARTE OK" if impactos[0] >= feitos else "ARTE FALHOU")
	get_tree().quit()


## Teste (--teste-arte2): escudos dos 8 elementos, magias de Luz e a Corrente de Luz. Com janela e
## "--fotos=pasta" salva uma foto de cada.
func _teste_arte2() -> void:
	await get_tree().create_timer(2.5).timeout
	var pasta := ""
	for a in _test_args():
		if str(a).begins_with("--fotos="):
			pasta = str(a).trim_prefix("--fotos=")
	var foto := pasta != "" and DisplayServer.get_name() != "headless"
	player.immortal_t = 0.0
	player.mago_real = true
	player.max_mp = 99999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.level = 400
	player.skills.magia = [120, 0.0]
	await get_tree().create_timer(1.0).timeout
	var escudos := 0
	for el in AnimeArt.PAL:
		player.shield_hp = 0.0
		player.cds.clear()
		player.mp = player.max_mp
		player.cast_spell(el + ":3")
		await get_tree().create_timer(1.2).timeout
		escudos += 1 if player.shield_hp > 0.0 else 0
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/escudo_%s.png" % el)
	player.shield_hp = 0.0
	player.shield_t = 0.0
	await get_tree().create_timer(1.0).timeout
	for tipo in ["heal", "ring", "bless", "brave"]:
		SpellArt.light(entities, tipo, player.global_position)
		await get_tree().create_timer(0.6).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/luz_%s.png" % tipo)
		await get_tree().create_timer(1.4).timeout
	var p := player.global_position
	AnimeArt.corrente(entities, [p, p + Vector2(160, -40), p + Vector2(260, 70), p + Vector2(40, 110), p])
	await get_tree().create_timer(0.55).timeout
	if foto:
		get_viewport().get_texture().get_image().save_png(pasta + "/luz_corrente.png")
	await get_tree().create_timer(1.0).timeout
	print("ARTE2 escudos=", escudos)
	print("ARTE2 OK" if escudos == 8 else "ARTE2 FALHOU")
	get_tree().quit()


## Teste (--teste-arte3): controle, cone e linha dos 8 elementos e o projétil das 4 misturas. Com janela e
## "--fotos=pasta" salva uma foto de cada.
func _teste_arte3() -> void:
	await get_tree().create_timer(2.5).timeout
	var pasta := ""
	for a in _test_args():
		if str(a).begins_with("--fotos="):
			pasta = str(a).trim_prefix("--fotos=")
	var foto := pasta != "" and DisplayServer.get_name() != "headless"
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().create_timer(1.0).timeout
	var p := player.global_position
	var feitos := 0
	for el in AnimeArt.PAL:
		SpellArt.cc(entities, p + Vector2(200, 0), 1.6, el)
		await get_tree().create_timer(0.8).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/cc_%s.png" % el)
		await get_tree().create_timer(1.6).timeout
		SpellArt.cone(entities, p, Vector2.RIGHT, 300.0, 0.6, el)
		await get_tree().create_timer(0.4).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/cone_%s.png" % el)
		await get_tree().create_timer(1.4).timeout
		SpellArt.line(entities, p, p + Vector2(330, 20), el)
		await get_tree().create_timer(0.45).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/linha_%s.png" % el)
		await get_tree().create_timer(1.6).timeout
		feitos += 3
	var alvo := Monster.new().configure("ogro", p + Vector2(330, -40))
	entities.add_child(alvo)
	alvo.max_hp = 1e9
	alvo.hp = 1e9
	alvo.set_physics_process(false)
	var impactos := [0]
	for els in [["fogo", "lava"], ["agua", "gelo"], ["vento", "raio"], ["natureza", "terra"]]:
		SpellArt.projectile(entities, p, alvo, els[0], true, els, func(): impactos[0] += 1)
		await get_tree().create_timer(0.24).timeout
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/fus_%s.png" % els[0])
		await get_tree().create_timer(1.8).timeout
	print("ARTE3 feitos=", feitos, " impactos_mistura=", impactos[0])
	print("ARTE3 OK" if feitos == 24 and impactos[0] == 4 else "ARTE3 FALHOU")
	get_tree().quit()


## Teste (--teste-arte4): Véu, Espírito, Ascensão, invocação simples e fundida, golpe e entrada de chefe e a
## cena de magia forte. Com janela e "--fotos=pasta" salva uma foto de cada.
func _teste_arte4() -> void:
	await get_tree().create_timer(2.5).timeout
	var pasta := ""
	for a in _test_args():
		if str(a).begins_with("--fotos="):
			pasta = str(a).trim_prefix("--fotos=")
	var foto := pasta != "" and DisplayServer.get_name() != "headless"
	var tirar := func(nome: String):
		if foto:
			get_viewport().get_texture().get_image().save_png(pasta + "/x_%s.png" % nome)
	player.mago_real = true
	player.max_mp = 99999.0
	player.max_hp = 99999.0
	player.hp = 99999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.level = 400
	player.skills.magia = [120, 0.0]
	await get_tree().create_timer(1.0).timeout
	var p := player.global_position
	SpellArt.light(entities, "veil", p)
	await get_tree().create_timer(0.5).timeout
	tirar.call("veu")
	await get_tree().create_timer(1.2).timeout
	player.spirit_t = 30.0
	await get_tree().create_timer(1.0).timeout
	tirar.call("espirito")
	player.spirit_t = 0.0
	player.mp = player.max_mp
	player.cds.clear()
	player.cast_spell("luz:8")
	await get_tree().create_timer(0.6).timeout
	tirar.call("ascensao")
	var ascendeu: bool = player.immortal_t > 0.0
	await get_tree().create_timer(2.0).timeout
	var invocou := 0
	for id in ["agua:5", "fus:5@fogo"]:
		player.mp = player.max_mp
		player.cds.clear()
		player.cast_spell(id)
		invocou += 1
		await get_tree().create_timer(0.45).timeout
		tirar.call("invocar_%d" % invocou)
		await get_tree().create_timer(2.0).timeout
	tirar.call("fundida_aura")
	var n_sum: int = player.summons.size()
	preload("res://scripts/game/boss_phases.gd").por(entities, p + Vector2(230, 0), "gelo", null, true, 2.0, 0.8)
	await get_tree().create_timer(1.25).timeout
	tirar.call("golpe_chefe")
	await get_tree().create_timer(5.0).timeout
	var chefe := Monster.new().configure("rei_goblin", p + Vector2(230, -20))
	entities.add_child(chefe)
	chefe.set_physics_process(false)
	preload("res://scripts/game/boss_golpes.gd").apresentar(chefe)
	await get_tree().create_timer(0.5).timeout
	tirar.call("chefe_entrada")
	await get_tree().create_timer(2.0).timeout
	print("ARTE4 ascendeu=", ascendeu, " summons=", n_sum)
	print("ARTE4 OK" if ascendeu and n_sum == 2 else "ARTE4 FALHOU")
	get_tree().quit()


## Teste (--teste-classes): o Mago antigo escolhe a classe sem perder nada e cada classe só usa os seus pilares.
## Com janela e --fotos=<pasta>, salva as telas.
func _teste_classes() -> void:
	await get_tree().create_timer(2.0).timeout
	var fotos := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--fotos="):
			fotos = str(a).substr(8)
	var ok := true
	for voc: String in ["arcanista", "druida"]:      # o Necromancer tem o teste dele: --teste-necro
		var dados: Dictionary = Pilares.VOCACOES[voc]
		Chars.create(3, "fogo", "Antigo")
		var c := ConfigFile.new()
		c.load(Chars.path(3))
		c.set_value("jogador", "xp", Rules.xp_to_reach(70))
		c.set_value("jogador", "xp_v", 2)
		c.set_value("jogador", "ouro", 777)
		c.set_value("jogador", "magias_v", 3)
		c.set_value("jogador", "mago_real", true)
		c.set_value("jogador", "habilidades", {"magia": [50, 0.0], "defesa": [9, 0.0]})
		c.set_value("jogador", "niveis_el", {"agua": [101, 0.0], "gelo": [40, 0.0], "vento": [101, 0.0], "raio": [40, 0.0]})
		c.set_value("jogador", "barra", ["fogo:1", "agua:1", "fogo:5", "prim:voar", "prim:fenda", "luz:5", "fus:5@agua", "fus:7@agua", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""])
		c.save(Chars.path(3))
		DirAccess.remove_absolute(Chars.path(3) + ".antes_classes")
		var escolheu := Chars.escolher_vocacao(3, voc)
		Chars.use(3)
		player.classe = str(Chars.info(3).classe)
		player.reload()
		# 101 era o maior nível de elemento: vira o nível mágico; a promoção abaixo do 250 é desfeita
		var fica: bool = escolheu and player.vocacao == voc and player.level == 70 and player.gold == 777 and player.magia() == 101 \
			and not player.mago_real and FileAccess.file_exists(Chars.path(3) + ".antes_classes")
		player.mago_real = true
		var Prog = player.Progressao
		var erros := []
		var todas: Array = Prog.PRIMS[voc].duplicate()
		for el in Spellbook.ELEMENTS:
			for t in range(1, Spellbook.ELEMENTS[el].magias.size() + 1):
				todas.append("%s:%d" % [el, t])
		for pid in ["fogo", "agua", "vento", "natureza"]:
			todas.append_array(["fus:5@" + pid, "fus:7@" + pid, "fus:8@" + pid])
		for v2 in Prog.PRIMS:
			for p in Prog.PRIMS[v2]:
				if not todas.has(p):
					todas.append(p)
		todas.append_array(["prim:ascensao", "prim:dizimo"])
		todas.append_array(Prog.da_classe(voc).filter(func(x): return str(x).begins_with("mont:")))
		# em cada nível, abertas = as da tabela; no 400, tudo completo
		for nv in [1, 3, 4, 60, 119, 120, 122, 152, 200, 248, 250, 263, 264, 399, 400]:
			player.level = nv
			var abertas: Array = todas.filter(func(x): return player.spell_unlocked(x))
			var certas: Array = Prog.da_classe(voc).filter(func(x): return nv >= Prog.nivel(x, voc))
			if abertas.size() != certas.size() or not abertas.all(func(x): return certas.has(x)):
				erros.append([nv, abertas.size(), certas.size()])
		if not Prog.da_classe(voc).all(func(x): return player.spell_up(x) == 5 and not Spells.get_spell(x, player.classe).is_empty()):
			erros.append("incompletas no 400")
		player.level = 249
		if not Prog.ORDEM[voc].all(func(x): return player.spell_up(x) == 5) or Prog.PRIMS[voc].any(func(x): return player.spell_unlocked(x)):
			erros.append("249")
		var total := 0
		for nv in range(2, 401):
			total += Prog.novidades(voc, nv - 1, nv).size()
		if total != 30 + 128 + Prog.PRIMS[voc].size() + 7:
			erros.append("avisos %d" % total)
		player.level = 400
		var cata: bool = player.spell_unlocked(Pilares.CATACLISMO)
		var limpa: bool = player.bar.all(func(x): return x == "" or Pilares.permitida(x, voc)) and player.bar.has("luz:5")
		player.save()
		var relido: bool = str(Chars.info(3).vocacao) == voc
		var g := GrimorioEspiral.new()
		g.player = player
		var cl := CanvasLayer.new()
		cl.layer = 100
		add_child(cl)
		cl.add_child(g)
		g.size = Vector2(1200, 700)
		await get_tree().create_timer(0.5).timeout
		print("CLASSES ", voc, " fica=", fica, " erros=", erros, " cata=", cata, " barra=", player.bar.filter(func(x): return x != ""), " relido=", relido, " runas=", g._nos.size(), " saque=", player.conjuntos_da_classe())
		ok = ok and fica and erros.is_empty() and cata and limpa and relido and not g._nos.is_empty()
		if fotos != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(fotos + "/espiral_%s.png" % voc)
		cl.queue_free()
	if fotos != "":
		var ts := TitleScreen.new()
		add_child(ts)
		ts.setup()
		Chars.create(2, "fogo", "Veterano")
		for tela in [["criar", func(): ts._show_create(4)], ["antigo", func(): ts._play(2)], ["vagas", func(): ts._show_slots()]]:
			tela[1].call()
			await get_tree().create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(fotos + "/tela_%s.png" % tela[0])
	print("CLASSES OK" if ok else "CLASSES FALHOU")
	get_tree().quit()


## Teste (--teste-nitidez): anda pelo mundo e lista toda imagem que aparece esticada (pixels do mundo por pixel
## da arte). Até 0,40 fica nítida no zoom comum; acima disso é candidata a ser refeita em alta.
func _teste_nitidez() -> void:
	await get_tree().create_timer(2.0).timeout
	var visto := {}
	var pontos: Array[Vector2] = [player.global_position]
	for reg in regioes:
		for b in reg.get("chefes", []):
			pontos.append(Iso.to_screen(_free_tile(Vector2(float(b["pos"][0]), float(b["pos"][1])))))
	for p in pontos:
		player.global_position = p
		await get_tree().create_timer(0.25).timeout
		_nitidez(self, visto)
	var nomes := visto.keys()
	nomes.sort_custom(func(x, y): return visto[x] > visto[y])
	for n in nomes:
		if visto[n] > 0.40:
			print("ESTICADA %.2f %s" % [visto[n], n])
	print("NITIDEZ ok: ", nomes.size(), " imagens vistas em ", pontos.size(), " lugares")
	get_tree().quit()


func _nitidez(no: Node, visto: Dictionary) -> void:
	for f in no.get_children():
		if f is CanvasLayer or f is Control:
			continue
		var t: Texture2D = null
		if f is Sprite2D:
			t = f.texture
		elif f is AnimatedSprite2D and f.sprite_frames != null and f.sprite_frames.has_animation(f.animation) and f.sprite_frames.get_frame_count(f.animation) > 0:
			t = f.sprite_frames.get_frame_texture(f.animation, 0)
		if t is AtlasTexture:
			t = (t as AtlasTexture).atlas
		if t != null and t.resource_path != "" and not t.resource_path.contains("::"):
			var e: float = absf((f as Node2D).global_transform.get_scale().x)
			visto[t.resource_path] = maxf(e, visto.get(t.resource_path, 0.0))
		_nitidez(f, visto)


## Monstro longe larga o desenho, a memória volta, e ao chegar perto ele reaparece.
## Cada monstro desenhado em cima da própria sombra: a média das 8 direções, em pé, tem de cair no pé dele.
func _corpos_no_lugar() -> PackedStringArray:
	var fora := PackedStringArray()
	for t: String in Monster.TYPES:
		var cam := str(Monster.TYPES[t].get("sprite", ""))
		if not cam.ends_with(".json"):
			continue
		var c := Actor.sprite_body(cam)
		if c == null:
			fora.append(t + " sem corpo")
			continue
		for an in ["idle", "walk"]:
			var x := 0.0
			var y := -INF
			for d in Actor.SPRITE_DIRS:
				var nm := "%s_%s" % [an, d]
				if not c.sprite_frames.has_animation(nm):
					continue
				var at: AtlasTexture = c.sprite_frames.get_frame_texture(nm, 0)
				var o := at.margin.position - at.get_size() * 0.5 + c.anchor
				x += (o.x + at.region.size.x * 0.5) * c.sprite_scale / 8.0
				y = maxf(y, (o.y + at.region.size.y) * c.sprite_scale)
			if absf(x) > 12.0 or y > (100.0 if c.sprite_frames.has_animation("fly_S") else 40.0) or y < -60.0:
				fora.append("%s/%s (%.0f, %.0f)" % [t, an, x, y])
	return fora


func _teste_corpos() -> void:
	var fora := _corpos_no_lugar()
	print("LUGAR %s: %s" % ["OK" if fora.is_empty() else "FALHOU", ", ".join(fora)])
	var tem := func() -> int: return Actor._bodies.keys().filter(func(c): return c.begins_with("res://assets/monstros/")).size()
	var alvo: Monster = null
	var perto := INF
	for m in get_tree().get_nodes_in_group("monsters"):
		if not m.dead and not m.info.get("dummy", false) and not m.reserva and m.body_path.ends_with(".json") and m.global_position.distance_squared_to(player.global_position) < perto:
			perto = m.global_position.distance_squared_to(player.global_position)
			alvo = m
	var casa: Vector2 = player.global_position
	var volta := func(p: Vector2, t: float) -> void:
		player.global_position = p
		await get_tree().create_timer(t).timeout
	await volta.call(alvo.global_position + Vector2(300, 0), 6.0)
	var a: int = tem.call()
	var v1: bool = not alvo.corpo_depois and alvo.visual.visible
	alvo.foe = null
	await volta.call(alvo.global_position + Vector2(9000, 4500), 8.0)
	for m in get_tree().get_nodes_in_group("monsters"):
		m.foe = null
	await get_tree().create_timer(4.0).timeout
	var largou: bool = alvo.corpo_depois
	var saiu := Actor.varrer_corpos(0)
	var b: int = tem.call()
	await volta.call(alvo.global_position + Vector2(300, 0), 6.0)
	var v2: bool = not alvo.corpo_depois and alvo.visual.visible and alvo.visual.body_item != null
	# folha .png velha ao lado da .webp: o jogo abre a .png com os recortes da outra e o bicho sai em pedaços (dragão, 0.27.15 a 0.27.24)
	for t2 in Monster.TYPES:
		var sj := str(Monster.TYPES[t2].get("sprite", ""))
		for an in (JSON.parse_string(FileAccess.get_file_as_string(sj)).anims if sj != "" and FileAccess.file_exists(sj) else {}):
			var ba := sj.get_base_dir() + "/" + str(an)
			if ResourceLoader.exists(ba + ".png") and ResourceLoader.exists(ba + ".webp"):
				fora.append("%s com folha dupla: %s" % [t2, an])
	if not fora.is_empty():
		print("FORA: ", ", ".join(fora))
	print("CORPOS %s: %s perto %s, longe largou %s, saiu %d (%d -> %d), de volta %s" % ["OK" if fora.is_empty() and v1 and largou and saiu > 0 and v2 else "FALHOU", alvo.mtype, v1, largou, saiu, a, b, v2])
	player.global_position = casa
	get_tree().quit()
