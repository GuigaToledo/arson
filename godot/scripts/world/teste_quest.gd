extends Node
## Teste da quest inicial de ponta a ponta (--teste-questfim): anda pelo HUD (duplo toque), conversa pelos
## diálogos de verdade e fabrica cada peça farmando só o que cairia dos monstros e das rochas.
## Sem class_name: a ilha cria este nó.

var isl: Node2D
var player: Player
var est := {"ok": true}


func _ready() -> void:
	isl = get_parent()
	_rodar.call_deferred()


func _rel(rotulo: String, v: bool) -> void:
	print("QUESTFIM ", rotulo, "=", v)
	est["ok"] = est["ok"] and v


func _botao(raiz: Node, prefixo: String) -> Button:
	var pilha: Array = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		if n is Button and str(n.text).begins_with(prefixo) and not n.disabled:
			return n
		pilha.append_array(n.get_children())
	return null


func _clicar(raiz: Node, prefixo: String) -> bool:
	var b := _botao(raiz, prefixo)
	if b == null:
		return false
	b.pressed.emit()
	return true


func _aba_chefe() -> bool:
	NpcDialog.inst._tab = "chefe"
	NpcDialog.inst._render("")
	return true


func _npc(nome: String) -> Npc:
	for n in get_tree().get_nodes_in_group("npcs"):
		if str(n.display_name).begins_with(nome):
			return n
	return null


## Dois toques na quest do HUD e espera o personagem chegar (ou parar). Devolve a distância final em tiles.
func _ir(hud: Node, chave: String, limite := 120.0) -> float:
	var alvo0: Vector2 = hud.alvo()
	hud.seguir(chave)
	hud.seguir(chave)
	if player.caminho != null and not player.caminho.ativo():
		print("QUESTFIM   sem caminho: ", player.caminho.ir(alvo0), " de=", Iso.to_grid(player.global_position), " ativo=", player.caminho.ativo())
	var t := 0.0
	var depurou := false
	while t < limite and player.caminho != null and is_instance_valid(player.caminho) and player.caminho.ativo():
		await get_tree().process_frame
		t += get_process_delta_time()
		if player.caminho._tentativas == 2 and not depurou:
			depurou = true
			print("QUESTFIM   emperrou em ", Iso.to_grid(player.global_position), " rumo a ", player.caminho._caminho.slice(0, 3), " bloqueios=", player.caminho._bloqueios.keys())
			for k in player.get_slide_collision_count():
				var col := player.get_slide_collision(k)
				print("QUESTFIM   encosta em ", col.get_collider().name, " ", col.get_collider(), " em ", Iso.to_grid(col.get_position()))
			for n in get_tree().get_nodes_in_group("npcs"):
				if n.global_position.distance_to(player.global_position) < 80.0:
					print("QUESTFIM   npc perto: ", n.display_name, " ", Iso.to_grid(n.global_position))
	if player.caminho != null and player.caminho.motivo_fim != "chegou":
		var g0 := Vector2i(Iso.to_grid(player.global_position).floor())
		for dy in range(-2, 3):
			var linha := ""
			for dx in range(-3, 4):
				var tt := g0 + Vector2i(dx, dy)
				linha += "." if Actor.walkable.call(Iso.to_screen(Vector2(tt.x + 0.5, tt.y + 0.5))) else "#"
			print("QUESTFIM   mapa ", linha)
	print("QUESTFIM   fim do caminho: ", player.caminho.motivo_fim if player.caminho != null else "-", " alvo=", Iso.to_grid(alvo0), " eu=", Iso.to_grid(player.global_position))
	return Iso.to_grid(player.global_position).distance_to(Iso.to_grid(alvo0))


func _rodar() -> void:
	await get_tree().create_timer(2.0).timeout
	player = isl.player
	player.immortal_t = 99999.0
	Engine.time_scale = 1.0
	var Tut = load("res://scripts/game/tutorial.gd")
	HouseStore.carregar()
	HouseStore.donas = []
	HouseStore.itens = []
	player.level = 1
	player.xp = 0
	player.quests_done = 0
	player.quests_ilhas = 0
	player.premios = []
	player.chefes_mortos = []
	player.ferramentas = []
	player.casa = ""
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag.clear()
	player.loot = {}
	player.prof = {}
	player.fazenda = {}
	player.plantio = {}
	player.mochila_missao = {}
	player.mochila = 0
	player.task = {}
	var hud := preload("res://scripts/ui/quests_hud.gd").new()
	hud.player = player
	isl.add_child(hud)
	hud.atualizar()
	_rel("etapa 1 texto", hud.botoes["tut"].text.contains("Etapa 1/6") and hud.botoes["tut"].text.contains("Lira"))
	# --- etapa 1: Lira e a casa
	var d: float = await _ir(hud, "tut")
	_rel("andou ate a Lira (dist %.1f)" % d, d < 4.5)
	NpcDialog.inst.open(_npc("Lira"), player)
	_rel("botao da Lira", _clicar(NpcDialog.inst, "Aceitar"))
	NpcDialog.inst.close()
	hud.atualizar()
	_rel("etapa 1 casa texto", hud.botoes["tut"].text.contains("Casa do Beco (0/1)"))
	if "--sair" in OS.get_cmdline_user_args():
		player.global_position = Iso.to_screen(Vector2(289.5, 341.5))
		print("QUESTFIM   teleporte para fora do templo; andavel=", Actor.walkable.call(player.global_position))
	d = await _ir(hud, "tut")
	_rel("andou ate o bau da casa (dist %.1f)" % d, d < 4.5)
	var bau: HouseChest
	for c in get_tree().get_nodes_in_group("casas"):
		if c.id == HouseStore.CASA_PRESENTE:
			bau = c
	bau.abrir(player)
	_rel("botao receber casa", _clicar(bau._camada, "Receber a casa"))
	bau.fechar()
	hud.atualizar()
	_rel("etapa 2 texto", Tut.passo(player) == 1 and hud.botoes["tut"].text.contains("Ferramentas (0/8)"))
	# --- etapa 2: ferramentas (e a aula não abre antes da hora)
	NpcDialog.inst.open(_npc("Aveline"), player)
	_rel("aula bloqueada antes da etapa 3", _botao(NpcDialog.inst, "Aprender") == null)
	NpcDialog.inst.close()
	d = await _ir(hud, "tut")
	_rel("andou ate o Borin (dist %.1f)" % d, d < 4.5)
	NpcDialog.inst.open(_npc("Borin"), player)
	_rel("botao das ferramentas", _clicar(NpcDialog.inst, "Receber tudo"))
	NpcDialog.inst.close()
	hud.atualizar()
	_rel("etapa 3 texto", Tut.passo(player) == 2 and hud.botoes["tut"].text.contains("Aulas grátis (0/3)") and hud.botoes["tut"].text.contains("Zaira"))
	# --- etapa 3: as tres aulas (anda ate cada professor)
	for k in 3:
		d = await _ir(hud, "tut")
		var prof: String = Tut.npc_alvo(player)
		_rel("andou ate %s (dist %.1f)" % [prof, d], d < 4.5)
		NpcDialog.inst.open(_npc(prof), player)
		_rel("aula de %s" % prof, _clicar(NpcDialog.inst, "Aprender"))
		NpcDialog.inst.close()
		hud.atualizar()
	print("QUESTFIM   texto: ", hud.botoes["tut"].text.replace("\n", " | "))
	_rel("etapa 4 texto", Tut.passo(player) == 3 and hud.botoes["tut"].text.contains("Conjunto nível 1 a 10 (0/10 peças)"))
	# --- etapa 4: o conjunto 1 inteiro, farmando o que cairia e subindo o nível dos ofícios
	await _conjunto(hud, Tut)
	hud.atualizar()
	print("QUESTFIM   faltam: ", Tut.pecas_faltando(player), " bolsa=", player.bag)
	_rel("conjunto completo (%d/10)" % (10 - Tut.pecas_faltando(player).size()), Tut.pecas_faltando(player).is_empty())
	_rel("etapa 5 texto", Tut.passo(player) == 4 and hud.botoes["tut"].text.contains("Fazenda (0/3)"))
	# --- etapa 5: fazenda (aranha, colmeia, papiro)
	var Aranhas = load("res://scripts/game/aranhas.gd")
	var Livros = load("res://scripts/game/livros.gd")
	Aranhas.guardar(player, 1)
	hud.atualizar()
	_rel("fazenda 1/3", hud.botoes["tut"].text.contains("Fazenda (1/3)"))
	player.add_loot("colmeia_1", 1)
	print("QUESTFIM   colmeia: ", Aranhas.por_colmeia(player, 1))
	player.add_loot("semente_1", 1)
	print("QUESTFIM   plantio: ", Livros.plantar(player, 1))
	hud.atualizar()
	_rel("fazenda pronta", Tut.passo(player) == 5)
	# --- etapa 6: guilda; nivel 10 para a missao de Chefe
	print("QUESTFIM   texto: ", hud.botoes["tut"].text.replace("\n", " | "))
	_rel("etapa 6 texto (nivel)", hud.botoes["tut"].text.contains("Guilda · nível 1/10"))
	d = await _ir(hud, "tut")
	_rel("andou ate a Elyra (dist %.1f)" % d, d < 4.5)
	NpcDialog.inst.open(_npc("Elyra"), player)
	_rel("Elyra: pedir missao de caca", _clicar(NpcDialog.inst, "Aceitar a caçada"))
	NpcDialog.inst.close()
	hud.atualizar()
	_rel("missao de caca aparece no HUD", not player.task.is_empty() and hud.botoes.has("caca") and hud.botoes["caca"].visible)
	player.task["count"] = int(player.task.need)
	if str(player.task.get("item", "")) != "":      # caçada mista: pede também o material
		player.add_loot(str(player.task.item), int(player.task.get("need_item", 0)))
	NpcDialog.inst.open(_npc("Elyra"), player)
	_rel("Elyra: receber recompensa", _clicar(NpcDialog.inst, "Receber a recompensa"))
	NpcDialog.inst.close()
	var guard := 0
	while player.level < 10 and guard < 60:
		guard += 1
		player.gain_xp(Rules.xp_to_reach(player.level + 1) - player.xp + 1, 0, "Teste", 1, false)
	print("QUESTFIM   nivel=", player.level)
	hud.atualizar()
	_rel("etapa 6 texto (missao de Chefe)", hud.botoes["tut"].text.contains("Missão de Chefe (0/1)"))
	NpcDialog.inst.open(_npc("Elyra"), player)
	_rel("Elyra: missao de Chefe", _aba_chefe() and _clicar(NpcDialog.inst, "Aceitar o desafio"))
	NpcDialog.inst.close()
	var ouro0: int = player.gold
	hud.atualizar()
	_rel("quest concluida (+%d de ouro)" % Tut.RECOMPENSA, Tut.passo(player) == 6 and player.ferramentas.has("tut_ok") and player.gold == ouro0 + Tut.RECOMPENSA)
	Engine.time_scale = 1.0
	print("QUESTFIM OK" if est["ok"] else "QUESTFIM FALHOU")
	get_tree().quit()


## Faz as 10 peças do conjunto 1 com as funções de verdade de cada ofício, dando só a matéria-prima
## (o que as rochas, os monstros e a plantação dariam) e repetindo o ofício até o nível pedido.
func _conjunto(hud: Node, Tut) -> void:
	var F = load("res://scripts/game/ferraria.gd")
	var A = load("res://scripts/game/aranhas.gd")
	var J = load("res://scripts/game/joalheria.gd")
	var M = load("res://scripts/game/marcenaria.gd")
	var L = load("res://scripts/game/livros.gd")
	var n_peca := 0
	# metal: capacete, peitoral, manoplas, grevas e botas (lingotes de cobre + pano rasgado)
	for peca: Array in F.PECAS:
		if peca[0] == "ombros":
			continue
		var voltas := 0
		while F.falta(player, 1, peca) != "" and voltas < 600:
			voltas += 1
			var f: String = F.falta(player, 1, peca)
			if f.contains("martelo"):
				break
			elif f.contains("× "):
				player.add_loot(F.FAIXAS["cobre"][2], 2)
			else:
				player.add_loot("min_cobre", 3)
				F.fundir(player, "cobre", 1)
		var m: String = F.forjar(player, 1, peca)
		print("QUESTFIM   ", m, " (ferraria nv ", player.nivel_de("ferraria"), ", voltas ", voltas, ")")
		n_peca += 1
		hud.atualizar()
		await get_tree().process_frame
	# capa: teia -> tecido -> mesa de corte
	var capa: Array = A.PECAS[5]
	var voltas2 := 0
	while A.falta_peca(player, 1, capa) != "" and voltas2 < 600:
		voltas2 += 1
		player.add_loot("teia_1", 2)
		A.tecer(player, 1, 1)
	print("QUESTFIM   ", A.cortar(player, 1, capa), " (alfaiataria nv ", player.nivel_de("alfaiataria"), ")")
	# anel e amuleto na joalheria
	for colar in [false, true]:
		var v3 := 0
		while J.falta(player, 1, ["quartzo"], colar) != "" and v3 < 600:
			v3 += 1
			var f2: String = J.falta(player, 1, ["quartzo"], colar)
			if f2.contains("kit"):
				break
			player.add_loot("lingote_cobre", 2)
			player.add_loot("gema_quartzo", 1)
			if f2.contains("nível"):
				J.criar_foco(player, 1, "quartzo")  # sobe a joalheria com o que dá para fazer
				player.loot.erase("foco_cobre")
		print("QUESTFIM   ", J.criar(player, 1, colar, ["quartzo"]))
	# cajado: foco (joalheria) + corpo (serraria) + junção da Aveline
	player.add_loot("lingote_cobre", 1)
	player.add_loot("gema_quartzo", 1)
	print("QUESTFIM   ", J.criar_foco(player, 1, "quartzo"))
	player.add_loot("tora_" + M.madeira_do_conjunto(1), 3)
	print("QUESTFIM   ", M.serrar(player, 1))
	print("QUESTFIM   ", M.fazer(player, 1, "madeira"))
	# livro: papiro -> fibra -> folha (sobe a encadernação), couro de lobo e montagem
	var v4 := 0
	while L.falta_livro(player, 1) != "" and v4 < 900:
		v4 += 1
		var f3: String = L.falta_livro(player, 1)
		if f3.contains("nível"):
			player.add_loot("papiro_1", 3)
			L.moer(player, 1, 1)
			L.prensar(player, 1, 1)
		elif f3.contains("ouro"):
			player.add_loot("curtido_1", 1)
		else:
			player.add_loot("papiro_1", 3)
			L.moer(player, 1, 1)
			L.prensar(player, 1, 1)
	print("QUESTFIM   ", L.montar(player, 1), " (encadernação nv ", player.nivel_de("encadernacao"), ")")
