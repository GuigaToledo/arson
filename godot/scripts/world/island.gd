## Parte 16 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p15.gd"


func _ready() -> void:
	Boot.step("mapa")
	map = WorldMap.load_file(MAP_PATH)
	Player.map_hash = FileAccess.get_file_as_string(MAP_PATH).hash()
	Ilhas.anexar(map)  # depois do hash: quem já jogava continua no mesmo lugar
	Actor.walkable = map.walkable
	Rules.sight_check = map.line_clear
	# zona segura: só a cidade murada (antes valia '#' e 'I' em qualquer lugar, e bichos da vila ficavam intocáveis)
	Rules.safe_check = func(pos: Vector2) -> bool:
		var gp := Iso.to_grid(pos)
		var tx := int(floor(gp.x))
		var ty := int(floor(gp.y))
		if tx >= CIDADE.position.x and tx <= CIDADE.end.x and ty >= CIDADE.position.y and ty <= CIDADE.end.y:
			return true  # dentro das muralhas (a vila abandonada e o resto do mapa não são zona segura)
		return Ilhas.seguro(gp)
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
	var testing: bool = Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("--teste")) or DisplayServer.get_name() == "headless"
	if "--teste-titulo" in OS.get_cmdline_user_args() or "--teste-inicio-app" in OS.get_cmdline_user_args():
		testing = false
	if testing:
		if not Chars.info(1).existe:
			Chars.create(1, "fogo", "Teste")
		Chars.use(1)
		start_game(1)
		return
	# app: confere atualização desde a tela inicial e a cada minuto, e se atualiza sozinho
	if AppUpdate.nativo():
		var up := AppUpdate.new()
		up.em_jogo = true
		add_child(up)
	# voltou de uma atualização automática: entra direto no mesmo personagem e no mesmo lugar
	var volta := AppUpdate.ler_retorno()
	var r := int(volta.get("slot", 0))
	if OS.has_feature("web") and JavaScriptBridge.eval("typeof window.ArsonNet !== 'undefined'", true):
		var rw := int(JavaScriptBridge.get_interface("ArsonNet").takeResume())
		r = rw if rw >= 1 else r
	if r >= 1 and r <= Chars.MAX and Chars.info(r).existe:
		Chars.use(r)
		start_game(r)
		_voltar_ao_lugar(volta, r)
		_mark_ok()
		return
	# ?autoteste=classe (só para testes automáticos): pula a tela inicial na vaga 4
	# (no computador, sem janela: --autoteste=classe na linha de comando)
	var at := ""
	for ua in OS.get_cmdline_user_args():
		if str(ua).begins_with("--autoteste="):
			at = str(ua).split("=")[1]
	if OS.has_feature("web") or at != "":
		if OS.has_feature("web"):
			at = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('autoteste') || ''", true))
		if MageClass.valid(at):
			var nm2 := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('nome') || 'Teste'", true)) if OS.has_feature("web") else "Teste"
			Chars.create(4, at, nm2)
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
	ts.inicio_app = AppUpdate.nativo() or "--teste-inicio-app" in _test_args()
	add_child(ts)
	ts.setup()
	Boot.step("tela inicial montada")
	_mark_ok()
	ts.chosen.connect(start_game)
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
		ts._select("agua")
		ts._name.text = "Aguinha"
		ts._create()
		await get_tree().create_timer(0.5).timeout
		print("TESTE titulo vaga=", Chars.slot, " classe=", player.classe, " cajado=", player.equipment.get_item(EquipSlot.Slot.MAIN_HAND).id, " salvo=", Chars.info(3), " nome=", player.display_name)


## Monstros longe de todos os jogadores saem do cálculo de física e voltam quando alguém chega.
## Mortos continuam contando o tempo de renascer.
func _descansar_longe() -> void:
	var gente: Array = [Iso.to_grid(player.global_position)]
	for r in get_tree().get_nodes_in_group("remote_players"):
		gente.append(Iso.to_grid(r.global_position))
	var carregados := 0
	for m in get_tree().get_nodes_in_group("monsters"):
		if m.corpo_depois:
			var gm := Iso.to_grid(m.global_position)
			for p: Vector2 in gente:
				# poucos por vez, para não dar engasgo
				if carregados < 3 and gm.distance_squared_to(p) < 30.0 * 30.0 and Actor.corpo_pronto(m.body_path):
					m.carregar_corpo()
					carregados += 1
					break
		var perto: bool = m.dead or m.info.get("dummy", false)
		if not perto:
			var g := Iso.to_grid(m.global_position)
			for p: Vector2 in gente:
				if g.distance_squared_to(p) < LONGE_TILES * LONGE_TILES:
					perto = true
					break
		var modo := Node.PROCESS_MODE_INHERIT if perto else Node.PROCESS_MODE_DISABLED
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
			_cull_t = 0.5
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
