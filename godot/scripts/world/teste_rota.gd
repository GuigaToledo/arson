extends Node
## Teste do andar sozinho (--teste-rota): confere no mapa de verdade as rotas da cidade até cada área com
## missão e a volta, a escolha entre estrada e portal, as ilhas, e anda algumas rotas até o fim (tempo
## acelerado, com o mesmo passo de física do jogo). Sem class_name: a ilha cria este nó.

const Rota := preload("res://scripts/game/rota.gd")
const Decor := preload("res://scripts/world/continent_decor.gd")
const ACELERA := 8

var isl: Node2D
var player: Player
var rota: Node
var hud: Node
var falhas: Array[String] = []


var _acelerado := false
var _passo_max := 0.0
var _comecos: Array = []   # tempo (us) de cada ir_para
var _ctl_soma := 0
var _ctl_n := 0
var _ctl_lentos := 0


## O Perf devolve a física para 60 ou 30 por segundo: aqui o passo tem de ser sempre 1/60 s de jogo.
func _process(_d: float) -> void:
	if _acelerado:
		Engine.physics_ticks_per_second = 60 * ACELERA
		Engine.max_physics_steps_per_frame = 64


func _physics_process(d: float) -> void:
	if not _acelerado:
		return
	_passo_max = maxf(_passo_max, d)
	# controle: uma conta fixa e curta; se ela também passa de 4 ms, é o computador ocupado
	var t0 := Time.get_ticks_usec()
	var x := 0.0
	for k in 400:
		x += sin(k)
	t0 = Time.get_ticks_usec() - t0
	_ctl_soma += t0
	_ctl_n += 1
	_ctl_lentos += 1 if t0 > 4000 else 0


func _ready() -> void:
	process_priority = 1000
	isl = get_parent()
	_rodar.call_deferred()


func _rel(rotulo: String, certo: bool) -> void:
	print("ROTA   ", "ok     " if certo else "FALHA  ", rotulo)
	if not certo:
		falhas.append(rotulo)


func _pedido(de: Vector2, alvos: Array, pontos: Dictionary, ilhas_abertas := false, voa := false) -> Dictionary:
	var Viagem = load("res://scripts/world/viagem.gd")
	var ilhas: Array = []
	for il: Dictionary in Viagem.ilhas():
		ilhas.append({"nome": str(il.nome), "motivo": "" if ilhas_abertas else "fechada", "chegada": Vector2(il.chegada[0], il.chegada[1]), "volta": Vector2(il.volta[0], il.volta[1])})
	return {"de": de, "alvos": alvos, "vel": 210.0 / 90.5, "voa": voa, "portais": pontos, "portal": Vector2(271.5, 346.5), "chegada_cidade": Vector2(274.5, 346.5), "ilhas": ilhas}


## Confere uma rota pronta: [comprimento, % na estrada longe do destino, primeiro ponto ruim].
func _medir(r: Dictionary) -> Array:
	var total := 0.0
	var est := 0.0
	var conta := 0.0
	var ruim := Vector2.INF
	for t: Dictionary in r.trechos:
		var pts: PackedVector2Array = t.pontos
		var fim := pts[pts.size() - 1]
		for i in range(1, pts.size()):
			var d := pts[i].distance_to(pts[i - 1])
			total += d
			# o primeiro passo sai de onde o jogador está (pode ser encostado numa árvore)
			if i > 1 and ruim == Vector2.INF:
				ruim = rota.pisa_em_bloqueado(pts[i - 1], pts[i])
			var n := ceili(d / 0.5)
			for k in n:
				var g := pts[i - 1].lerp(pts[i], (k + 0.5) / n)
				if g.distance_to(fim) > Rota.PERTO + 1.0 and not isl.CIDADE.has_point(Vector2i(g)):
					conta += d / n
					est += d / n if rota.na_estrada(Vector2i(g.floor())) else 0.0
	return [total, 100.0 * est / conta if conta > 15.0 else -1.0, ruim]


func _rodar() -> void:
	await get_tree().create_timer(2.0).timeout
	player = isl.player
	player.immortal_t = 999999.0
	Engine.time_scale = 1.0
	hud = load("res://scripts/ui/quests_hud.gd").new()
	hud.player = player
	isl.add_child(hud)
	rota = get_tree().get_first_node_in_group("rota")
	var t0 := Time.get_ticks_msec()
	while not rota.pronta() and Time.get_ticks_msec() - t0 < 240000:
		await get_tree().physics_frame
	_rel("mapa preparado (fora do quadro: mundo %d ms, fecho %d ms; cidade %d ms em fatias)" % rota_ms(), rota.pronta())
	if "--foto" in OS.get_cmdline_user_args():
		await _fotos()
		return
	if "--so-andar" not in OS.get_cmdline_user_args():
		await _conferir_mato()
		_conferir_rotas()
	await _conferir_andando()
	if falhas.is_empty():
		print("ROTA ok")
	else:
		print("ROTA FALHOU ", falhas)
	get_tree().quit()


func rota_ms() -> Array:
	return [rota.ms_preparo[0], rota.ms_preparo[2], rota.ms_preparo[1]]


## As árvores e pedras que a rota prevê são as que o cenário monta? Compara com a física em três lugares.
func _conferir_mato() -> void:
	var livres := 0
	var ruins := 0
	var previstas := 0
	var faltam := 0
	for onde in [Vector2(340, 350), Vector2(395, 262), Vector2(212, 170)]:
		player.global_position = Iso.to_screen(isl._free_tile(onde))
		await get_tree().create_timer(2.5).timeout
		var c := Vector2i(Iso.to_grid(player.global_position).floor())
		await get_tree().physics_frame
		var espaco: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
		var q: PhysicsShapeQueryParameters2D = Rota._consulta(11.0)
		var fino: PhysicsShapeQueryParameters2D = Rota._consulta(2.0)
		for y in range(c.y - 18, c.y + 19):
			for x in range(c.x - 18, c.x + 19):
				if isl.CIDADE.grow(3).has_point(Vector2i(x, y)):
					continue
				if not rota._grade.is_point_solid(Vector2i(x, y)):
					livres += 1
					if not Rota._vazio(espaco, q, Vector2(x + 0.5, y + 0.5)):
						ruins += 1
				var s: Vector3 = Decor.solido(isl.map, x, y, isl.map.at(x, y))
				if s.z > 0.0 and isl.map.enfeite(x, y) == isl.map.at(x, y):
					previstas += 1
					if Rota._vazio(espaco, fino, Vector2(s.x, s.y)):
						faltam += 1
	_rel("mato previsto = mato montado (%d peças, %d não estão lá; %d tiles livres, %d com algo sólido)" % [previstas, faltam, livres, ruins], previstas > 100 and faltam == 0 and ruins * 100 <= livres)


func _conferir_rotas() -> void:
	var elyra := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa":
			elyra = Iso.to_grid(n.global_position)
	var tipos := {}
	for q in Quests.LISTA:
		tipos[str(Quests.tarefa_de(q).type)] = true
	for k in range(1, player.Mochilas.tabela().size() + 1):
		tipos[str(player.Mochilas.missao(k).get("chefe", ""))] = true
	tipos.erase("")
	var sem: Array = []
	var pares := 0
	var estrada: Array = []
	var longe := [0.0, 0.0]
	var pior := 0.0
	var soma := 0.0
	var contas := 0
	var usou := 0
	var voltou := 0
	var pontos := {}
	for nome: String in isl.get_node("Viagem").portais_campo:
		pontos[nome] = isl.get_node("Viagem").portais_campo[nome].origem
	var linhas: Array = []
	for tipo: String in tipos:
		var alvos: Array = hud._bichos(tipo).map(func(a): return Iso.to_grid(a))
		if alvos.is_empty():
			sem.append(tipo)
			continue
		pares += 1
		var r: Dictionary = rota.calcular(_pedido(elyra, alvos, {}))
		var naIlha: bool = r.motivo == "fechada"
		if naIlha:
			var com: Dictionary = rota.calcular(_pedido(elyra, alvos, {}, true))
			var m1: Array = _medir(com) if com.motivo == "" else [0, 0, Vector2.ZERO]
			var volta: Dictionary = rota.calcular(_pedido(com.alvo, [elyra], {}, true)) if com.motivo == "" else {"motivo": "x"}
			if com.motivo != "" or com.trechos.size() != 2 or m1[2] != Vector2.INF or volta.motivo != "" or volta.trechos.size() != 2:
				_rel("ilha: %s (%s, %s) ruim em %s" % [tipo, com.motivo, volta.motivo, m1[2]], false)
			linhas.append("%s: ilha por %s" % [tipo, com.get("via", "?")])
			continue
		if r.motivo != "":
			_rel("rota da cidade até %s: %s" % [tipo, r.motivo], false)
			for a: Vector2 in alvos:
				var ti := Vector2i(a.floor())
				var viz := {}
				for dy in range(-7, 8):
					for dx in range(-7, 8):
						var pt: int = rota.parte_de(ti + Vector2i(dx, dy))
						viz[pt] = rota._tam.get(pt, 0)
				print("ROTA     alvo em ", a, " (", isl.nome_regiao(Iso.to_screen(a)), ") tile '", isl.map.at(ti.x, ti.y), "' pedaços em volta: ", viz)
			continue
		var m := _medir(r)
		var v: Dictionary = rota.calcular(_pedido(r.alvo, [elyra], {}))
		var w: Dictionary = rota.calcular(_pedido(r.alvo, [elyra], pontos))
		if w.motivo != "" or w.segundos > v.segundos + 0.5 or _medir(w)[2] != Vector2.INF:
			_rel("%s: volta com portais ruim (%s)" % [tipo, w.motivo], false)
		elif w.via != "":
			voltou += 1
			if w.trechos.size() != 2 or w.segundos + 0.01 >= v.segundos:
				_rel("%s: volta por portal mais lenta que a pé" % tipo, false)
		if v.motivo != "":
			_rel("volta de %s: %s" % [tipo, v.motivo], false)
			continue
		var mv := _medir(v)
		var de_novo: Dictionary = rota.calcular(_pedido(elyra, alvos, {}))
		var p: Dictionary = rota.calcular(_pedido(elyra, alvos, pontos))
		var mp := _medir(p)
		for x: Dictionary in [r, v, p]:
			pior = maxf(pior, x.ms)
			soma += x.ms
			contas += 1
		if de_novo.ms > r.ms + 5.0:
			print("ROTA   (guardada mais lenta em ", tipo, ")")
		if m[2] != Vector2.INF or mv[2] != Vector2.INF or mp[2] != Vector2.INF:
			_rel("%s pisa em bloqueado: %s %s %s" % [tipo, m[2], mv[2], mp[2]], false)
		if r.via != "" or v.via != "":
			_rel("%s: usou portal bloqueado ou inexistente" % tipo, false)
		if p.via != "":
			usou += 1
			if p.segundos + 0.01 >= r.segundos:
				_rel("%s: portal mais lento que a pé" % tipo, false)
		elif p.segundos > r.segundos + 0.5:
			_rel("%s: piorou com portais" % tipo, false)
		for z in [m, mv]:
			if z[1] >= 0.0:
				estrada.append(z[1])
			if z[0] > 180.0:      # longe da cidade há estrada em toda área
				longe[0] += z[0]
				longe[1] += z[0] * z[1] / 100.0
		linhas.append("%s: %d passos, estrada %d%%, %d s; com portais %s %d s; volta %d passos" % [tipo, m[0], m[1], r.segundos, p.via if p.via != "" else "a pé", p.segundos, mv[0]])
	for l in linhas:
		print("ROTA     ", l)
	estrada.sort()
	var media := 0.0
	for e in estrada:
		media += e / estrada.size()
	_rel("%d alvos de missão com ida e volta" % pares, pares > 30)
	var pc: float = 100.0 * longe[1] / longe[0]
	_rel("estrada na maior parte: %d%% do caminho nas viagens de mais de 180 passos (todas: média %d%%, mediana %d%%)" % [pc, media, estrada[estrada.size() / 2]], pc >= 60.0)
	_rel("portal escolhido quando ativo e mais rápido (%d alvos)" % usou, usou > 5)
	_rel("volta por portal do campo quando é mais rápido (%d alvos)" % voltou, voltou > 5)
	_rel("conta: média %.1f ms, pior %.1f ms, fora do quadro" % [soma / contas, pior], soma / contas < 400.0)
	if not sem.is_empty():
		print("ROTA   aviso: sem nenhum monstro no mapa: ", sem)


## Anda até acabar; devolve [motivo, segundos de jogo, via, distância do ponto final].
func _andar(alvos: Array, op := {}, limite := 900.0) -> Array:
	var o := op.duplicate()
	o["alvos"] = alvos.map(func(a): return Iso.to_screen(a))
	var tu := Time.get_ticks_usec()
	player.ir_para(o.alvos[0], o)
	_comecos.append(Time.get_ticks_usec() - tu)
	var c: Node = player.caminho
	var f0 := Engine.get_physics_frames()
	var t := 0.0
	var via := ""
	var dest := Vector2.INF
	while c.ativo() and t < limite:
		await get_tree().physics_frame
		t = (Engine.get_physics_frames() - f0) / 60.0
		if c.via != "":
			via = c.via
		if c._alvo != Vector2.INF:
			dest = c._alvo
	if c.ativo():
		print("ROTA     não acabou: em ", Iso.to_grid(player.global_position), " rumo a ", c._caminho.slice(0, 3), " tentativas=", c._tentativas, " bloqueios=", c._bloqueios.keys())
		c.cancelar()
		player.target = null
		return ["tempo", t, via, 999.0]
	var d := Iso.to_grid(player.global_position).distance_to(dest)
	if c.motivo_fim != "chegou":
		print("ROTA     parou em ", Iso.to_grid(player.global_position), " vel=", player.velocity, " alvo=", player.target, " efeitos=", player.debuffs.keys(), " foe=", player.foe, " trono=", player.nbuf.get("trono", 0.0))
		for k in player.get_slide_collision_count():
			print("ROTA       encosta em ", player.get_slide_collision(k).get_collider())
	return [c.motivo_fim, t, via, d]


## Fotos da rota no minimapa e no mapa grande (--teste-rota --foto, com desenho): user://rota_1.jpg e rota_2.jpg.
func _fotos() -> void:
	player.pontos = {}
	_posto(Vector2(330.5, 349.5))
	player.ir_para(Iso.to_screen(Vector2(454.5, 386.5)))
	await get_tree().create_timer(6.0).timeout
	var telas: Node = isl.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	for k in 2:
		if k == 1:
			telas.mapa_grande()
			await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("user://rota_%d.jpg" % (k + 1), 0.9)
	print("ROTA ok")
	get_tree().quit()


func _posto(g: Vector2) -> void:
	if player.caminho != null:
		player.caminho.cancelar()
	player.target = null
	player.global_position = Iso.to_screen(g)
	player.reset_physics_interpolation()


func _conferir_andando() -> void:
	var elyra := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa":
			elyra = Iso.to_grid(n.global_position)
	var viagem: Node = isl.get_node("Viagem")
	player.run_toggle = true
	player.pontos = {}
	Engine.physics_ticks_per_second = 60 * ACELERA
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = ACELERA
	rota.us_pior_fatia = 0
	_acelerado = true
	print("ROTA     velocidade ", player.run_speed, " px/s, escala ", Engine.time_scale, " ticks ", Engine.physics_ticks_per_second)
	_posto(rota._no_mundo(rota._no_livre(elyra)))
	await get_tree().physics_frame
	var r: Array
	# 1 e 2: de dentro da guilda até um chefe, a pé, e a volta até a Elyra
	r = await _andar([Vector2(357.5, 303.5)], {"perto": 4.0})
	_rel("andou: guilda até o Golem Ancestral, a pé (%s em %d s, a %.1f passos)" % [r[0], r[1], r[3]], r[0] == "chegou" and r[3] < 4.6 and r[2] == "")
	r = await _andar([elyra])
	_rel("andou: volta até a Elyra (%s em %d s, a %.1f passos)" % [r[0], r[1], r[3]], r[0] == "chegou" and r[3] < 2.6)
	# 3: pela estrada, longe
	r = await _andar([Vector2(161.5, 392.5)], {"perto": 4.0})
	_rel("andou: guilda até o Polifemo, pela estrada (%s em %d s, a %.1f passos)" % [r[0], r[1], r[3]], r[0] == "chegou" and r[3] < 4.6 and r[2] == "")
	r = await _andar([elyra])
	_rel("andou: volta do Polifemo (%s em %d s, a %.1f passos)" % [r[0], r[1], r[3]], r[0] == "chegou" and r[3] < 2.6)
	# 4: com o portal ativo, corta caminho
	var area: String = isl.nome_regiao(Iso.to_screen(Vector2(454.5, 386.5)))
	var pc: Node2D = viagem.portais_campo[area]
	player.pontos = {area: [pc.origem.x, pc.origem.y]}
	r = await _andar([Vector2(454.5, 386.5)], {"perto": 4.0})
	_rel("andou: guilda até o Guardião do Labirinto pelo portal '%s' (%s em %d s, a %.1f passos)" % [r[2], r[0], r[1], r[3]], r[0] == "chegou" and r[2] == area and r[3] < 4.6)
	_rel("portal não abriu a lista de destinos", viagem._painel == null)
	r = await _andar([elyra])
	_rel("andou: volta do Labirinto pelo portal '%s' (%s em %d s, a %.1f passos)" % [r[2], r[0], r[1], r[3]], r[0] == "chegou" and r[2] == area and r[3] < 2.6)
	_rel("a volta não abriu a lista de destinos", viagem._painel == null)
	# 5: ilha: fechada explica; aberta vai e volta pelos portais
	var il: Dictionary = viagem.ilhas()[0]
	var centro := Vector2(il.centro[0], il.centro[1])
	player.mago_real = false
	player.chefes_mortos = []
	r = await _andar([centro])
	_rel("ilha fechada: \"%s\"" % r[0], str(r[0]).contains("regente"))
	player.mago_real = true
	r = await _andar([centro])
	_rel("ilha sem o chefe: \"%s\"" % r[0], str(r[0]).contains("derrote"))
	player.chefes_mortos = ["dragao_vendaval"]
	r = await _andar([centro], {"perto": 4.0})
	_rel("andou: guilda até a ilha %s (%s em %d s, a %.1f passos)" % [r[2], r[0], r[1], r[3]], r[0] == "chegou" and r[2] == str(il.nome))
	r = await _andar([elyra])
	_rel("andou: da ilha até a Elyra (%s em %d s, a %.1f passos)" % [r[0], r[1], r[3]], r[0] == "chegou" and r[3] < 2.6)
	# 6: em cima do portal da cidade desde o começo (ele não dispara sozinho)
	_posto(Vector2(271.5, 346.5))
	await get_tree().physics_frame
	r = await _andar([Vector2(454.5, 386.5)], {"perto": 4.0})
	_rel("andou: saindo já de cima do portal (%s em %d s)" % [r[0], r[1]], r[0] == "chegou" and r[2] == area)
	# 7: um muro novo no meio do caminho
	player.pontos = {}
	_posto(Vector2(330.5, 349.5))
	await _muro(Vector2(338.0, 351.5))
	r = await _andar([Vector2(352.5, 355.5)])
	_rel("contornou um muro que não estava no mapa (%s em %d s)" % [r[0], r[1]], r[0] == "chegou")
	# 8: voando
	_posto(rota._no_mundo(rota._no_livre(elyra)))
	await get_tree().physics_frame
	player.voando = true
	var mascara: int = player.collision_mask
	player.collision_mask = 0
	r = await _andar([Vector2(161.5, 392.5)], {"perto": 4.0})
	_rel("voando: reto até o Polifemo (%s em %d s)" % [r[0], r[1]], r[0] == "chegou")
	var reto: Dictionary = rota.calcular(_pedido(Vector2(250.5, 380.5), [Vector2(161.5, 392.5)], {}, false, true))
	_rel("voando a rota é uma reta", reto.trechos[0].pontos.size() == 2)
	player.voando = false
	player.collision_mask = mascara
	# 9: o jogador assume o controle
	_posto(Vector2(330.5, 349.5))
	player.ir_para(Iso.to_screen(Vector2(410.5, 340.5)))
	for k in 60:
		await get_tree().physics_frame
	var andava: bool = player.caminho.ativo()
	player.target = player.global_position + Vector2(0, 90)
	for k in 3:
		await get_tree().physics_frame
	_rel("clique no chão cancela", andava and not player.caminho.ativo() and player.caminho.motivo_fim == "outro comando")
	_posto(Vector2(330.5, 349.5))
	player.ir_para(Iso.to_screen(Vector2(410.5, 340.5)))
	for k in 60:
		await get_tree().physics_frame
	andava = player.caminho.ativo()
	player.joy = Vector2(1, 0)
	for k in 3:
		await get_tree().physics_frame
	player.joy = Vector2.ZERO
	_rel("tecla de andar cancela", andava and not player.caminho.ativo())
	# 10: pelo quadro das missões (dois toques)
	_posto(Vector2(330.5, 349.5))
	player.task = Quests.tarefa_de(Quests.LISTA[0])
	hud.atualizar()
	hud.seguir("caca")
	hud.seguir("caca")
	var t := 0.0
	while player.caminho.ativo() and t < 400.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	var perto := 99.0
	for b: Vector2 in hud._bichos(str(player.task.type)):
		perto = minf(perto, Iso.to_grid(b).distance_to(Iso.to_grid(player.global_position)))
	_rel("dois toques na caçada: parou a %.1f passos de um monstro da missão (%s)" % [perto, player.caminho.motivo_fim], player.caminho.motivo_fim == "chegou" and perto < 7.0)
	# 11: quem dá as missões do começo, um depois do outro (dentro das casas, com móveis), e o baú da casa
	var fala := []
	for nome in ["Lira", "Borin", "Zaira", "Corvin", "Aveline", "Elyra"]:
		for n in get_tree().get_nodes_in_group("npcs"):
			if str(n.display_name).begins_with(nome):
				r = await _andar([Iso.to_grid(n.global_position)], {}, 200.0)
				fala.append("%s %.1f" % [nome, r[3]])
				if r[0] != "chegou" or r[3] > 2.5:
					_rel("cidade: chegar a %s (%s, a %.1f passos)" % [nome, r[0], r[3]], false)
				break
	for casa in get_tree().get_nodes_in_group("casas"):
		if casa.id == HouseStore.CASA_PRESENTE:
			r = await _andar([Iso.to_grid(casa.global_position)], {}, 200.0)
			fala.append("baú da casa %.1f" % r[3])
			_rel("cidade: chegar ao baú da casa (%s)" % r[0], r[0] == "chegou" and r[3] < 3.2)
	_rel("andou até quem dá as missões do começo: %s" % ", ".join(fala), fala.size() == 7)
	# 12: outro destino no meio da viagem (clique no mapa) troca de rumo sem parar
	_posto(Vector2(330.5, 349.5))
	player.ir_para(Iso.to_screen(Vector2(410.5, 340.5)))
	for k in 60:
		await get_tree().physics_frame
	player.ir_para(Iso.to_screen(Vector2(330.5, 352.5)))
	for k in 20:
		await get_tree().physics_frame
	_rel("novo destino no meio da viagem", player.caminho.ativo() and player.caminho._alvo.distance_to(Vector2(330.5, 352.5)) < 1.0)
	player.caminho.cancelar()
	_acelerado = false
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	_rel("passo de física do jogo nas caminhadas (o maior: %.4f s; o jogo usa 1/60, ou 1/30 em luta pesada)" % _passo_max, _passo_max < 0.034)
	var c: Node = player.caminho
	var medio: float = float(c.us_soma) / maxi(1, c.passos)
	var primeiro: int = _comecos[0]
	_comecos.sort()
	_rel("dar a ordem: a primeira %.1f ms, mediana %.1f ms" % [primeiro / 1000.0, _comecos[_comecos.size() / 2] / 1000.0], _comecos[_comecos.size() / 2] < 4000)
	print("ROTA     controle (conta fixa de %.2f ms): passou de 4 ms em %d de %d passos" % [_ctl_soma / 1000.0 / maxi(1, _ctl_n), _ctl_lentos, _ctl_n])
	_rel("linha principal: o seguidor gasta %.2f ms por passo; acima de 4 ms em %d de %d (buscador: %d de %d)" % [medio / 1000.0, c.passos_lentos, c.passos, rota.passos_lentos, rota.passos], medio < 500.0 and c.passos_lentos <= 3 + _ctl_lentos * 3 and rota.passos_lentos <= 3 + _ctl_lentos * 3)


func _muro(g: Vector2) -> void:
	var corpo := StaticBody2D.new()
	var cs := CollisionPolygon2D.new()
	cs.polygon = PackedVector2Array([Iso.to_screen(Vector2(-0.3, -5)), Iso.to_screen(Vector2(0.3, -5)), Iso.to_screen(Vector2(0.3, 5)), Iso.to_screen(Vector2(-0.3, 5))])
	corpo.add_child(cs)
	corpo.position = Iso.to_screen(g)
	isl.entities.add_child(corpo)
	await get_tree().physics_frame
	await get_tree().physics_frame
