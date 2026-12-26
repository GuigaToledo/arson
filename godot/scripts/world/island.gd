## Parte 16 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p15.gd"


func _ready() -> void:
	for ua in OS.get_cmdline_user_args():
		if str(ua).begins_with("--teste-conta-rede="):
			await preload("res://scripts/world/teste_conta.gd").run(get_tree(), str(ua).split("=", true, 1)[1])
			return
	# não monta o mundo: só confere usuário, senha e nome neste computador
	if "--teste-conta" in OS.get_cmdline_user_args():
		var ok_conta: bool = await Conta.teste()
		print("CONTA %s" % ("OK" if ok_conta else "FALHOU"))
		get_tree().quit(0 if ok_conta else 1)
		return
	UiKit.vestir_tema()
	Boot.step("mapa")
	map = WorldMap.load_file(MAP_PATH)
	Player.map_hash = FileAccess.get_file_as_string(MAP_PATH).hash()
	Ilhas.anexar(map)  # depois do hash: quem já jogava continua no mesmo lugar
	Actor.walkable = map.walkable
	Actor.limite = Rect2(2.0, 2.0, map.w - 4.0, map.h - 4.0)  # a borda do mapa é uma barreira
	Rules.sight_check = map.line_clear
	# a cidade murada tem luta e duelo (quem protege são os guardas); segura mesmo, só a vila dos iniciantes e a chegada das ilhas
	Rules.city_check = func(pos: Vector2) -> bool:
		var gp := Iso.to_grid(pos)
		var tx := int(floor(gp.x))
		var ty := int(floor(gp.y))
		return tx >= CIDADE.position.x and tx <= CIDADE.end.x and ty >= CIDADE.position.y and ty <= CIDADE.end.y
	Rules.safe_check = func(pos: Vector2) -> bool:
		var gp := Iso.to_grid(pos)
		return Ilhas.seguro(gp) or load("res://scripts/game/vila.gd").seguro(gp)
	var cm := CanvasModulate.new()
	cm.color = Color(0.34, 0.31, 0.32)
	add_child(cm)
	var sun := DirectionalLight2D.new()
	sun.color = Color(1.0, 0.78, 0.55)
	sun.energy = 0.22
	sun.rotation_degrees = 35.0
	# sombras do sol por oclusor saíam como faixas retas e duras; agora cada peça tem sombra
	# macia própria no chão (prop.gd), e só as luzes de perto (lampiões) projetam sombra
	sun.shadow_enabled = false
	sun.shadow_color = Color(0, 0, 0, 0.45)
	sun.max_distance = 600.0
	add_child(sun)
	day_night = DayNight.new()
	day_night.cm = cm
	day_night.sun = sun
	add_child(day_night)
	Boot.step("chão")
	_build_ground()
	fundos = Node2D.new()
	fundos.name = "Interiores"
	add_child(fundos)
	entities = Node2D.new()
	entities.name = "Entidades"
	entities.y_sort_enabled = true
	add_child(entities)
	Boot.step("construções")
	_build_buildings()
	Boot.step("detalhes")
	_build_details()
	Boot.step("cidade murada")
	_build_cidade()
	Boot.step("luzes")
	_build_lights()
	Boot.step("regiões e monstros")
	_build_regions()
	Boot.step("rochas de minério")
	load("res://scripts/world/rocha.gd").espalhar(self)
	load("res://scripts/world/cardume.gd").espalhar(self)
	Boot.step("cogumelos e cristais")
	_build_glow()
	Boot.step("detalhes do chão")
	_decals = GroundDecals.build(self, map)
	_safety()
	Boot.step("tela inicial")
	add_to_group("qualidade")
	# câmera da tela inicial (o mundo aparece escuro ao fundo)
	var intro := Camera2D.new()
	intro.name = "CameraInicial"
	intro.position = Iso.to_screen(map.spawn) + Vector2(0, -40)
	intro.zoom = Vector2(1.3, 1.3)
	add_child(intro)
	intro.make_current()
	# Windows: atalhos de tela cheia (F11 e Alt+Enter)
	if AppUpdate.no_pc():
		get_tree().root.add_child.call_deferred(preload("res://scripts/app/tela.gd").new())
	Chars.migrate()
	Conta.restaurar()
	if Conta.logado():
		Chars.migrate()
	var testing: bool = Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("--teste")) or DisplayServer.get_name() == "headless"
	if "--teste-titulo" in OS.get_cmdline_user_args() or "--teste-conta-telas" in OS.get_cmdline_user_args() or "--teste-fototitulo" in OS.get_cmdline_user_args() or "--teste-foco" in OS.get_cmdline_user_args() or "--teste-inicio-app" in OS.get_cmdline_user_args() or "--teste-abertura" in OS.get_cmdline_user_args():
		testing = false
	if testing:
		if not Chars.info(1).existe:
			Chars.create(1, "fogo", "Teste")
		Chars.use(1)
		start_game(1)
		return
	# app: confere atualização desde a tela inicial e a cada minuto, e se atualiza sozinho
	if AppUpdate.no_pc():
		var up := AppUpdate.new()
		up.em_jogo = true
		add_child(up)
	# voltou de uma atualização automática: entra direto no mesmo personagem e no mesmo lugar
	var volta := AppUpdate.ler_retorno()
	var r := int(volta.get("slot", 0))
	if r >= 1 and Conta.logado():      # com conta: segura a conta e pega o mais novo, como na tela de personagens
		var pr: Dictionary = await Conta.preparar(r)
		if not pr.get("ok", false) and str(pr.get("erro", "")) != "Sem internet.":
			r = 0
	if r >= 1 and r <= Chars.MAX and Chars.info(r).existe and Chars.info(r).vocacao != "":
		Chars.use(r)
		start_game(r)
		_voltar_ao_lugar(volta, r)
		_mark_ok()
		return
	# --autoteste=classe (só para testes automáticos): pula a tela inicial na vaga 4
	var at := ""
	for ua in OS.get_cmdline_user_args():
		if str(ua).begins_with("--autoteste="):
			at = str(ua).split("=")[1]
	if at != "":
		if MageClass.valid(at):
			Chars.create(4, at, "Teste")
			Chars.use(4)
			start_game(4)
			for k in player.skills:
				player.skills[k] = [40, 0.0]
			get_tree().create_timer(12.0).timeout.connect(func():
				player.mp = player.max_mp
				player.cast_spell(player.elem_a() + ":5")
				player.mp = player.max_mp
				player.cast_spell("luz:2"))
			return
	var ts := TitleScreen.new()
	ts.inicio_app = AppUpdate.no_pc() or "--teste-inicio-app" in _test_args()
	add_child(ts)
	ts.setup()
	if "--teste-fototitulo" in _test_args():
		preload("res://scripts/world/fotos_menu.gd").titulo(ts, _test_args())
	if "--teste-foco" in _test_args():
		preload("res://scripts/world/teste_foco.gd").ligar(get_tree())
	if "--teste-conta-telas" in _test_args():
		preload("res://scripts/world/teste_conta.gd").telas(ts)
	Boot.step("tela inicial montada")
	_mark_ok()
	ts.chosen.connect(start_game)
	if "--teste-abertura" in OS.get_cmdline_user_args():
		(load("res://scripts/ui/teste_abertura.gd") as GDScript).rodar(self, ts)
		return
	# inspeção visual: --pagina-titulo=vagas|atualizacoes abre direto essa página
	for ua in OS.get_cmdline_user_args():
		if str(ua) == "--pagina-titulo=vagas":
			ts._show_slots()
		elif str(ua) == "--pagina-titulo=atualizacoes":
			ts._show_updates()
	if "--teste-titulo" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.5).timeout
		Chars.delete(3)
		ts._show_create(3)
		ts._ir_etapa("classe")
		ts._select(MageClass.CRIAVEIS[0])
		print("TESTE titulo cartas=", ts._cards.size(), " criaveis=", MageClass.CRIAVEIS)
		ts._ir_etapa("nome")
		ts._name.text = "Aguinha"
		ts._create()
		await get_tree().create_timer(0.5).timeout
		print("TESTE titulo vaga=", Chars.slot, " classe=", player.classe, " cajado=", player.equipment.get_item(EquipSlot.Slot.MAIN_HAND).id, " salvo=", Chars.info(3), " nome=", player.display_name)


const FATIAS := 5
var _fatia := 0
var _varre := 0


## Monstros longe de todos os jogadores saem do cálculo de física e voltam quando alguém chega.
## Mortos continuam contando o tempo de renascer.
func _descansar_longe() -> void:
	var gente: Array = [Iso.to_grid(player.global_position)]
	for r in get_tree().get_nodes_in_group("remote_players"):
		gente.append(Iso.to_grid(r.global_position))
	# no celular a tela mostra uns 12 tiles: calcular até 34 punha mais de cem monstros no quadro
	var limite := LONGE_CEL if Settings.is_mobile() else LONGE_TILES
	var carregados := 0
	var moradores := 0
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if n.corpo_depois and moradores < 1:
			var gn := Iso.to_grid(n.global_position)
			for p: Vector2 in gente:
				if gn.distance_squared_to(p) < 24.0 * 24.0 and Actor.corpo_pronto(n.body_path):
					n.carregar_corpo()
					moradores += 1
					break
	# uma fatia dos monstros por vez: conferir os mil de uma vez engasgava o quadro
	var todos := get_tree().get_nodes_in_group("monsters")
	_fatia = (_fatia + 1) % FATIAS
	if Time.get_ticks_msec() > _varre:
		_varre = Time.get_ticks_msec() + 10000
		Actor.varrer_corpos()
	for i in range(_fatia, todos.size(), FATIAS):
		var m: Node = todos[i]
		if not m.corpo_depois and m.foe == null and not m.info.get("dummy", false) and m.body_path.begins_with("res://assets/monstros/"):
			var gl := Iso.to_grid(m.global_position)
			if gente.all(func(p: Vector2): return gl.distance_squared_to(p) > 46.0 * 46.0):
				m.largar_corpo()
		if m.corpo_depois:
			var gm := Iso.to_grid(m.global_position)
			for p: Vector2 in gente:
				# poucos por vez, para não dar engasgo
				if carregados < 1 and gm.distance_squared_to(p) < 30.0 * 30.0 and Actor.corpo_pronto(m.body_path):
					m.carregar_corpo()
					carregados += 1
					break
		# reserva de chefe: morta e invisível até ser chamada, não precisa ser calculada
		var guardada: bool = m.reserva and not m.reserva_ativa
		var boneco: bool = m.info.get("dummy", false)
		var perto: bool = not guardada and boneco
		if not perto and not guardada:
			var g := Iso.to_grid(m.global_position)
			for p: Vector2 in gente:
				if g.distance_squared_to(p) < limite * limite:
					perto = true
					break
		# morto longe continua contando o tempo para renascer, mas não é desenhado
		var modo := Node.PROCESS_MODE_INHERIT if perto or (m.dead and not guardada) else Node.PROCESS_MODE_DISABLED
		if m.process_mode != modo:
			m.process_mode = modo
		# longe também sai do desenho: centenas de corpos parados pesavam na ordenação de cada quadro
		if not perto and m.visible:
			m.visible = false
			m.set_meta("oculto_longe", true)
		elif perto and m.has_meta("oculto_longe"):
			m.remove_meta("oculto_longe")
			m.visible = true


func _process(delta: float) -> void:
	if player != null:
		Prop.update_fades(player, delta)
		_cull_t -= delta
		if _cull_t <= 0.0:
			_cull_t = 0.5 / FATIAS
			_descansar_longe()


## Qualidade mudou (Perf): chão mais simples e menos luzes decorativas nos níveis baixos.
func on_quality(lv: int) -> void:
	if _ground_mat:
		_ground_mat.set_shader_parameter("q", 0 if lv <= 2 else (1 if lv <= 4 else 2))
	GlowProps.apply_quality()
	if _decals:
		# celular: milhares de detalhes do chão pesam no processamento (nível 2 caía de 60 para 22 FPS)
		_decals.visible = lv >= 2 and not Settings.is_mobile()


## Medição por partes (--teste-fps-partes): em cada lugar, desliga uma parte do mundo por vez
## (detalhes do chão, cenário, chão, monstros, moradores, tela, luzes) para achar o que pesa.
func _teste_fps_partes() -> void:
	await get_tree().create_timer(6.0).timeout
	player.immortal_t = 900.0
	Settings.quality = 3
	Settings.level_now = 5
	var partes := {
		"detalhes_chao": func(): return find_children("DetalhesDoChao", "", true, false),
		"cenario": func(): return get_tree().get_nodes_in_group("cenario"),
		"chao": func(): return find_children("Chao", "", true, false),
		"monstros": func(): return get_tree().get_nodes_in_group("monsters"),
		"moradores": func(): return get_tree().get_nodes_in_group("npcs"),
		"tela": func(): return get_tree().root.find_children("*", "", true, false).filter(func(n): return n is Hud),
	}
	var so_hud := "--teste-fps-hud" in _test_args()
	var lugares := [["vila", VILA_CENTRO], ["campo", Vector2(120, 215)], ["ilha_ecos", Ilhas.ponto("chegada") + Vector2(20, 0)]]
	if so_hud:
		lugares = [lugares[0]]
	for lugar in lugares:
		player.global_position = Iso.to_screen(lugar[1])
		player.camera.reset_smoothing()
		await get_tree().create_timer(8.0).timeout
		await _medir(str(lugar[0]), 4.0)
		if so_hud:
			# cena parada (monstros e moradores visíveis, mas congelados) e cada parte da tela
			# alternando escondida e visível, para tirar o ruído
			for g in ["monsters", "npcs"]:
				for n in get_tree().get_nodes_in_group(g):
					n.process_mode = Node.PROCESS_MODE_DISABLED
			player.process_mode = Node.PROCESS_MODE_DISABLED
			await get_tree().create_timer(1.0).timeout
			var hud: Node = partes.tela.call()[0]
			var raiz: Node = hud
			for c in hud.get_children():
				if c.get_child_count() > raiz.get_child_count() or raiz == hud:
					raiz = c
			for filho in raiz.get_children():
				if not (filho is CanvasItem) or not filho.visible:
					continue
				var com := 0.0
				var sem := 0.0
				for k in 3:
					com += await _ms_quadro(1.5)
					filho.visible = false
					sem += await _ms_quadro(1.5)
					filho.visible = true
				print("FPS parte %s %s: com=%.2fms sem=%.2fms ganho=%.2fms" % [filho.name, filho.get_class(), com / 3.0, sem / 3.0, (com - sem) / 3.0])
			continue
		for nome in partes:
			var nos: Array = partes[nome].call()
			var antes := {}
			for n in nos:
				if n is CanvasItem or n is CanvasLayer:
					antes[n] = [n.visible, n.process_mode]
					n.visible = false
					n.process_mode = Node.PROCESS_MODE_DISABLED
			await get_tree().create_timer(1.0).timeout
			await _medir("%s_sem_%s(%d)" % [lugar[0], nome, antes.size()])
			for n in antes:
				if is_instance_valid(n):
					n.visible = antes[n][0]
					n.process_mode = antes[n][1]
	print("FPS fim")


## Tempo médio de quadro (ms) durante `dur` segundos.
func _ms_quadro(dur: float) -> float:
	await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < int(dur * 1000000.0):
		await get_tree().process_frame
		n += 1
	return (Time.get_ticks_usec() - t0) / 1000.0 / maxf(n, 1)

## Teste das casas e muralhas: sonda a física em cada parede (bloqueia), no vão da porta (livre) e
## dos dois lados de cada tile de muralha (bloqueia por dentro e por fora).
func _teste_casas() -> void:
	for f in 30:
		await get_tree().physics_frame
	var esp := get_world_2d().direct_space_state
	var solido := func(gp: Vector2) -> Array:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = Iso.to_screen(gp)
		q.collision_mask = 1
		q.exclude = [player.get_rid()]
		var r := []
		for h in esp.intersect_point(q, 8):
			r.append(str(h.collider.name))
		return r
	var falhas := 0
	for id in predios:
		var b: Building = predios[id]
		var w := b.medida().x
		var h := b.medida().y
		var d0 := b.door_u - Building.DOOR_W * 0.5
		var d1 := b.door_u + Building.DOOR_W * 0.5
		var tw := Building.TW_T * 0.5
		var furos: Array = []
		var sem_vao := h - tw if b.atras else tw  # parede inteira
		var com_vao := tw if b.atras else h - tw  # parede da porta
		for i in 40:
			var u := (i + 0.5) / 40.0
			for p: Vector2 in [Vector2(u * w, sem_vao), Vector2(tw, u * h), Vector2(w - tw, u * h)]:
				if solido.call(b.og + b.local(p)).is_empty():
					furos.append(p)
			var px := u * w
			if (px < d0 - 0.05 or px > d1 + 0.05) and solido.call(b.og + b.local(Vector2(px, com_vao))).is_empty():
				furos.append(Vector2(px, com_vao))
		var porta: Array = solido.call(b.porta(-0.15))
		if not furos.is_empty() or not porta.is_empty():
			falhas += 1
		print("CASA %s furos=%d %s porta=%s" % [id, furos.size(), str(furos.slice(0, 3)), str(porta)])
	var mur_furos := 0
	var exemplos: Array = []
	for y in map.h:
		for x in map.w:
			if map.at(x, y) != "M":
				continue
			for o: Vector2 in [Vector2(0.1, 0.5), Vector2(0.9, 0.5), Vector2(0.5, 0.1), Vector2(0.5, 0.9)]:
				if solido.call(Vector2(x, y) + o).is_empty():
					mur_furos += 1
					if exemplos.size() < 6:
						exemplos.append(Vector2(x, y) + o)
	print("MURALHA furos=%d %s" % [mur_furos, str(exemplos)])
	print("CASAS ", "ok" if falhas == 0 and mur_furos == 0 else "FALHOU")
	get_tree().quit()

## Diagnóstico da vila: cada parte alternada (com/sem, 3 vezes) com o herói parado e sem
## automação, para medir o custo de cada uma sem o ruído das lutas.
func _teste_vila_ab() -> void:
	await get_tree().create_timer(5.0).timeout
	player.immortal_t = 900.0
	Settings.quality = 5
	Settings.level_now = 5
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.camera.reset_smoothing()
	await get_tree().create_timer(12.0).timeout
	var grupos := {
		"monstros": func(): return get_tree().get_nodes_in_group("monsters"),
		"moradores": func(): return get_tree().get_nodes_in_group("npcs"),
		"detalhes_chao": func(): return find_children("DetalhesDoChao", "", true, false),
		"cenario": func(): return get_tree().get_nodes_in_group("cenario"),
		"predios": func(): return predios.values(),
		"tela": func(): return get_tree().root.find_children("*", "", true, false).filter(func(n): return n is Hud),
		"luzes": func(): return get_tree().root.find_children("*", "PointLight2D", true, false),
	}
	print("AB base %.2fms prims=%d" % [await _ms_quadro(3.0), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	for nome in grupos:
		var nos: Array = grupos[nome].call()
		var com := 0.0
		var sem := 0.0
		for k in 3:
			com += await _ms_quadro(1.5)
			for n in nos:
				if is_instance_valid(n):
					n.set_meta("_ab", [n.get("visible"), n.process_mode])
					if n is CanvasItem or n is CanvasLayer:
						n.visible = false
					n.process_mode = Node.PROCESS_MODE_DISABLED
			sem += await _ms_quadro(1.5)
			for n in nos:
				if is_instance_valid(n) and n.has_meta("_ab"):
					var a: Array = n.get_meta("_ab")
					if n is CanvasItem or n is CanvasLayer:
						n.visible = a[0]
					n.process_mode = a[1]
		print("AB %s(%d): com=%.2fms sem=%.2fms custo=%.2fms" % [nome, nos.size(), com / 3.0, sem / 3.0, (com - sem) / 3.0])
		if nome == "monstros":
			# o resto é medido com os monstros congelados (o herói imortal junta a vila toda em volta)
			for m in nos:
				m.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().quit()
