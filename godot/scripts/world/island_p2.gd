## Parte 2 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p1.gd"


## Acampamentos (data/acampamentos.json), sempre na mesma ordem: os índices dos monstros são iguais
## em todos os jogadores.
func _spawn_acampamentos(n: int) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("res://data/acampamentos.json"))
	if not lista is Array:
		return n
	var usados: Array = []
	for c in lista:
		var area := str(c.get("area", ""))
		var centro: Vector2 = CityData.v(c.pos) if c.has("pos") else _lugar_acampamento(area, usados)
		if centro == Vector2.ZERO:
			push_warning("sem lugar para o acampamento " + str(c.get("nome", "")))
			continue
		usados.append(centro)
		var tipos: Array = c.get("monstros", [])
		var chefe := str(c.get("lider", ""))
		if tipos.is_empty() or chefe == "":
			# sem lista fixa: usa os bichos da própria região
			var pool: Array = []
			for reg in regioes:
				if str(reg.get("nome", "")) == area:
					for k in reg.get("tabela", {}):
						pool.append_array(reg.tabela[k])
			if pool.is_empty():
				continue
			pool.sort_custom(func(a, b): return int(Monster.TYPES[a].get("nivel", 1)) < int(Monster.TYPES[b].get("nivel", 1)))
			tipos = []
			for i in 5:
				tipos.append(pool[(i * pool.size()) / 6])
			chefe = str(pool[pool.size() - 1])
		var nivel := int(c.get("nivel", 0))
		for i in tipos.size():
			var ang := TAU * i / tipos.size() + 0.4
			var gp := centro + Vector2(cos(ang), sin(ang)) * 2.4
			if not map.walkable_grid(gp):
				gp = _free_tile(gp)
			var m := Monster.new().configure(str(tipos[i]), Iso.to_screen(gp), false, 999, nivel)
			m.respawn_fixo = VOLTA_ACAMPAMENTO
			m.name = "Monstro_%d" % n
			m.idx = n
			entities.add_child(m)
			n += 1
		var lp := centro + Vector2(-1.3, -1.3)
		var lm := Monster.new().configure(chefe, Iso.to_screen(lp), false, 999, nivel)
		lm.virar_lider(str(c.get("titulo", "Líder")))
		lm.respawn_fixo = VOLTA_ACAMPAMENTO
		lm.name = "Lider_%d" % n
		lm.idx = n
		entities.add_child(lm)
		n += 1
		var bau := piece("mov_bau", centro, centro - Vector2(0.4, 0.3), Vector2(0.8, 0.6))
		for d in [["fogueira", Vector2(1.5, 0.2)], ["mov_estandarte", Vector2(-0.4, -2.0)], ["caixotes", Vector2(-1.9, 0.9)]]:
			var og: Vector2 = centro + d[1]
			piece(str(d[0]), og, og - Vector2(0.3, 0.3), Vector2(0.6, 0.6))
		var fogo := LightKit.make(Color(1.0, 0.55, 0.2), 0.8, 1.1, false, 0.25)
		fogo.position = Iso.to_screen(centro + Vector2(1.5, 0.2)) + Vector2(0, -20)
		add_child(fogo)
		var camp := Camp.new().setup(str(c.get("nome", "")), lm.level, lm, bau)
		camp.position = Iso.to_screen(centro)
		entities.add_child(camp)
	return n


## Criaturas comuns da região, perto do nível do chefe (nunca outro chefe nem boneco).
func _tipos_reserva(reg: Dictionary, chefe: Monster) -> Array:
	var lista: Array = []
	var vistos := {}
	var tab: Dictionary = reg.get("tabela", {})
	for chave in tab.keys():
		var arr: Array = tab[chave]
		for t in arr:
			var id := str(t)
			if vistos.has(id) or not Monster.TYPES.has(id):
				continue
			vistos[id] = true
			var inf: Dictionary = Monster.TYPES[id]
			if bool(inf.get("chefe", false)) or bool(inf.get("dummy", false)):
				continue
			lista.append(id)
	if lista.is_empty():
		var nome := str(reg.get("nome", ""))
		if nome == "Vila Abandonada":
			lista = ["bandido", "bandido_novato", "aranha_jovem"]
		elif nome == "Morros de Pedra":
			lista = ["golem", "cultista"]
	var nv := chefe.level
	var rankeados: Array = []
	for id in lista:
		var sid := str(id)
		if not Monster.TYPES.has(sid):
			continue
		var lv := int(Monster.TYPES[sid].get("nivel", 1))
		var dist := absi(lv - nv) + (20 if lv > nv else 0)
		rankeados.append({"id": sid, "d": dist})
	rankeados.sort_custom(func(a, b):
		var da: int = int(a["d"])
		var db: int = int(b["d"])
		if da == db:
			return str(a["id"]) < str(b["id"])
		return da < db)
	var out: Array = []
	for item in rankeados:
		if out.size() >= 3:
			break
		out.append(str(item["id"]))
	if out.is_empty():
		return []
	while out.size() < 3:
		out.append(str(out[0]))
	return out


## Ajudantes do chefe: já nascem (índice fixo, igual em todo jogo), escondidos.
## A fase 3 só acorda 2 ou 3 deles. Não renascem sozinhos.
func _spawn_reservas_chefe(chefe: Monster, reg: Dictionary, origem: Vector2, n: int) -> int:
	if not chefe.boss:
		return n
	var tipos := _tipos_reserva(reg, chefe)
	if tipos.is_empty():
		return n
	for i in 3:
		var ang := TAU * float(i) / 3.0
		var gp := origem + Vector2(cos(ang), sin(ang)) * 2.3
		if not map.walkable_grid(gp):
			gp = _free_tile(gp)
		var id: String = str(tipos[i % tipos.size()])
		var hm := Monster.new().configure(id, Iso.to_screen(gp), false, 999, chefe.level)
		hm.preparar_reserva()
		hm.name = "Ajudante_%d" % n
		hm.idx = n
		entities.add_child(hm)
		chefe.reservas.append(hm)
		n += 1
	return n


## Monstros fora da vila: esqueletos e carniçais nos campos, bandidos nas florestas,
## cultistas e golens nos morros de rocha ao norte. Posições fixas por tile.
func _spawn_monsters() -> void:
	Rules.town = VILA_CENTRO
	Rules.nivel_local = func(p: Vector2) -> int:
		var f := faixa_de_nivel(p)
		return 0 if f.is_empty() else int(f[1])
	var n := 0
	var densidade := Ajustes.geral("monstros_no_mapa")
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.enfeite(x, y)
			var gp := Vector2(x + 0.5, y + 0.5)
			if gp.distance_to(map.spawn) < 10.0 or not map.walkable_grid(gp):
				continue
			var r := map.tile_rand(x, y, 11)
			var r2 := map.tile_rand(x, y, 12)
			var t := ""
			var reg := _region_for(ch, x, y)
			if not reg.is_empty():
				var dens: float = float(reg.get("dens", {}).get(ch, 0.0))
				var tab: Array = reg.get("tabela", {}).get(ch, [])
				if r < dens * densidade and not tab.is_empty():
					t = str(tab[int(r2 * tab.size()) % tab.size()])
			elif x >= 58 or y >= 54:
				pass  # fora da ilha da vila (e a cidade murada, ao sul, não tem monstros)
			elif ch == "f" and r < 0.04 * densidade:
				t = ["rato", "cobra", "aranha_jovem", "bandido_novato", "morcego", "aranha_jovem", "bandido"][int(r2 * 7.0)]
			elif ch == "." and r < 0.026 * densidade:
				t = ["rato", "rato", "cobra", "bandido_novato", "aranha_jovem"][int(r2 * 5.0)]
			elif (ch == ":" or ch == "#") and r < 0.02 * densidade:
				t = ["rato", "rato", "bandido_novato", "cobra"][int(r2 * 4.0)]
			elif ch == "r" and r < 0.03 * densidade:
				t = "golem" if r2 < 0.25 else "cultista"
			if t == "":
				continue
			var m := Monster.new().configure(t, Iso.to_screen(gp), map.tile_rand(x, y, 31) < Ajustes.geral("chance_elite"), Rules.level_cap(gp))
			m.name = "Monstro_%d" % n
			m.idx = n
			entities.add_child(m)
			n += 1
	# inspeção visual: --foto-monstros=a,b,c põe os tipos pedidos em fila em volta de (21,46)
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--foto-monstros="):
			var tipos := str(arg).split("=")[1].split(",")
			var base := Vector2(21, 45)
			for outro in OS.get_cmdline_user_args():
				if str(outro).begins_with("--foto-pos="):
					base = Vector2(float(str(outro).split("=")[1].split(",")[0]), float(str(outro).split("=")[1].split(",")[1]))
			for i in tipos.size():
				var fm := Monster.new().configure(tipos[i], Iso.to_screen(base + Vector2(-2.5 + i * 1.6, 1.5)), false, 999)
				fm.name = "FotoMonstro_%d" % i
				fm.idx = n
				entities.add_child(fm)
				n += 1
	# chefes de cada região (posição fixa em regioes.json)
	for reg in regioes:
		for b in reg.get("chefes", []):
			var bp := Vector2(float(b["pos"][0]), float(b["pos"][1]))
			if not map.walkable_grid(bp):
				bp = _free_tile(bp)
			var bm := Monster.new().configure(str(b["tipo"]), Iso.to_screen(bp), false, 999, nivel_do_posto(str(b["tipo"]), Iso.to_screen(bp), bp))
			bm.name = "Chefe_%d" % n
			bm.idx = n
			entities.add_child(bm)
			n += 1
			n = _spawn_reservas_chefe(bm, reg, bp, n)
	n = _spawn_acampamentos(n)
	# bonecos de treino: dentro da cidade, no cruzamento em frente ao templo, bem à vista
	for q: Vector2 in CityData.pontos(CityData.lista("bonecos") + Array(VilaIni.dados().get("bonecos", []))):
		var gq := q if map.walkable_grid(q) else _free_tile(q)
		var dm := Monster.new().configure("boneco", Iso.to_screen(gq))
		dm.name = "Boneco_%d" % n
		dm.idx = n
		entities.add_child(dm)
		n += 1
	n = _spawn_fixos(n)
	n = Ilhas.povoar(self, n)  # por último: não muda o índice dos outros monstros
	Ilhas.portais(self)


## Teste (--teste-acampamentos): lista os acampamentos, derrota um líder e abre o baú.
func _teste_acampamentos() -> void:
	await get_tree().create_timer(2.0).timeout
	var camps := get_tree().get_nodes_in_group("baus")
	var ok := camps.size() >= 7
	for c in camps:
		var g := Iso.to_grid(c.global_position)
		print("ACAMP ", c.nome, " em ", Vector2i(g), " nivel ", c.nivel, " lider ", c.lider.display_name, " hp ", int(c.lider.max_hp))
	var a: Camp = camps[0]
	var antes_ouro: int = player.gold
	var antes_itens: int = player.bag.size()
	player.immortal_t = 30.0
	player.global_position = a.global_position + Vector2(40, 10)  # fora da cidade: de dentro não se atinge ninguém
	a.lider.take_damage(9999999, player)
	await get_tree().create_timer(1.0).timeout
	print("ACAMP lider morto=", a.lider.dead, " aberto=", a.aberto, " ouro +", player.gold - antes_ouro, " itens +", player.bag.size() - antes_itens)
	ok = ok and a.aberto and player.gold > antes_ouro
	var id := ItemVariants.sortear("cajado_brasa")
	player.give_item(id)
	var it := ItemDB.get_item(id)
	print("ACAMP item ", id, " | ", it.display_name, " | ", it.stats, " | ", it.detalhes, " | base ", ItemDB.get_item("cajado_brasa").stats)
	player.try_equip(it)
	player.save()
	player._load()
	var eq: EquipmentItem = player.equipment.get_item(it.slot)
	print("ACAMP depois de salvar: equipado=", eq.id if eq else "nada", " na bolsa=", player.bag.has(id))
	ok = ok and eq != null and String(eq.id) == id and player.bag.has(id) and player.owns_base("cajado_brasa")
	print("ACAMPAMENTOS OK" if ok else "ACAMPAMENTOS FALHOU")


## Teste (--teste-efeitos): desenha todos os efeitos de magia (cada elemento e as fusões) para
## achar erros; na foto da web (?teste=efeitos) ficam repetindo em volta do jogador.
func _teste_efeitos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	var pai := player.get_parent()
	var alvo := Node2D.new()
	pai.add_child(alvo)
	var els := ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]
	var rodada := 0
	while true:
		var c := player.global_position
		var e: String = els[rodada % els.size()]
		var f: Array = Spellbook.CLASS_ELEMENTS[["fogo", "agua", "vento", "terra"][rodada % 4]]
		alvo.global_position = c + Vector2(330, 40)
		Player.conjurar_fx(pai, c, "fus:8", 8, f)
		SpellArt.area(pai, c + Vector2(-300, 20), 2.6, str(f[0]), func(): pass, f)
		SpellArt.projectile(pai, player.staff_tip(), alvo, str(f[1]), true, f, func(): SpellArt.impact(pai, alvo.global_position, str(f[1]), true))
		SpellArt.cc(pai, c + Vector2(260, -150), 1.6, e)
		SpellArt.line(pai, c, c + Vector2(180, 190), e)
		SpellArt.cone(pai, c, Vector2(-0.4, -0.9).normalized(), 220.0, 0.6, e)
		SpellArt.light(pai, "bless", c)
		rodada += 1
		if "--teste-efeitos" in OS.get_cmdline_user_args():
			await get_tree().create_timer(0.6).timeout
			if rodada >= 8:
				await get_tree().create_timer(4.0).timeout
				print("EFEITOS OK rodadas=", rodada, " marcas=", SpellArt.MagiaFx._marcas, " claroes=", SpellArt.MagiaFx._claroes)
				return
		else:
			await get_tree().create_timer(1.1).timeout


## Medida (--teste-peso): a mesma sequência de magias por 12 s, em ritmo de jogo (60 quadros
## fixos), e quanto de processador os efeitos gastam por segundo de jogo.
func _teste_peso() -> void:
	await get_tree().create_timer(2.0).timeout
	Prof.on = true
	player.immortal_t = 999.0
	player.global_position = Iso.to_screen(_free_tile(CAMPO_TESTE))
	var pai := player.get_parent()
	var alvo := Node2D.new()
	pai.add_child(alvo)
	var els := ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]
	var gasto := 0
	var desenhos := 0
	var quadros := 0
	var pior := 0
	for rodada in 8:
		var c := player.global_position
		var e: String = els[rodada]
		var f: Array = Spellbook.CLASS_ELEMENTS[["fogo", "agua", "vento", "terra"][rodada % 4]]
		alvo.global_position = c + Vector2(330, 40)
		SpellArt.area(pai, c + Vector2(-250, 20), 2.6, str(f[0]), func(): pass, f)
		SpellArt.projectile(pai, player.staff_tip(), alvo, str(f[1]), true, f, func(): SpellArt.impact(pai, alvo.global_position, str(f[1]), true))
		SpellArt.cc(pai, c + Vector2(220, -130), 1.6, e)
		SpellArt.line(pai, c, c + Vector2(180, 170), e)
		for q in 90:
			Prof.acc.erase("efeitos")
			Prof.count.erase("efeitos")
			await get_tree().process_frame
			var us := int(Prof.acc.get("efeitos", 0))
			gasto += us
			pior = maxi(pior, us)
			desenhos += int(Prof.count.get("efeitos", 0))
			quadros += 1
	print("PESO efeitos: ", snappedf(gasto / 1000.0 / (quadros / 60.0), 0.1), " ms por segundo de jogo | media ", snappedf(gasto / 1000.0 / quadros, 0.01), " ms/quadro | pior ", snappedf(pior / 1000.0, 0.1), " ms | desenhos ", desenhos)


## Teste (--teste-mochila): a mochila começa com 25 espaços e respeita o limite; as 50 missões
## de chefe, na ordem, chegam a 1275; o progresso fica salvo e nada some acima do limite.
func _teste_mochila(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var Mo = player.Mochilas
	player.immortal_t = 999.0
	player.mochila = 0
	player.mochila_missao = {}
	player.bag = player.START_BAG.duplicate()
	player.loot = {}
	ui.toggle()
	for peca in S.PECAS:
		player.give_item(S.id_de(1, player.classe, peca))
	for o in range(2, 6):
		for peca in S.PECAS:
			player.give_item(S.id_de(o, player.classe, peca))
	var ok: bool = player.espacos() == 25 and player.usados() == 25 and not player.add_loot("osso", 1)
	print("MOCHILA partida usados=", player.usados(), "/", player.espacos())
	await get_tree().create_timer(0.8).timeout
	ok = ok and ui.bag_slots.size() == 25
	if "--teste-mochila" not in OS.get_cmdline_user_args():
		# foto: missão aceita e o espaço da mochila selecionado
		player.mochila = 4
		player.level = 60
		player.aceitar_mochila()
		ui._ver_mochila()
		return
	# acima do limite nada some
	player.give_item(S.id_de(7, player.classe, "peito"), true)
	await get_tree().create_timer(0.8).timeout
	ok = ok and player.usados() == 26 and ui.bag_slots.size() == 26
	player.level = 5
	ok = ok and player.aceitar_mochila() != ""
	for o in range(1, Mo.QUANTAS + 1):
		var m: Dictionary = Mo.missao(o)
		player.level = int(m.nivel)
		var bicho: Monster = null
		for x in get_tree().get_nodes_in_group("monsters"):
			if x.mtype == str(m.chefe) and not x.reserva:
				bicho = x
		var certo: bool = bicho != null and bicho.boss and player.aceitar_mochila() == "" and not player.entregar_mochila()
		var nv := -1
		if bicho != null:
			nv = bicho.level
			if not bicho.dead:
				bicho._die(player)
			else:
				player.gain_xp(1, 0, bicho.display_name)
			await get_tree().process_frame
		certo = certo and player.entregar_mochila() and player.mochila == o and player.espacos() == 25 * (o + 1)
		print("MOCHILA ", o, " nv ", m.nivel, " chefe=", m.chefe, " nivel dele=", nv, " em ", nome_regiao(bicho.home) if bicho != null else "?", " espacos=", player.espacos(), " ", "OK" if certo else "FALHA")
		ok = ok and certo
	player.save()
	player.mochila = 0
	player.reload()
	ok = ok and player.mochila == Mo.QUANTAS and player.espacos() == 25 * (Mo.QUANTAS + 1) + int(player.gear().get("espacos", 0)) and player.aceitar_mochila() != ""
	print("MOCHILA OK" if ok else "MOCHILA FALHOU")


## Teste (--teste-quests): as missões aparecem embaixo do minimapa, a escolhida aponta o
## objetivo certo, e a invocação ganha o avatar dela.
func _teste_quests() -> void:
	await get_tree().create_timer(2.0).timeout
	var hud: Hud = null
	for n in find_children("*", "", true, false):
		if n is Hud:
			hud = n
	player.immortal_t = 999.0
	player.level = maxi(player.level, 60)
	player._recalc()
	var sm := Summon.make(player, ["fogo"], false)
	sm.global_position = player.global_position + Vector2(60, 20)
	entities.add_child(sm)
	player.summons["fogo"] = sm
	player.task = {"kind": "matar", "type": "goblin", "need": 5, "count": 1, "xp": 1, "ouro": 1, "titulo": "t"}
	player.mochila = 1
	player.mochila_missao = {"ordem": 2, "feito": false}
	await get_tree().create_timer(0.6).timeout
	var q = hud.quests
	var ok: bool = q.botoes.size() >= 2 and q.botoes.caca.visible and q.botoes.mochila.visible
	ok = ok and q.botoes.caca.get_global_rect().position.y >= hud.minimap_box.get_global_rect().end.y
	q.botoes.mochila.pressed.emit()
	await get_tree().create_timer(0.4).timeout
	var chefe: Monster = null
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.mtype == str(player.Mochilas.missao(2).get("chefe", "")):
			chefe = m
	ok = ok and chefe != null and hud.minimap.alvo.distance_to(chefe.global_position) < 40.0
	var cartao: Control = hud.bars._inv_av[0] if not hud.bars._inv_av.is_empty() else null
	ok = ok and cartao != null and cartao.visible  # o avatar agora é parado (só mostra os equipamentos)
	if cartao != null:
		# o meio do quadro do boneco precisa cair perto da moldura
		var sp: AnimatedSprite2D = cartao.get_child(0)
		ok = ok and Rect2(Vector2(-20, -20), cartao.size + Vector2(40, 60)).has_point(sp.position)
		print("QUESTS avatar escala=", sp.scale.x, " pos=", sp.position)
	print("QUESTS botoes=", q.botoes.size(), " chefe=", chefe != null, " dist=", hud.minimap.alvo.distance_to(chefe.global_position) if chefe != null else -1.0, " alvo mochila=", hud.minimap.alvo, " avatar=", cartao != null and cartao.visible, " ", "OK" if ok else "FALHA")
	if "--teste-quests" not in OS.get_cmdline_user_args():
		# foto: mantém uma invocação viva ao lado
		while true:
			if not player.summons.values().any(func(x): return is_instance_valid(x) and not x.dead):
				var outro := Summon.make(player, ["fogo"], false)
				outro.global_position = player.global_position + Vector2(70, 20)
				entities.add_child(outro)
				player.summons["fogo"] = outro
			print("QUESTS foto invocacoes=", hud.bars.invoc.size(), " cartoes=", hud.bars._inv_av.map(func(c): return [c.visible, c.get_child(0).scale, c.get_child(0).position]))
			await get_tree().create_timer(10.0).timeout
	q.botoes.caca.pressed.emit()
	await get_tree().create_timer(0.4).timeout
	var perto: bool = get_tree().get_nodes_in_group("monsters").any(func(m): return m.mtype == "goblin" and m.global_position.distance_to(hud.minimap.alvo) < 40.0)
	ok = ok and perto
	# concluída: a seta aponta para a Elyra
	player.task.count = 5
	await get_tree().create_timer(0.4).timeout
	var elyra: bool = get_tree().get_nodes_in_group("npcs").any(func(n): return n.role == "elfa" and n.global_position == hud.minimap.alvo)
	q.botoes.caca.pressed.emit()
	await get_tree().create_timer(0.4).timeout
	ok = ok and elyra and hud.minimap.alvo == Vector2.INF
	player.task = {}
	player.mochila_missao = {}
	sm.queue_free()
	player.summons.clear()
	await get_tree().create_timer(0.6).timeout
	ok = ok and not q.botoes.caca.visible and not q.botoes.mochila.visible and not cartao.visible
	print("QUESTS perto=", perto, " elyra=", elyra)
	print("QUESTS OK" if ok else "QUESTS FALHOU")
