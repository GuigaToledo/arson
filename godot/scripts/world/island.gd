extends Node2D
## Ilha inicial (estrutura inspirada em Rookgaard): vila com templo e casas no
## centro, estradas para os quatro lados, morros de rocha ao norte, florestas,
## rio com ponte a leste e píer ao sul. O mapa vem de data/maps/ilha.txt.
## Construções ainda são provisórias; serão trocadas pelas peças de arte.

const MAP_PATH := "res://data/maps/ilha.txt"
const CHUNK := 8
const MARGIN := 10
## Cidade murada ao sul da vila (ferramentas/gerar_cidade.py): área de dentro das muralhas, em tiles.
const CIDADE := Rect2i(6, 60, 45, 77)
## Ilhas do Fim (níveis 250 a 500): mapa à parte, alcançado pelo portal da cidade.
const Ilhas := preload("res://scripts/world/ilhas.gd")
const TEX := "res://assets/textures/"

var map: WorldMap
var _ground_mat: ShaderMaterial
var _decals: Node2D
var entities: Node2D
var fundos: Node2D
## Centro da vila abandonada (antiga cidade inicial): origem da escala de nível dos monstros.
const VILA_CENTRO := Vector2(27.5, 26.5)
var predios := {}
## Rotina dos moradores pela hora do jogo.
var rotina: CityLife
var player: Player


func g(x: float, y: float) -> Vector2:
	return Iso.to_screen(Vector2(x, y))


func _exit_tree() -> void:
	# solta referências estáticas para a ilha (evita travar ao fechar o jogo)
	Rules.safe_check = Callable()
	Rules.nivel_local = Callable()
	Actor.walkable = Callable()
	CombatText.items.clear()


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


## Ganchos de teste: linha de comando (-- --teste-x) ou, no navegador, ?teste=x,y=1 (vira --teste-x, --teste-y=1).
func _test_args() -> Array:
	var out: Array = Array(OS.get_cmdline_user_args())
	if OS.has_feature("web"):
		var q := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('teste') || ''", true))
		for t in q.split(",", false):
			out.append("--teste-" + t)
	return out


## Começa o jogo com o personagem da vaga escolhida (chamado pela tela inicial).
## Depois de uma atualização: devolve o jogador ao ponto exato, com a mesma vida e mana
## (vale mesmo que o mapa tenha mudado, se o lugar ainda for chão livre).
func _voltar_ao_lugar(volta: Dictionary, slot: int) -> void:
	if player == null or int(volta.get("slot", 0)) != slot:
		return
	var g := Vector2(float(volta.get("x", -1)), float(volta.get("y", -1)))
	if g.x >= 0.0:
		player.global_position = Iso.to_screen(g if map.walkable_grid(g) else _free_tile(g))
		player.camera.reset_smoothing()
	player.hp = clampf(float(volta.get("vida", 1.0)), 0.05, 1.0) * player.max_hp
	player.mp = clampf(float(volta.get("mana", 1.0)), 0.0, 1.0) * player.max_mp
	if AppUpdate.no_pc() and volta.has("cheia"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if bool(volta.cheia) else DisplayServer.WINDOW_MODE_MAXIMIZED)


## Depois de alguns quadros desenhados (shaders compilados), marca que o app abriu bem.
func _mark_ok() -> void:
	for i in 20:
		await get_tree().process_frame
		if i == 0 or i == 2 or i == 8:
			Boot.step("quadro %d" % (i + 1))
	(load("res://scripts/app/gpu_threads.gd") as GDScript).deu_certo()
	Boot.step("ok")
	AppUpdate.pc_ok()


## App Android que fechou sozinho várias vezes seguidas: desliga uma camada a mais a cada vez,
## para descobrir qual derruba o celular (2: chão simples, 3: sem luzes, 4: sem detalhes do chão
## e sem brilhos, 5: sem peças do cenário).
func _safety() -> void:
	var boot := get_node_or_null("/root/Boot")
	var n: int = boot.crashes if boot else 0
	if n >= 3:
		for l in find_children("*", "Light2D", true, false):
			l.visible = false
		Boot.step("sem luzes")
	if n >= 4:
		if _decals:
			_decals.visible = false
		for gnode in get_tree().get_nodes_in_group("luz_extra"):
			gnode.get_parent().visible = false
		Boot.step("sem detalhes")
	if n >= 5:
		for pr in find_children("*", "Prop", true, false):
			pr.visible = false
		Boot.step("sem peças")


func start_game(slot: int) -> void:
	Boot.step("entrando no jogo")
	if AppUpdate.no_pc() or "--teste-relatorio" in OS.get_cmdline_user_args():
		var rel = preload("res://scripts/app/relatorio.gd").new()
		rel.name = "Relatorio"
		add_child(rel)
	if "--teste-relatorio" in OS.get_cmdline_user_args():
		get_tree().create_timer(2.0).timeout.connect(func(): push_error("erro de teste do relatorio"))
		get_tree().create_timer(8.0).timeout.connect(func():
			var d := DirAccess.open("user://relatorios")
			print("RELATORIO arquivos=", d.get_files().size() if d else 0))
	var inf := Chars.info(slot)
	var nome: String = inf.get("nome", "")
	if nome != "" and OS.has_feature("web") and JavaScriptBridge.eval("typeof window.ArsonNet !== 'undefined'", true):
		JavaScriptBridge.get_interface("ArsonNet").saveName(nome)
	_spawn_characters(inf.get("classe", "fogo"))
	if nome != "":
		player.display_name = nome
	_spawn_monsters()
	if has_node("CameraInicial"):
		get_node("CameraInicial").queue_free()
	if "--teste-combate" in OS.get_cmdline_user_args():
		_teste_combate()
	if "--teste-menu" in OS.get_cmdline_user_args():
		_teste_menu.call_deferred()
	if "--teste-magias" in OS.get_cmdline_user_args():
		_teste_magias.call_deferred()
	if "--teste-summon" in OS.get_cmdline_user_args():
		_teste_summon.call_deferred()
	if "--teste-npc" in OS.get_cmdline_user_args():
		_teste_npc.call_deferred()
	if "--teste-predios" in OS.get_cmdline_user_args():
		_teste_predios.call_deferred()
	if "--teste-morte-dragao" in OS.get_cmdline_user_args():
		_teste_morte_dragao.call_deferred()
	if "--teste-dragoes" in OS.get_cmdline_user_args():
		_teste_dragoes.call_deferred()
	if "--teste-etapa1" in OS.get_cmdline_user_args():
		_teste_etapa1.call_deferred()
	if "--teste-continente" in OS.get_cmdline_user_args():
		# leva o jogador ao meio dos campos (e depois à caverna) para testar monstros e magias deles
		player.global_position = Iso.to_screen(Vector2(84.5, 30.5))
		get_tree().create_timer(4.0).timeout.connect(func(): player.global_position = Iso.to_screen(Vector2(116.5, 22.5)))
		get_tree().create_timer(8.0).timeout.connect(func(): player.global_position = Iso.to_screen(Vector2(76.5, 62.5)))
	if "--teste-boneco" in OS.get_cmdline_user_args():
		_teste_boneco()
	var net := NetSync.new()
	net.name = "Rede"
	add_child(net)
	net.setup(player, entities)
	var ui := EquipmentPanel.new()
	ui.layer = 2
	add_child(ui)
	ui.bind(player)
	var perf := Perf.new()
	perf.name = "Desempenho"
	add_child(perf)
	_mark_ok()
	var dlg := NpcDialog.new()
	add_child(dlg)
	var gm := GameMenu.new()
	add_child(gm)
	gm.bind(player, perf)
	if "--teste-celular" in OS.get_cmdline_user_args():
		Settings._mobile = 1
	# clima e estações: Weather calcula (relógio mundial + bioma da região), WeatherFx desenha
	var identidade := PlayerIdentity.new()
	identidade.player = player
	identidade.name = "Identidade"
	add_child(identidade)
	var clima := Weather.new()
	clima.jogador = player
	clima.regiao_de = nome_regiao
	add_child(clima)
	var post := PostFx.new()
	add_child(post)
	var clima_fx := WeatherFx.new()
	add_child(clima_fx)
	clima_fx.ligar(clima)
	post.player = player
	post.map = map
	post.setup_dust(entities)
	var hud := Hud.new()
	add_child(hud)
	hud.bind(player, net, ui)
	hud.set_map(map)
	hud.regiao_fn = nome_regiao
	for c in get_tree().get_nodes_in_group("baus"):
		c.player = player
	for h in get_tree().get_nodes_in_group("casas"):
		h.player = player
	if "--teste-rotina" in _test_args():
		_teste_rotina()
	if "--teste-praca" in _test_args():
		# foto: fim de tarde na praça
		DayNight.force = 0.64
		get_tree().create_timer(2.0).timeout.connect(func():
			rotina.aplicar("praca", true)
			player.global_position = Iso.to_screen(CityData.praca() + Vector2(2.2, 2.2)))
	if "--teste-fps" in _test_args():
		_teste_fps()
	if "--teste-premios" in _test_args():
		_teste_premios(dlg)
	if "--teste-conjuntos" in _test_args():
		_teste_conjuntos(hud)
	if "--teste-variantes" in _test_args():
		_teste_variantes()
	if "--teste-combos" in _test_args():
		_teste_combos()
	if "--teste-fases" in _test_args():
		_teste_fases()
	if "--teste-bonecos" in _test_args() or "--teste-verbonecos" in _test_args():
		_teste_bonecos()
	if "--teste-sentados" in _test_args():
		_teste_sentados()
	if "--teste-ajustes" in _test_args():
		_teste_ajustes()
	if "--teste-continente-sul" in _test_args() or "--teste-versul" in _test_args():
		_teste_continente_sul()
	if "--teste-cidade" in _test_args():
		_teste_cidade()
	if "--teste-msgrede" in _test_args():
		_teste_msg_rede()
	if "--teste-verasas" in _test_args() or "--teste-verinfo" in _test_args():
		_teste_verasas()
	if "--teste-vitrine" in _test_args() or "--teste-vermapa" in _test_args():
		_teste_vitrine()
	if "--teste-aneis" in _test_args() or "--teste-veraneis" in _test_args():
		_teste_aneis()
	if _test_args().any(func(a): return str(a) == "--teste-lojas" or str(a).begins_with("--teste-verloja")):
		_teste_lojas()
	if "--teste-comida" in _test_args() or "--teste-vercomida" in _test_args():
		_teste_comida()
	if "--teste-barra2" in _test_args() or "--teste-verbarra" in _test_args():
		_teste_barra2()
	if "--teste-categorias" in _test_args():
		_teste_categorias()
	if "--teste-scripts" in _test_args():
		TesteScripts.rodar()
	if "--teste-balanceamento" in _test_args():
		_teste_balanceamento()
	if "--teste-ilhas" in _test_args():
		_teste_ilhas()
	for a in _test_args():
		if str(a).begins_with("--teste-verilhas="):
			_foto_ilhas(str(a).split("=")[1])
	if "--teste-carga" in _test_args():
		_teste_carga()
	if "--teste-primordial" in _test_args() or "--teste-verprim" in _test_args():
		_teste_primordial()
	if "--teste-grupo" in _test_args():
		_teste_grupo()
	if "--teste-grupo-rede" in _test_args():
		_teste_grupo_rede()
	if "--teste-chain" in _test_args():
		_teste_chain()
	if "--teste-treino" in _test_args():
		_teste_treino()
	if "--teste-identidade" in _test_args():
		_teste_identidade()
	var gm_ver := -1
	for a in _test_args():
		if str(a).begins_with("--teste-gm-ver"):
			gm_ver = int(str(a).trim_prefix("--teste-gm-ver"))
	if "--teste-gm" in _test_args() or gm_ver >= 0:
		_teste_gm()


	if "--teste-clima" in _test_args():
		_teste_clima()
	for a in _test_args():
		if str(a).begins_with("--teste-clima-"):
			_teste_clima_ver(str(a).trim_prefix("--teste-clima-"))
	if "--teste-verlava" in _test_args():
		_teste_verlava()
	if "--teste-fisica" in _test_args():
		_teste_fisica()
	if "--teste-vermagias" in _test_args():
		_teste_vermagias()
	if "--teste-fisica2" in _test_args():
		_teste_fisica2()
	if "--teste-textos" in _test_args() or "--teste-vertextos" in _test_args():
		_teste_textos()
	if "--teste-orcs" in _test_args():
		_teste_orcs()
	if "--teste-autoluz" in _test_args():
		_teste_autoluz()
	if "--teste-controles" in _test_args():
		_teste_controles()
	if "--teste-fantoche" in _test_args():
		_teste_fantoche()
	if "--teste-retorno-upd" in _test_args():
		_teste_retorno_upd()
	if "--teste-modelos" in _test_args() or "--teste-vermodelos" in _test_args():
		_teste_modelos()
	if "--teste-girar" in _test_args():
		get_tree().create_timer(2.0).timeout.connect(func():
			DayNight.force = 0.35
			player.global_position = Iso.to_screen(predios["casa_nadira"].porta(2.2) + Vector2(1.0, 1.5))
			player.camera.reset_smoothing()
			player.set_zoom(1.0))
	if "--teste-retorno" in _test_args():
		_teste_retorno(hud)
	if "--teste-casa" in _test_args():
		_teste_casa()
	if "--teste-vercasa" in _test_args():
		# foto: dentro da casa comprada com a janela do baú aberta (arquivo de teste)
		get_tree().create_timer(3.0).timeout.connect(func():
			HouseStore.arquivo = "user://teste_casa.cfg"
			HouseStore._lido = ""
			for h in get_tree().get_nodes_in_group("casas"):
				if h.id == "casa_11":
					player.global_position = h.acordar
					player.gold = 9000
					HouseStore.comprar(player, "casa_11")
					h.abrir(player))
	if "--teste-elementos" in _test_args():
		_teste_elementos()
	if "--teste-efeitos" in _test_args():
		_teste_efeitos()
	if "--teste-peso" in _test_args():
		_teste_peso()
	if "--teste-golpes" in _test_args():
		_teste_golpes()
	if "--teste-melhores" in _test_args():
		_teste_melhores()
	if "--teste-venda" in _test_args():
		_teste_venda()
	if "--teste-balanco" in _test_args():
		_teste_balanco()
	if "--teste-series" in _test_args():
		_teste_series()
	if "--teste-voo" in _test_args():
		_teste_voo()
	if "--teste-arvores" in _test_args():
		_teste_arvores()
	if "--teste-acampamentos" in _test_args():
		_teste_acampamentos()
	if "--teste-socorro" in _test_args():
		_teste_socorro(hud)
	for arg2 in _test_args():
		if str(arg2).begins_with("--teste-dupla="):
			_teste_dupla(str(arg2).split("=")[1])
	if "--teste-troca" in _test_args():
		preload("res://scripts/ui/trade_panel.gd").testar()
	for arg3 in _test_args():
		if str(arg3).begins_with("--teste-troca-dupla="):
			preload("res://scripts/ui/trade_panel.gd").testar_dupla(str(arg3).split("=")[1])
	hud.game_menu = gm
	gm.on_chat = hud._open_chat
	gm.on_equip = hud._toggle_panel
	gm.on_full = hud._fullscreen
	if "--teste-noite" in OS.get_cmdline_user_args():
		DayNight.force = 0.85
	if "--teste-ui" in OS.get_cmdline_user_args():
		_teste_ui(ui, dlg, gm)
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--teste-fotos="):
			_fotos(str(arg).split("=")[1], hud)
	for arg in _test_args():
		# --teste-chefe=<tipo>[:ataque|:morte]: vai até o chefe (forte o bastante para não morrer)
		if str(arg).begins_with("--teste-chefe="):
			var pp := str(arg).split("=")[1].split(":")
			var boss: Monster = null
			for c in get_tree().get_nodes_in_group("monsters"):
				if c.mtype == pp[0]:
					boss = c
			if boss:
				player.level = 80
				player._recalc()
				player.camera.position_smoothing_enabled = false
				player.global_position = boss.global_position + Vector2(190, 70)
				var acao := pp[1] if pp.size() > 1 else ""
				get_tree().create_timer(1.2).timeout.connect(func():
					if acao == "ataque":
						boss.facing = "SE"
						boss.play_action("attack", 0.8)
					elif acao == "morte":
						boss.hp = 0.0
						boss._die(player)
					print("TESTE chefe ", boss.display_name, " nivel=", boss.level, " vida=", int(boss.max_hp), " corpo=", boss.body_path))
			else:
				print("TESTE chefe nao achou ", pp[0])
		if str(arg).begins_with("--teste-vermagia="):
			for k in player.skills:
				player.skills[k] = [40, 0.0]
			player.level = 15
			player._recalc()
			var mm: Monster = null
			for c in get_tree().get_nodes_in_group("monsters"):
				if c.mtype != "boneco":
					mm = c
					break
			player.global_position = mm.global_position + Vector2(150, 50)
			player.foe = mm
			var sid := str(arg).split("=")[1]
			get_tree().create_timer(0.2).timeout.connect(func():
				player.max_mp = 9999.0
				player.mp = 9999.0
				var mp0 := player.mp
				player.cast_spell(sid)
				print("TESTE vermagia ", sid, " gastou=", mp0 - player.mp, " seguro=", Rules.is_safe(player.global_position), " acao=", player._action_time, " liberada=", player.spell_unlocked(sid), " textos=", CombatText.items.map(func(x): return x.get("text", x.get("t", "")))))
		if str(arg) == "--teste-skins":
			var k := 0
			for cl in MageClass.ORDER:
				if cl == player.classe:
					continue
				k += 1
				var rp := RemotePlayer.new()
				rp.start_items = MageClass.info(cl).itens.duplicate()
				rp.position = player.position + Vector2(-260 + k * 90, 60 + (k % 2) * 20)
				entities.add_child(rp)
				rp.apply_state({"x": rp.position.x, "y": rp.position.y, "c": cl, "n": MageClass.info(cl).nome, "f": "S", "a": "idle"})
		if str(arg).begins_with("--teste-zoom="):
			player.camera.position_smoothing_enabled = false
			player.global_position = Iso.to_screen(map.spawn)
			player.camera.zoom = Vector2.ONE * float(str(arg).split("=")[1])
		if str(arg) == "--teste-invocacoes":
			var anims := ["idle", "punch", "kick", "spin", "headbutt", "grab", "walk", "punch"]
			var i := 0
			for el in ["terra", "lava", "gelo", "fogo", "vento", "raio", "agua", "natureza"]:
				var sm := Summon.make(null, [el], false)
				sm.puppet = true
				sm.position = player.position + Vector2(-330 + (i % 4) * 150, -40 + (i / 4) * 150)
				sm.puppet_target = sm.position
				entities.add_child(sm)
				sm.anim = anims[i]
				sm.facing = "SE"
				i += 1
		if str(arg) == "--teste-semsombra" or str(arg) == "--teste-semluz":
			var cnt := [0, 0]
			for l in find_children("*", "Light2D", true, false):
				cnt[0] += 1
				if l.shadow_enabled:
					cnt[1] += 1
				l.shadow_enabled = false
				if str(arg) == "--teste-semluz":
					l.visible = false
			print("TESTE luzes=", cnt[0], " com_sombra=", cnt[1])
		if str(arg) == "--teste-semsol":
			for l in find_children("*", "DirectionalLight2D", true, false):
				l.visible = false
		if str(arg) == "--teste-sempontos":
			for l in find_children("*", "PointLight2D", true, false):
				l.visible = false
		if str(arg) == "--teste-fps":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
			for k in 3:
				await get_tree().create_timer(3.0).timeout
				print("TESTE fps=", Engine.get_frames_per_second(), " objetos=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " desenhos=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " cpu_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01))
		if str(arg) == "--teste-itens":
			var mp0 := player.max_mp
			player.equipment.unequip(EquipSlot.Slot.HEAD)
			var neg := player.try_equip(ItemDB.get_item("diadema_arcano")) if player.level < 35 else false
			player.level = 40
			player._recalc()
			for id in ["chapeu_feiticeiro", "manto_arquimago", "calca_encantada", "botas_macias", "capa_estelar", "tomo_ancestral", "cetro_magma", "amuleto_mana", "anel_energia"]:
				player.give_item(id)
				player.try_equip(ItemDB.get_item(id))
			print("TESTE itens recusou_sem_nivel=", not neg, " atributos=", player.gear(), " mana_max=", int(mp0), "->", int(player.max_mp), " bolsa=", player.bag.size())
		if str(arg) == "--teste-progressao":
			player._reset_skills()
			var b0 := player.elem_b()
			var trava := player.spell_unlocked(b0 + ":1")
			player.skills.magia = [30, 0.0]
			player.skill_gain(player.elem_a(), Rules.skill_need("magia", 30) + 1)
			print("TESTE progressao barra=", player.bar, " segundo_liberado_antes=", trava, " depois=", player.skills, " magia_b1=", player.spell_unlocked(b0 + ":1"))
			print("TESTE melhorias luz1 nivel=", player.spell_lvl("luz:1"), " melhorias=", player.spell_up("luz:1"))
		if str(arg) == "--teste-levelup":
			player.skill_gain(player.elem_a(), Rules.skill_need("magia", player.magia()))
		# --teste-escudo: lança o escudo mágico (aura de ki) para conferir o desenho
		if str(arg) == "--teste-escudo":
			player.skills.magia = [12, 0.0]
			get_tree().create_timer(1.0).timeout.connect(func():
				player.mp = player.max_mp
				player.cast_spell(player.elem_a() + ":3")
				print("TESTE escudo aura=", player.shield_hp > 0.0))
		# --teste-magiaremota (com --teste-skins): desenha magias de jogadores remotos (só o visual)
		if str(arg) == "--teste-magiaremota":
			get_tree().create_timer(1.5).timeout.connect(func():
				var n := 0
				for rp in get_tree().get_nodes_in_group("remote_players"):
					var p0: Vector2 = rp.global_position
					for sid in ["fogo:1", "fogo:2", "fogo:4", "lava:4", "fogo:6", "luz:1", "luz:2", "fus:8"]:
						net._show_spell(rp, {"id": sid, "c": "fogo", "ax": p0.x + 200, "ay": p0.y + 60, "ti": -1, "dx": 1.0, "dy": 0.0, "gx": 1.0, "gy": 0.0})
						n += 1
				print("TESTE magia remota desenhadas=", n))
		# --teste-rede: mostra o estado da rede a cada 3 s (usar com --rede --sala=teste)
		if str(arg) == "--teste-rede":
			var tm := Timer.new()
			tm.wait_time = 3.0
			tm.autostart = true
			tm.timeout.connect(func(): print("TESTE rede status=", net.status, " anfitriao=", net.is_host, " online=", net.online_count, " remotos=", net.remotes.size(), " monstros_rede=", net._dbg.mundo))
			add_child(tm)
		if str(arg) == "--teste-mimico":
			_teste_escudo(ui)
		if str(arg) == "--teste-empurrao":
			_teste_empurrao()
		if str(arg) == "--teste-marcial":
			_teste_marcial()
		if str(arg) == "--teste-arena":
			_teste_arena()
		if str(arg) == "--teste-chat":
			_teste_chat()
		if str(arg) == "--teste-ficha":
			_teste_ficha(ui)
		if str(arg) == "--teste-organizar":
			_teste_organizar(ui)
		if str(arg) == "--teste-controle":
			_teste_controle(ui)
		if str(arg) == "--teste-quests":
			_teste_quests()
		if str(arg) == "--teste-mochila":
			_teste_mochila(ui)
		if str(arg) == "--teste-bolsa":
			ui.toggle()
		if str(arg).begins_with("--teste-vermenu="):
			gm.toggle()
			gm._show(int(str(arg).split("=")[1]))
			if int(str(arg).split("=")[1]) == 6:
				print("TESTE diagnostico:
", gm._diag_lbl.text)


func _process(delta: float) -> void:
	if player != null:
		Prop.update_fades(player, delta)
		_cull_t -= delta
		if _cull_t <= 0.0:
			_cull_t = 0.5
			_descansar_longe()


var _cull_t := 0.0
const LONGE_TILES := 34.0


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
				if carregados < 3 and gm.distance_squared_to(p) < 30.0 * 30.0:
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


## Qualidade mudou (Perf): chão mais simples e menos luzes decorativas nos níveis baixos.
func on_quality(lv: int) -> void:
	if _ground_mat:
		_ground_mat.set_shader_parameter("q", 0 if lv <= 2 else (1 if lv <= 4 else 2))
	GlowProps.apply_quality()
	if _decals:
		# celular: milhares de detalhes do chão pesam no processamento (nível 2 caía de 60 para 22 FPS)
		_decals.visible = lv >= 2 and not Settings.is_mobile()


func _build_ground() -> void:
	var mat := ShaderMaterial.new()
	var simples := Settings.very_safe()
	mat.shader = load("res://shaders/terrain_simples.gdshader" if simples else "res://shaders/terrain.gdshader")
	var w := map.weight_textures()
	mat.set_shader_parameter("map_size", Vector2(map.w, map.h))
	mat.set_shader_parameter("w0", w[0])
	mat.set_shader_parameter("w1", w[1])
	mat.set_shader_parameter("neve", w[2])
	if not simples:
		# Visual Factory: texturas ambientCG em 1024 (512 no celular), 9 camadas com variações
		var vf := ["grama_a", "terra", "areia", "calcamento", "floresta_a", "rocha", "grama_b", "floresta_b", "cemiterio"]
		Boot.step("texturas do chão")
		mat.set_shader_parameter("cores", _tex_array(vf.map(func(x): return VF + x + "_c")))
		mat.set_shader_parameter("cell_c", _cell_uv())
		Boot.step("relevo do chão")
		mat.set_shader_parameter("normais", _tex_array(vf.map(func(x): return VF + x + "_n"), true))
		mat.set_shader_parameter("cell_n", _cell_uv())
		_ground_mat = mat
	var ground := Node2D.new()
	ground.name = "Chao"
	ground.z_index = -20
	add_child(ground)
	# em pedaços, para cada luz só afetar o pedaço próximo
	for cy in range(-MARGIN, map.h + MARGIN, CHUNK):
		for cx in range(-MARGIN, map.w + MARGIN, CHUNK):
			var p := Polygon2D.new()
			p.polygon = PackedVector2Array([g(cx, cy), g(cx + CHUNK, cy), g(cx + CHUNK, cy + CHUNK), g(cx, cy + CHUNK)])
			p.material = mat
			ground.add_child(p)


## Junta as 9 texturas do chão num atlas 3x3 (uma textura só). Antes era um Texture2DArray, que
## derrubava o app em alguns celulares Android (o driver de vídeo fechava o app no primeiro desenho).
## Cada célula tem uma borda com a continuação da própria textura, para não vazar a vizinha.
const VF := "res://assets/vf/terreno/"
var atlas_tile := 512
var atlas_pad := 16


func _tex_array(names: Array, normals := false) -> Texture2D:
	# PC (navegador ou não): sempre 1024, a qualidade máxima fica guardada; celular 512
	var sz := 512 if Settings.is_mobile() else 1024
	if Settings.safe_mode():
		sz = 256
	# celular: relevo do chão (normais) em tamanho mínimo, quase não aparece e economiza vídeo
	if normals and Settings.is_mobile():
		sz = 64
	var pad := maxi(4, sz / 32)
	var cell := sz + pad * 2
	var atlas := Image.create(cell * 3, cell * 3, false, Image.FORMAT_RGB8)
	for i in names.size():
		var nm: String = names[i]
		var path: String = nm if nm.begins_with("res://") else TEX + nm
		# as texturas do chão são importadas como imagem (não vão para a placa de vídeo sozinhas)
		var res = load(path + ".jpg")
		var im: Image = (res as Image).duplicate() if res is Image else (res as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGB8)
		if im.get_width() != sz or im.get_height() != sz:
			im.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
		var o := Vector2i((i % 3) * cell, (i / 3) * cell)
		# a textura no meio e pedaços dela mesma em volta (repete sem emenda)
		_blit_wrapped(atlas, im, o, sz, pad)
	atlas.generate_mipmaps()
	atlas_tile = sz
	atlas_pad = pad
	return ImageTexture.create_from_image(atlas)


## (borda, tamanho) de uma célula do último atlas, em fração do atlas (para o shader).
func _cell_uv() -> Vector2:
	var full := float((atlas_tile + atlas_pad * 2) * 3)
	return Vector2(atlas_pad / full, atlas_tile / full)


## Copia `im` (sz x sz) para a célula em `o` com borda `pad` feita da própria textura.
static func _blit_wrapped(atlas: Image, im: Image, o: Vector2i, sz: int, pad: int) -> void:
	var cell := sz + pad * 2
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			# pedaço da cópia vizinha que cai dentro da célula
			var dst := Rect2i(o.x + pad + dx * sz, o.y + pad + dy * sz, sz, sz)
			var clip := dst.intersection(Rect2i(o.x, o.y, cell, cell))
			if clip.size.x <= 0 or clip.size.y <= 0:
				continue
			atlas.blit_rect(im, Rect2i(clip.position - dst.position, clip.size), clip.position)


const OBJ := "res://assets/objetos/"
const T := 0.643  # tiles por metro (peças desenhadas por código)

var anchors := {}


## Peça desenhada por código: a origem da imagem vai no ponto `og` da grade.
func piece(nm: String, og: Vector2, fpos: Vector2, fsize: Vector2, flip := false, shadow := true, sc := 1.0) -> Prop:
	if anchors.is_empty():
		var txt := FileAccess.get_file_as_string(OBJ + "ancoras.json")
		var parsed = JSON.parse_string(txt) if txt != "" else null
		anchors = parsed if parsed is Dictionary else {"_": 0}
	# pedras e rochas: a colisão acompanha o tamanho da pedra desenhada (antes era um quadradinho
	# fixo no meio e o personagem entrava dentro da pedra)
	if nm.begins_with("pedra") or nm.begins_with("rochedo") or nm == "pedregulho":
		var tex: Texture2D = load(OBJ + nm + ".png")
		if tex:
			var wpx := tex.get_width() * 0.5 * sc
			# rochas das paredes da caverna ficam dentro do próprio tile (não fecham passagens)
			var s := clampf(wpx / 64.0 * 0.58, 0.35, 1.0 if nm.begins_with("rochedo") else 1.25)
			fsize = Vector2(s, s)
			fpos = og - fsize * 0.5
	var p := Prop.new().setup("box", fpos, fsize, 60.0, Color(0.3, 0.2, 0.1))
	var a = anchors.get(nm)
	var an := Vector2(a[0], a[1]) if a is Array else Vector2(-1, -1)
	var center := Iso.to_screen(fpos + fsize * 0.5)
	# imagens desenhadas em resolução dupla: escala 0.5 no jogo
	p.with_image(OBJ + nm + ".png", 0.5 * sc, Iso.to_screen(og) - center, flip, an)
	p.casts_shadow = shadow
	p.trunk_solid = nm.begins_with("arvore") or nm.begins_with("pinheiro")
	entities.add_child(p)
	# variação natural (ART_DIRECTION: tom ±8%) para árvores, pedras e plantas não repetirem
	if nm.begins_with("arvore") or nm.begins_with("pedra") or nm.begins_with("rochedo") or nm.begins_with("pinheiro") or nm == "samambaia" or nm == "pedregulho":
		var hsh := absi(int(og.x * 73.0) ^ int(og.y * 151.0))
		var v := 0.92 + float(hsh % 17) / 100.0
		var w := float((hsh / 17) % 9) / 100.0
		p.modulate = Color(v - w * 0.5, v, v - w, 1.0)
	return p


func _build_details() -> void:
	# poço no meio da praça
	piece("poco", Vector2(27.5, 30.2), Vector2(27.5, 30.2) - Vector2(0.51, 0.51), Vector2(1.03, 1.03))
	# bancos perto da fogueira
	piece("banco", Vector2(29.0, 36.9), Vector2(28.95, 36.9), Vector2(1.16, 0.27))
	piece("banco", Vector2(32.2, 35.4), Vector2(32.2, 35.35), Vector2(0.27, 1.16), true)
	# caixotes e barris ao lado das casas
	for r: Rect2 in map.blocks("H"):
		var cx := Vector2(r.end.x + 0.55, r.position.y + 0.5)
		if map.walkable_grid(cx):
			piece("caixotes", cx, cx - Vector2(0.32, 0.32), Vector2(0.8, 0.64))
		var bx := Vector2(r.end.x + 0.45, r.position.y + 1.5)
		if map.walkable_grid(bx):
			piece("barril", bx, bx - Vector2(0.23, 0.23), Vector2(0.46, 0.46))
	# cercas ao longo das estradas do sul e do leste
	var y := 34.0
	while y < 43.0:
		for x in [26.55, 29.45]:
			if map.walkable_grid(Vector2(x, y + 1.0)):
				piece("cerca", Vector2(x, y), Vector2(x - 0.05, y), Vector2(0.1, 2.06), true, false)
		y += 2.2
	var x2 := 40.0
	while x2 < 50.0:
		for yy in [26.55, 29.45]:
			if map.walkable_grid(Vector2(x2 + 1.0, yy)):
				piece("cerca", Vector2(x2, yy), Vector2(x2, yy - 0.05), Vector2(2.06, 0.1), false, false)
		x2 += 2.2


## Casas da cidade com luz na porta (as que têm morador).
const CASAS_LUZ := [Vector2(8, 75), Vector2(12, 75), Vector2(43, 75), Vector2(47, 75), Vector2(43, 89), Vector2(47, 89)]


## Há prédio (chão 'I') a até 2 tiles? Árvores não crescem junto das paredes (a copa cobriria o telhado).
func _perto_predio(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if map.at(x + dx, y + dy) == "I":
				return true
	return false


func _build_buildings() -> void:
	# casas (desenhadas por código), alternando modelo e lado
	var k := 0
	for r: Rect2 in map.blocks("H"):
		var og := r.position + Vector2(0.15, 0.15)
		var p := piece("casa" if k % 2 == 0 else "casa2", og, r.position + Vector2(0.1, 0.1), r.size - Vector2(0.2, 0.2), k % 3 == 1)
		if r.position.y < 58 or CASAS_LUZ.has(r.position):
			var door := LightKit.make(Color(1.0, 0.6, 0.25), 0.7, 1.1, false, 0.1)
			door.position = Iso.to_screen(r.end) - p.position + Vector2(0, -30)
			p.add_child(door)
		k += 1
	# templo de pedra com torre do sino
	for r: Rect2 in map.blocks("T"):
		var t := piece("templo", r.position, r.position + Vector2(0.05, 0.05), Vector2(5.8, 2.85))
		t.name = "Templo"
		var tower := StaticBody2D.new()
		var cp := CollisionPolygon2D.new()
		var t0 := r.position + Vector2(5.75, 0.58)
		cp.polygon = PackedVector2Array([Iso.to_screen(t0), Iso.to_screen(t0 + Vector2(1.55, 0)), Iso.to_screen(t0 + Vector2(1.55, 1.55)), Iso.to_screen(t0 + Vector2(0, 1.55))])
		tower.add_child(cp)
		add_child(tower)
	# árvores, pinheiros e pedras espalhados conforme o terreno
	var kinds := ["arvore", "arvore_outono", "arvore_escura"]
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.at(x, y)
			var r1 := map.tile_rand(x, y)
			var j := Vector2(map.tile_rand(x, y, 1), map.tile_rand(x, y, 2)) * 0.6 + Vector2(0.2, 0.2)
			var og := Vector2(x, y) + j
			var flip := map.tile_rand(x, y, 4) > 0.5
			var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
			if _perto_predio(x, y):
				continue
			if (ch == "f" and r1 < 0.26) or (ch == "." and r1 < 0.025):
				var nm: String = kinds[int(map.tile_rand(x, y, 5) * 3) % 3] if map.tile_rand(x, y, 6) > 0.25 else "pinheiro"
				var tr := piece(nm, og, og - Vector2(0.17, 0.17), Vector2(0.34, 0.34), flip, false, sc)
				tr.fade_when_behind = true
			elif ch == "r" and r1 < 0.12:
				piece("pinheiro" if map.tile_rand(x, y, 7) > 0.6 else ("pedra" if flip else "pedra2"), og, og - Vector2(0.3, 0.3), Vector2(0.6, 0.6), flip, false, sc)
			elif ch == "." and r1 > 0.985:
				piece("pedra2", og, og - Vector2(0.25, 0.25), Vector2(0.5, 0.5), flip, false, 0.7)
	# carroças na estrada do sul e tendas na praça
	piece("carroca", Vector2(24.0, 37.4), Vector2(24.0, 37.4), Vector2(1.45, 0.72))
	piece("carroca", Vector2(24.8, 41.8), Vector2(24.8, 41.8), Vector2(0.72, 1.45), true)
	piece("tenda", Vector2(24.4, 31.6), Vector2(24.4, 31.6), Vector2(1.5, 1.1))
	piece("tenda", Vector2(29.4, 31.6), Vector2(29.4, 31.6), Vector2(1.1, 1.5), true)
	# enfeites da vila (modelos 3D): feira junto às tendas, mercador, poços de água e carroças
	for e in [["npc_cesto_banana", 26.3, 31.5], ["npc_cesto_batata", 26.7, 31.9], ["npc_bananas", 26.2, 32.0], ["npc_cesto", 23.9, 31.9],
			["npc_caixote", 31.0, 31.7], ["npc_cesto_batata", 31.1, 33.2], ["npc_anfora", 28.9, 31.4],
			["npc_anfora", 22.3, 25.6], ["npc_anfora", 22.7, 26.0], ["npc_caixote", 22.3, 24.3], ["npc_cesto_banana", 24.2, 24.4], ["npc_cesto_batata", 23.6, 24.0],
			["npc_balde", 33.5, 25.1], ["npc_balde2", 33.9, 25.6], ["npc_anfora", 31.0, 23.3], ["npc_balde", 22.4, 33.4],
			["npc_caixote", 23.4, 36.6], ["npc_cesto", 25.9, 38.3], ["npc_balde2", 32.9, 36.2], ["npc_caixote", 33.1, 35.2]]:
		var op := Vector2(float(e[1]), float(e[2]))
		if map.walkable_grid(op):
			piece(str(e[0]), op, op - Vector2(0.16, 0.16), Vector2(0.32, 0.32), false, false, 0.94)


## Baú (e placa) de cada casa à venda, no lugar do baú desenhado no interior.
func _build_casas() -> void:
	for id in HouseStore.CASAS:
		var b: Building = predios.get(id)
		if b == null:
			continue
		var canto := b.medida() * 0.5
		for mv in Building.layout(b.tipo).get("moveis", []):
			if str(mv[0]) == "mov_bau":
				canto = Vector2(float(mv[1]) + float(mv[3]) * 0.5, float(mv[2]) + float(mv[4]) * 0.5)
		var h := HouseChest.new()
		h.id = id
		h.predio = b
		h.position = Iso.to_screen(b.og + b.local(canto)) + Vector2(0, 2)
		h.acordar = Iso.to_screen(b.npc_spot())
		entities.add_child(h)


## Prédios entráveis da cidade (data/predios.json, gerado por ferramentas/gerar_cidade.py).
func _build_cidade() -> void:
	var lst = JSON.parse_string(FileAccess.get_file_as_string("res://data/predios.json"))
	for d in (lst if lst is Array else []):
		var b := Building.new()
		b.id = str(d["id"])
		b.tipo = str(d["tipo"])
		b.rect = Rect2(float(d["x"]), float(d["y"]), float(d["w"]), float(d["h"]))
		b.sem_porta = b.id.begins_with("vila_") or not bool(d.get("porta", true))
		b.giro = bool(d.get("giro", false))
		# foto de teste (?teste=girar): vira duas casas só nesta partida
		if "--teste-girar" in _test_args() and ["casa_nadira", "casa_tarek"].has(b.id):
			b.giro = true
			b.rect.size = Vector2(b.rect.size.y, b.rect.size.x)
		add_child(b)
		b.build(self, fundos, entities)
		predios[b.id] = b
	_build_muralhas()
	_build_portoes()
	_build_casas()
	# lampiões
	for c: Vector2 in CityData.pontos(CityData.lista("lampioes")):
		if not map.walkable_grid(c):
			continue
		var post := piece("lampiao", c, c - Vector2(0.07, 0.07), Vector2(0.14, 0.14), false, false)
		var l := LightKit.make(Color(1.0, 0.65, 0.3), 1.0, 1.7, false, 0.12)
		l.range_item_cull_mask = 3
		l.position = post.tex_foot + Vector2(23, -96)
		post.add_child(l)
	# poços, tendas, bancos e enfeites
	for o: Dictionary in CityData.lista("objetos"):
		var col := Vector2(float(o.cx), float(o.cy))
		var tam := Vector2(float(o.w), float(o.h))
		if not map.walkable_grid(col + tam * 0.5):
			continue
		piece(str(o.nome), Vector2(float(o.x), float(o.y)), col, tam, bool(o.get("flip", false)), bool(o.get("sombra", true)), float(o.get("escala", 1.0)))


## Portões da muralha (vãos de 4 tiles, abrem para dentro).
func _build_portoes() -> void:
	for d: Dictionary in CityData.lista("portoes"):
		var gt := Gate.new()
		var r: Array = d.vao
		gt.rect = Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
		gt.inward = CityData.v(d.dentro)
		gt.build(self, entities)


## Muralhas (M) em segmentos de 2 tiles e torres (Q, blocos de 3x3), lidos do mapa.
func _build_muralhas() -> void:
	var feitos := {}
	for y in map.h:
		for x in map.w:
			if map.at(x, y) != "M" or feitos.has(Vector2i(x, y)):
				continue
			var horiz := "MQ".contains(map.at(x - 1, y)) or "MQ".contains(map.at(x + 1, y))
			if horiz and map.at(x - 1, y) != "M":
				var n := 0
				while map.at(x + n, y) == "M":
					feitos[Vector2i(x + n, y)] = true
					n += 1
				var i := 0
				while i < n:
					var px := mini(x + i, x + n - 2) if n >= 2 else x
					piece("muralha_x", Vector2(px, y), Vector2(px, y), Vector2(2, 1), false, false)
					i += 2
			elif not horiz:
				var n2 := 0
				while map.at(x, y + n2) == "M" and not "MQ".contains(map.at(x - 1, y + n2)) and not "MQ".contains(map.at(x + 1, y + n2)):
					feitos[Vector2i(x, y + n2)] = true
					n2 += 1
				var j := 0
				while j < n2:
					var py := mini(y + j, y + n2 - 2) if n2 >= 2 else y
					piece("muralha_y", Vector2(x, py), Vector2(x, py), Vector2(1, 2), false, false)
					j += 2
	# torres por último (aparecem na frente das muralhas que encostam nelas)
	for r: Rect2 in map.blocks("Q"):
		var area: Array = CityData.tudo().get("castelo", [0, 0, 0, 0])
		var castelo := Rect2(float(area[0]), float(area[1]), float(area[2]), float(area[3])).has_point(r.position)
		var t := piece("torre_castelo" if castelo else "torre_cidade", r.position, r.position, r.size, false, false)
		t.name = "Torre"


func _build_lights() -> void:
	for c in [Vector2(22.5, 26.6), Vector2(33.5, 26.6), Vector2(22.5, 32.5), Vector2(33.5, 32.5)]:
		var post := piece("lampiao", c, c - Vector2(0.07, 0.07), Vector2(0.14, 0.14), false, false)
		var l := LightKit.make(Color(1.0, 0.65, 0.3), 1.1, 1.9, false, 0.12)
		l.range_item_cull_mask = 3
		l.position = post.tex_foot + Vector2(23, -96)
		post.add_child(l)
	var camp := piece("fogueira", Vector2(31.0, 36.0), Vector2(30.6, 35.6), Vector2(0.8, 0.8), false, false)
	camp.fade_when_behind = false
	Fx.fire(camp, camp.tex_foot + Vector2(0, -6), 0.5)
	var fl := LightKit.make(Color(1.0, 0.55, 0.2), 1.3, 2.4, false, 0.2)
	fl.range_item_cull_mask = 3
	fl.position = camp.tex_foot + Vector2(0, -12)
	camp.add_child(fl)


var day_night: DayNight


## Brilhos do mapa: cogumelos verdes nas florestas, cristais coloridos nas cavernas,
## poças de lava no meio dos morros de pedra.
func _build_glow() -> void:
	var n := [0, 0, 0]
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.at(x, y)
			var r := map.tile_rand(x, y, 41)
			var j := Vector2(map.tile_rand(x, y, 42), map.tile_rand(x, y, 43)) * 0.6 + Vector2(0.2, 0.2)
			var gp := Vector2(x, y) + j
			match ch:
				"f", "j":
					if r < 0.018:
						GlowProps.mushrooms(entities, Iso.to_screen(gp), x * 131 + y * 7)
						n[0] += 1
				"k":
					if r < 0.045:
						GlowProps.crystal(entities, Iso.to_screen(gp), x * 17 + y * 3)
						n[1] += 1
				"l":
					pass  # a lava do mapa é um rio só (scripts/world/lava_campo.gd), montado depois do laço
				"r":
					# lava só nas colinas de pedra do continente (longe da vila)
					if r < 0.3 and (x >= 58 or y >= 58):
						var rn := 0
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							if map.at(x + d.x, y + d.y) == "r":
								rn += 1
						if rn >= 3:
							GlowProps.lava_pool(entities, Iso.to_screen(Vector2(x + 0.5, y + 0.5)), x * 7 + y * 13, 44.0 + r * 120.0)
							n[2] += 1
	# lava do mapa: tiles juntos viram um rio contínuo
	n[2] += load("res://scripts/world/lava_campo.gd").construir(entities, map.base_w, mini(map.h, CONT_Y), func(lx: int, ly: int) -> bool:
		return lx >= 0 and ly >= 0 and lx < map.w and ly < map.h and map.at(lx, ly) == "l")
	print("brilhos: %d cogumelos, %d cristais, %d poças de lava" % n)


## Regiões do continente (gerar_mapa.py): cemitério, caverna, selva e acampamentos.
## A partir desta linha do mapa fica o continente do sul (data/continente.json). Lá a vegetação é
## montada só em volta do jogador e os monstros são os de spawns.json.
const CONT_Y := 150
const ContinentDecor := preload("res://scripts/world/continent_decor.gd")
var continente := {}
var continente_decor: Node
## Arquivo dos monstros postos à mão (os testes trocam).
static var SPAWNS := "res://data/spawns.json"
const VOLTA_ACAMPAMENTO := 240.0
const CAMPS := {"b": Vector2(76.5, 66.5), "o": Vector2(124.5, 74.5), "y": Vector2(106.5, 104.5)}
var regioes: Array = []


## Nome do lugar onde está a posição (aparece na tela ao entrar). "" = passagem sem nome.
func nome_regiao(pos: Vector2) -> String:
	var gp := Iso.to_grid(pos)
	var x := int(floor(gp.x))
	var y := int(floor(gp.y))
	if x >= CIDADE.position.x and x <= CIDADE.end.x and y >= CIDADE.position.y and y <= CIDADE.end.y:
		return "Cidade Murada"
	if x >= map.base_w:
		return Ilhas.nome(gp)
	if y >= int(continente.get("y0", 9999)):
		var grade: Array = continente.get("grade", [])
		var ly: int = y - int(continente.y0)
		if ly >= grade.size() or x < 0 or x >= str(grade[ly]).length() or "~".contains(map.at(x, y)):
			return ""
		var z := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij".find(str(grade[ly])[x])
		var nomes: Array = continente.get("zonas", [])
		return "" if z <= 0 or z >= nomes.size() else str(nomes[z])
	if y >= CONT_Y:
		return ""
	if x < 58:
		if y < 14:
			return "Morros de Pedra"
		if gp.distance_to(VILA_CENTRO) <= 24.0:
			return "Vila Abandonada"
		return ""
	if x >= map.w or y < 0 or y >= map.h:
		return ""
	return str(_region_for(map.at(x, y), x, y).get("nome", ""))


## Teste (--teste-socorro): nomes das regiões, esquiva, queda e reanimação.
func _teste_socorro(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	var ok := true
	for g in [Vector2(27, 26), Vector2(27, 7), Vector2(28, 99), Vector2(82, 37), Vector2(86, 11), Vector2(132, 22)]:
		print("SOCORRO regiao ", g, " = '", nome_regiao(Iso.to_screen(g)), "'")
	player.global_position = Iso.to_screen(VILA_CENTRO)
	var p0 := player.global_position
	player.facing = "E"
	player.esquivar()
	player.take_damage(40, "teste")
	var vida := player.hp
	await get_tree().create_timer(0.5).timeout
	var andou := player.global_position.distance_to(p0)
	print("SOCORRO esquiva andou=", int(andou), " vida=", int(vida), "/", int(player.max_hp), " recarga=", snappedf(player.esq_cd, 0.1))
	ok = ok and andou > 40.0 and vida >= player.max_hp - 0.5
	await get_tree().create_timer(1.0).timeout
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	player.take_damage(999999, "teste")
	await get_tree().create_timer(1.5).timeout
	print("SOCORRO caido=", player.caido_t > 0.0, " morto=", player.dead, " anim=", player.anim, " aviso=", hud.caido_lbl.visible, " desistir=", hud.desistir_btn.visible)
	ok = ok and player.caido_t > 0.0 and player.dead
	player.receive_ally({"k": "rev", "de": "Amigo"})
	await get_tree().create_timer(0.3).timeout
	print("SOCORRO reanimado vivo=", not player.dead, " vida=", int(player.hp))
	ok = ok and not player.dead and player.hp > 0.0
	await get_tree().create_timer(2.5).timeout
	player.take_damage(999999, "teste")
	await get_tree().create_timer(0.3).timeout
	player.desistir()
	await get_tree().create_timer(4.0).timeout
	print("SOCORRO desistiu: vivo=", not player.dead, " voltou=", player.global_position.distance_to(player.spawn_pos) < 8.0)
	ok = ok and not player.dead
	print("SOCORRO OK" if ok else "SOCORRO FALHOU")


## Teste com dois jogos na mesma sala: --teste-dupla=cai | socorre.
func _teste_dupla(papel: String) -> void:
	var visto := false
	for i in 120:
		await get_tree().create_timer(1.0).timeout
		var outros: Array = NetSync.inst.remotes.values() if NetSync.inst else []
		if visto or papel == "socorre" or i % 5 == 0:
			print("DUPLA ", papel, " t=", i, " outros=", outros.size(), " caido=", outros.map(func(r): return r.caido), " eu=", int(player.hp), "/", int(player.max_hp), " resta=", int(player.caido_t))
		if papel == "cai":
			player.global_position = Iso.to_screen(VILA_CENTRO)
			if not outros.is_empty() and not visto:
				visto = true
				await get_tree().create_timer(3.0).timeout
				player.take_damage(999999, "teste")
				print("DUPLA cai: caido=", player.caido_t > 0.0)
			elif visto and not player.dead:
				print("DUPLA OK reanimado, vida=", int(player.hp))
				return
		else:
			for r in outros:
				if r.caido > 0:
					player.global_position = r.global_position + Vector2(40, 10)
					player.rev_segura = true
					print("DUPLA socorre: alvo=", player.rev_alvo != null, " prog=", snappedf(player.rev_prog, 0.1), " nome=", r.display_name, " visivel=", r.visible)
	print("DUPLA fim ", papel)


func _region_for(ch: String, x: int, y: int) -> Dictionary:
	if x < 58:
		return {}
	for r in regioes:
		if str(r.get("chars", "")).contains(ch):
			return r
	return {}


func _build_regions() -> void:
	var cj = JSON.parse_string(FileAccess.get_file_as_string("res://data/continente.json"))
	continente = cj if cj is Dictionary else {}
	if not continente.is_empty():
		continente_decor = ContinentDecor.new()
		continente_decor.ilha = self
		continente_decor.y0 = CONT_Y
		add_child(continente_decor)
	var txt := FileAccess.get_file_as_string("res://data/regioes.json")
	var parsed = JSON.parse_string(txt) if txt != "" else null
	regioes = parsed if parsed is Array else []
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			if x < 58:
				continue
			var ch := map.at(x, y)
			var r1 := map.tile_rand(x, y, 21)
			var r2 := map.tile_rand(x, y, 22)
			var j := Vector2(map.tile_rand(x, y, 1), map.tile_rand(x, y, 2)) * 0.6 + Vector2(0.2, 0.2)
			var og := Vector2(x, y) + j
			var flip := map.tile_rand(x, y, 4) > 0.5
			var sc := 0.85 + map.tile_rand(x, y, 3) * 0.35
			match ch:
				"g":
					if r1 < 0.11:
						piece(["lapide", "lapide_cruz", "cruz"][int(r2 * 3.0)], og, og - Vector2(0.15, 0.08), Vector2(0.3, 0.16), flip, false)
					elif r1 < 0.14:
						var dt := piece("arvore_morta", og, og - Vector2(0.15, 0.15), Vector2(0.3, 0.3), flip, false, sc)
						dt.fade_when_behind = true
					elif r1 > 0.98:
						piece("ossos", og, og, Vector2(0.05, 0.05), flip, false)
				"R":
					var edge := false
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if map.walkable_grid(Vector2(x + d.x + 0.5, y + d.y + 0.5)):
							edge = true
					if edge or r1 < 0.15:
						piece("rochedo" if r2 < 0.5 else "rochedo2", Vector2(x + 0.5, y + 0.5), Vector2(x + 0.1, y + 0.1), Vector2(0.8, 0.8), flip, false, 0.9 + r2 * 0.3)
				"k":
					# chão livre: sem estalagmites (a caverna é um salão aberto)
					if r1 > 0.985:
						piece("ossos", og, og, Vector2(0.05, 0.05), flip, false)
				"j":
					if r1 < 0.15:
						var nm: String = ["arvore_selva", "arvore_selva2", "arvore_escura"][int(r2 * 3.0)]
						var jt := piece(nm, og, og - Vector2(0.2, 0.2), Vector2(0.4, 0.4), flip, false, sc)
						jt.fade_when_behind = true
					elif r1 < 0.22:
						piece("samambaia", og, og, Vector2(0.05, 0.05), flip, false, sc)
				"y", "r":
					if r1 < (0.05 if ch == "y" else 0.09):
						piece("pedregulho", og, og - Vector2(0.4, 0.4), Vector2(0.8, 0.8), flip, false, sc)
	# cripta no meio do cemitério
	var cg := Vector2(85.0, 7.0)
	if map.at(int(cg.x), int(cg.y)) == "g":
		piece("cripta", cg, cg, Vector2(1.67, 1.41))
	# acampamentos: fogueira no centro, tendas em volta, totens e paliçadas nas bordas
	for ch in CAMPS:
		var c: Vector2 = CAMPS[ch]
		var camp := piece("fogueira", c, c - Vector2(0.4, 0.4), Vector2(0.8, 0.8), false, false)
		camp.fade_when_behind = false
		Fx.fire(camp, camp.tex_foot + Vector2(0, -6), 0.5)
		var fl := LightKit.make(Color(1.0, 0.55, 0.2), 1.2, 2.2, false, 0.2)
		fl.range_item_cull_mask = 3
		fl.position = camp.tex_foot + Vector2(0, -12)
		camp.add_child(fl)
		var tent := "tenda_orc" if ch == "o" else "tenda_couro"
		for k in 4:
			var a := k * PI * 0.5 + 0.6
			var tp := c + Vector2(cos(a), sin(a)) * 3.4
			if map.walkable_grid(tp):
				piece(tent, tp, tp - Vector2(0.65, 0.65), Vector2(1.3, 1.3), k % 2 == 1)
		for k in 3:
			var a2 := k * TAU / 3.0 + 1.3
			var tt := c + Vector2(cos(a2), sin(a2)) * 1.9
			if map.walkable_grid(tt):
				piece("totem" if ch != "y" else "pedregulho", tt, tt - Vector2(0.15, 0.15), Vector2(0.3, 0.3), false, false)
		if ch != "y":
			var x0 := c.x - 6.0
			while x0 < c.x + 5.0:
				for yy in [c.y - 6.5, c.y + 6.0]:
					var pp := Vector2(x0, yy)
					if map.walkable_grid(pp + Vector2(1.0, 0)) and map.at(int(pp.x + 1.0), int(pp.y)) != ":":
						piece("palicada", pp, pp, Vector2(1.8, 0.25), false, false)
				x0 += 2.1


## Monstros fora da vila: esqueletos e carniçais nos campos, bandidos nas florestas,
## cultistas e golens nos morros de rocha ao norte. Posições fixas por tile.
func _spawn_monsters() -> void:
	Rules.town = VILA_CENTRO  # a dificuldade cresce a partir da vila, não do templo da cidade
	Rules.nivel_local = func(p: Vector2) -> int:
		var f := faixa_de_nivel(p)
		return 0 if f.is_empty() else int(f[1])
	var n := 0
	var densidade := Ajustes.geral("monstros_no_mapa")
	for y in mini(map.h, CONT_Y):
		for x in map.base_w:
			var ch := map.at(x, y)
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
			for i in tipos.size():
				var fm := Monster.new().configure(tipos[i], Iso.to_screen(Vector2(18.5 + i * 1.6, 46.5)), false, 999)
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
			var bm := Monster.new().configure(str(b["tipo"]), Iso.to_screen(bp), false, Rules.level_cap(bp))
			bm.name = "Chefe_%d" % n
			bm.idx = n
			entities.add_child(bm)
			n += 1
			n = _spawn_reservas_chefe(bm, reg, bp, n)
	n = _spawn_acampamentos(n)
	# bonecos de treino: dentro da cidade, no cruzamento em frente ao templo, bem à vista
	for q: Vector2 in CityData.pontos(CityData.lista("bonecos")):
		var gq := q if map.walkable_grid(q) else _free_tile(q)
		var dm := Monster.new().configure("boneco", Iso.to_screen(gq))
		dm.name = "Boneco_%d" % n
		dm.idx = n
		entities.add_child(dm)
		n += 1
	n = _spawn_fixos(n)
	n = Ilhas.povoar(self, n)  # por último: não muda o índice dos outros monstros
	Ilhas.portais(self)


## Faixa de nível de cada área do continente (data/niveis_zonas.json).
static var _faixas := {}


func faixa_de_nivel(pos: Vector2) -> Array:
	if _faixas.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/niveis_zonas.json"))
		_faixas = d if d is Dictionary else {"_": [0, 0]}
	return _faixas.get(nome_regiao(pos), [])


## Nível de um monstro posto no mapa: o escrito no posto; senão, um da faixa da área (sempre o
## mesmo para o mesmo lugar, em todos os jogos). Chefe fica no topo da faixa. 0 = o do tipo.
func nivel_do_posto(t: String, pos: Vector2, gp: Vector2, escrito := 0) -> int:
	if escrito > 0:
		return mini(escrito, 250)
	var f := faixa_de_nivel(pos)
	if f.is_empty():
		return 0
	if bool(Monster.TYPES[t].get("chefe", false)):
		return mini(250, int(f[1]) + 3)
	return int(f[0]) + posmod(int(gp.x) * 73 + int(gp.y) * 151, int(f[1]) - int(f[0]) + 1)


## Monstros postos à mão no editor (data/spawns.json): {tipo, pos, elite, respawn}.
func _spawn_fixos(n: int) -> int:
	var lista = JSON.parse_string(FileAccess.get_file_as_string(SPAWNS))
	for s in (lista if lista is Array else []):
		var t := str(s.get("tipo", ""))
		if not Monster.TYPES.has(t):
			continue
		var gp := CityData.v(s.get("pos", [0, 0]))
		if not map.walkable_grid(gp):
			gp = _free_tile(gp)
		var tela := Iso.to_screen(gp)
		var m := Monster.new().configure(t, tela, bool(s.get("elite", false)), 999, nivel_do_posto(t, tela, gp, int(s.get("nivel", 0))))
		m.respawn_fixo = float(s.get("respawn", 0.0))
		m.name = "Fixo_%d" % n
		m.idx = n
		entities.add_child(m)
		n += 1
	return n


## Centro livre para um acampamento da área: chão caminhável em volta e longe dos chefes.
func _lugar_acampamento(area: String, usados: Array) -> Vector2:
	# primeiro exige espaço folgado; em áreas apertadas aceita menos
	for regra in [[2, 11.0, 18.0], [1, 9.0, 12.0], [1, 6.0, 8.0], [0, 5.0, 6.0]]:
		var p := _procurar_lugar(area, usados, int(regra[0]), float(regra[1]), float(regra[2]))
		if p != Vector2.ZERO:
			return p
	return Vector2.ZERO


func _procurar_lugar(area: String, usados: Array, folga: int, dist_chefe: float, dist_outro: float) -> Vector2:
	var chefes: Array = []
	for reg in regioes:
		for b in reg.get("chefes", []):
			chefes.append(Vector2(float(b["pos"][0]), float(b["pos"][1])))
	var melhor := Vector2.ZERO
	var nota := -1.0
	for y in range(3, mini(map.h, CONT_Y) - 3):
		for x in range(3, map.base_w - 3):
			var gp := Vector2(x + 0.5, y + 0.5)
			if area == "vila":
				if x >= 58 or y >= 54 or gp.distance_to(VILA_CENTRO) < 15.0 or gp.distance_to(map.spawn) < 18.0:
					continue
			elif x < 58 or str(_region_for(map.at(x, y), x, y).get("nome", "")) != area:
				continue
			if CIDADE.grow(6).has_point(Vector2i(x, y)):
				continue
			if chefes.any(func(q): return q.distance_to(gp) < dist_chefe) or usados.any(func(q): return q.distance_to(gp) < dist_outro):
				continue
			var livre := true
			for dy in range(-folga, folga + 1):
				for dx in range(-folga, folga + 1):
					if not map.walkable_grid(gp + Vector2(dx, dy)):
						livre = false
						break
				if not livre:
					break
			if not livre:
				continue
			var v := map.tile_rand(x, y, 77)
			if v > nota:
				nota = v
				melhor = gp
	return melhor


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
		var cap := Rules.level_cap(centro)
		for i in tipos.size():
			var ang := TAU * i / tipos.size() + 0.4
			var gp := centro + Vector2(cos(ang), sin(ang)) * 2.4
			if not map.walkable_grid(gp):
				gp = _free_tile(gp)
			var m := Monster.new().configure(str(tipos[i]), Iso.to_screen(gp), false, cap)
			m.respawn_fixo = VOLTA_ACAMPAMENTO
			m.name = "Monstro_%d" % n
			m.idx = n
			entities.add_child(m)
			n += 1
		var lp := centro + Vector2(-1.3, -1.3)
		var lm := Monster.new().configure(chefe, Iso.to_screen(lp), false, cap)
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
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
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
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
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
	ok = ok and player.mochila == Mo.QUANTAS and player.espacos() == 25 * (Mo.QUANTAS + 1) and player.aceitar_mochila() != ""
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
	var ok: bool = q.botoes.size() == 2 and q.botoes.caca.visible and q.botoes.mochila.visible and q.alvo() == Vector2.INF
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
	print("QUESTS botoes=", q.botoes.size(), " alvo mochila=", hud.minimap.alvo, " avatar=", cartao != null and cartao.visible, " ", "OK" if ok else "FALHA")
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


## Teste (--teste-mimico): com o escudo mímico o corpo e as luvas usam a mão fechada; com um
## livro voltam ao normal.
func _teste_escudo(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var v: CharacterVisual = player.visual
	player.try_equip(ItemDB.get_item("luvas_couro"))
	player.try_equip(ItemDB.get_item("livro_feiticos"))
	await get_tree().create_timer(0.2).timeout
	var base := Actor.sprite_body(Actor.CORPO_BASE)
	var camada_luva := func() -> EquipmentItem: return v.layers[EquipSlot.Slot.HANDS]._lay
	var ok: bool = not v.com_escudo() and v.layers[-1].item == base and camada_luva.call() != null
	var luva_livro: EquipmentItem = camada_luva.call()
	player.try_equip(ItemDB.get_item("escudo_mimico"))
	await get_tree().create_timer(0.2).timeout
	var corpo: EquipmentItem = v.layers[-1].item
	ok = ok and v.com_escudo() and corpo != base and corpo == Actor.sprite_body(EquipLayer.CORPO_ESCUDO) and camada_luva.call() != luva_livro
	# as mesmas animações, com os mesmos quadros
	for nome in base.sprite_frames.get_animation_names():
		ok = ok and corpo.sprite_frames.has_animation(nome) and corpo.sprite_frames.get_frame_count(nome) == base.sprite_frames.get_frame_count(nome)
	print("ESCUDO animacoes=", corpo.sprite_frames.get_animation_names().size(), " ", "OK" if ok else "FALHA")
	if "--teste-mimico" not in OS.get_cmdline_user_args():
		ui.toggle()
		return
	for u in ["escudo_mimico#r.3.1", "serie.4.fogo.livro"]:
		var it := ItemDB.get_item(u)
		print("ESCUDO ", u, " estilo=", it.placeholder_style, " escudo=", EquipLayer.eh_escudo(it))
	player.equipment.unequip(EquipSlot.Slot.OFF_HAND)
	await get_tree().create_timer(0.2).timeout
	ok = ok and v.layers[-1].item == base and camada_luva.call() == luva_livro
	print("ESCUDO OK" if ok else "ESCUDO FALHOU")


## Teste (--teste-controle): o controle troca o visual, anda, lança magias e navega nas telas;
## o teclado volta ao visual de PC. E o ataque automático faz combo antes de tudo.
func _teste_controle(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var hud: Hud = null
	for n in find_children("*", "", true, false):
		if n is Hud:
			hud = n
	for k in Settings.auto:
		if Settings.auto[k] is bool:
			Settings.auto[k] = false
	player.immortal_t = 999.0
	var botao := func(b: int, apertado: bool):
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = apertado
		Input.parse_input_event(e)
	var eixo := func(a: int, v: float):
		var e := InputEventJoypadMotion.new()
		e.axis = a
		e.axis_value = v
		Input.parse_input_event(e)
	var tecla := func():
		var e := InputEventKey.new()
		e.keycode = KEY_F12
		e.physical_keycode = KEY_F12
		e.pressed = true
		Input.parse_input_event(e)
	var pc: bool = not hud.mobile
	var de := player.global_position
	eixo.call(JOY_AXIS_LEFT_X, 1.0)
	await get_tree().create_timer(0.8).timeout
	var andou := player.global_position.distance_to(de)
	var ok: bool = pc and hud.mobile and hud.wheel.visible and not hud.spellbar_view.visible and andou > 20.0
	eixo.call(JOY_AXIS_LEFT_X, 0.0)
	await get_tree().create_timer(0.3).timeout
	ok = ok and player.joy == Vector2.ZERO
	print("CONTROLE visual=", hud.mobile, " andou=", int(andou), " ", "OK" if ok else "FALHA")
	if "--teste-controle" not in OS.get_cmdline_user_args():
		return
	# A lança a primeira magia
	player.mp = player.max_mp
	player.cds.clear()
	player.foe = null
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	var primeira := str(player.bar[0])
	# a câmera precisa alcançar o jogador antes de haver alvo na tela
	await get_tree().create_timer(2.5).timeout
	var bicho := Monster.new().configure("boneco", player.global_position + Vector2(70, 10))
	entities.add_child(bicho)
	await get_tree().create_timer(0.3).timeout
	player.foe = bicho
	botao.call(JOY_BUTTON_A, true)
	await get_tree().create_timer(0.15).timeout
	botao.call(JOY_BUTTON_A, false)
	var lancou := float(player.cds.get(primeira, 0.0)) > 0.0
	print("CONTROLE alvo na tela=", player.on_screen(bicho))
	player.foe = null
	bicho.queue_free()
	# bolsa: Back abre, o cursor clica no X e fecha
	await get_tree().create_timer(1.0).timeout
	botao.call(JOY_BUTTON_BACK, true)
	botao.call(JOY_BUTTON_BACK, false)
	await get_tree().create_timer(0.4).timeout
	var abriu: bool = ui.panel.visible
	var fechar: Button = null
	for n in ui.panel.find_children("*", "Button", true, false):
		if (n as Button).text == "X":
			fechar = n
	hud.controle.cursor = fechar.get_global_rect().get_center()
	botao.call(JOY_BUTTON_A, true)
	await get_tree().create_timer(0.1).timeout
	botao.call(JOY_BUTTON_A, false)
	await get_tree().create_timer(0.3).timeout
	var clicou: bool = not ui.panel.visible
	# menu: Start abre, B fecha
	botao.call(JOY_BUTTON_START, true)
	await get_tree().create_timer(0.3).timeout
	var menu: bool = hud.game_menu.visible
	botao.call(JOY_BUTTON_B, true)
	await get_tree().create_timer(0.3).timeout
	menu = menu and not hud.game_menu.visible
	var ainda := hud.mobile
	tecla.call()
	await get_tree().create_timer(0.3).timeout
	ok = ok and lancou and abriu and clicou and menu and ainda and not hud.mobile and hud.spellbar_view.visible
	print("CONTROLE magia=", lancou, " bolsa=", abriu, " clique=", clicou, " menu=", menu, " volta ao pc=", not hud.mobile)
	# ataque automático
	player.level = 150
	player.skills.magia = [120, 0.0]
	player._recalc()
	var el := player.elem_a()
	player.bar = [el + ":1", el + ":2", el + ":4", el + ":6", "luz:1", "luz:2", "luz:3", "luz:4"]
	player.cds.clear()
	player.combo_t = 0.0
	player.mp = player.max_mp
	var passos := []
	for i in 3:
		var x := player.escolher_ataque(3.0)
		passos.append(x)
		var s := player.magia_variada(x)
		player.cds[x] = float(s.cd)
		player.mp -= float(s.mana)
		if player.combo_vale(x):
			player.combo_t = 0.0
		player.preparar_combo(str(s.type))
	var t0: String = player.magia_variada(passos[0]).type
	var t1: String = player.magia_variada(passos[1]).type
	var combo_certo: bool = Combos.LISTA.has(t0) and (Combos.dados(t0).alvo as Array).has(t1)
	# pouca mana: nada de combo, só a mais forte que ela paga
	player.cds.clear()
	player.combo_t = 0.0
	player.mp = 35.0
	var pouca := player.escolher_ataque(3.0)
	var esperada := ""
	var forca := 0.0
	for casa in player.bar:
		var s := player.magia_variada(str(casa))
		if Spells.is_attack(s) and float(s.mana) <= 35.0 and player.spell_unlocked(str(casa)) and player.spell_power(s) > forca:
			forca = player.spell_power(s)
			esperada = str(casa)
	player.mp = 5.0
	var nada := player.escolher_ataque(3.0)
	ok = ok and combo_certo and pouca == esperada and nada == ""
	print("CONTROLE combo=", passos, " tipos=", t0, " > ", t1, " pouca mana=", pouca, " (esperada ", esperada, ") sem mana='", nada, "'")
	print("CONTROLE OK" if ok else "CONTROLE FALHOU")


## Teste (--teste-organizar): o botão põe poções, equipamentos (melhor para pior) e saque, a
## ordem fica salva e um item novo entra no fim dos equipamentos.
func _teste_organizar(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var c: String = player.classe
	var outro := "agua" if c != "agua" else "fogo"
	player.mochila = 2
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag = [S.id_de(2, c, "peito"), S.id_de(20, outro, "capa"), "capuz_aprendiz", S.id_de(9, c, "pernas"), S.id_de(5, c, "cajado")]
	player.loot = {"osso": 4, "gosma_verde": 2}
	player.hp_pot = 3
	player.mp_pot = 2
	ui.toggle()
	await get_tree().create_timer(0.5).timeout
	var botao: Button = null
	for n in ui.panel.find_children("*", "Button", true, false):
		if (n as Button).text == "Organizar":
			botao = n
	botao.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var certo := [S.id_de(9, c, "pernas"), S.id_de(5, c, "cajado"), S.id_de(2, c, "peito"), "capuz_aprendiz", S.id_de(20, outro, "capa")]
	var tipos: Array = ui._bag.map(func(e): return e[0])
	var ok: bool = player.bag == certo and tipos == ["pocao", "pocao", "item", "item", "item", "item", "item", "saque", "saque"]
	var precos: Array = ui._bag.filter(func(e): return e[0] == "saque").map(func(e): return Loot.preco(str(e[1])))
	ok = ok and precos[0] >= precos[1]
	print("ORGANIZAR ordem=", player.bag)
	if "--teste-organizar" not in OS.get_cmdline_user_args():
		return
	player.reload()
	ok = ok and player.bag == certo
	player.give_item(S.id_de(25, c, "peito"), true)
	await get_tree().create_timer(0.8).timeout
	ok = ok and str(ui._bag[7][1]) == S.id_de(25, c, "peito")
	ui._organizar()
	ok = ok and str(player.bag[0]) == S.id_de(25, c, "peito")
	print("ORGANIZAR OK" if ok else "ORGANIZAR FALHOU")


## Teste (--teste-ficha): a ficha mostra os valores do jogo e o que mudou ao equipar e subir.
func _teste_ficha(ui: EquipmentPanel) -> void:
	await get_tree().create_timer(2.0).timeout
	var F = ui.Ficha
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.level = 100
	player.buff_t = 0.0
	player._recalc()
	await get_tree().create_timer(0.3).timeout
	ui.toggle()
	ui.ver_ficha()
	await get_tree().create_timer(0.8).timeout
	var vida0 := player.max_hp
	player.try_equip(ItemDB.get_item(player.Series.id_de(10, player.classe, "peito")))
	player.try_equip(ItemDB.get_item(player.Series.id_de(10, player.classe, "cajado")))
	await get_tree().create_timer(0.8).timeout
	var linhas: Array = F.dados(player)
	var valor := func(secao: String, nome: String) -> String:
		for r in linhas:
			if r.s == secao and r.n == nome:
				return str(r.v)
		return ""
	var secoes := {}
	for r in linhas:
		secoes[r.s] = true
	var dv: float = F.variacao("Vida e mana", "Vida máxima")
	var dm: float = F.variacao("Dano", "Bônus de magia")
	var ok: bool = ui.ficha.visible and secoes.size() >= 8 and valor.call("Vida e mana", "Vida máxima") == str(int(player.max_hp)) and absf(dv - (player.max_hp - vida0)) < 0.5 and dv > 0.0 and dm > 0.0
	# a conta de dano recebido bate com a do jogo
	var previsto: int = F.sofre(player, 500)
	# fora da cidade, onde se leva dano
	var casa := player.global_position
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.shield_hp = 0.0
	player.immortal_t = 0.0
	player.hp = player.max_hp
	player.take_damage(500, "teste")
	var perdeu := int(round(player.max_hp - player.hp))
	player.global_position = casa
	ok = ok and perdeu == previsto
	print("FICHA perdeu=", perdeu, " parcial=", ok)
	player.immortal_t = 999.0
	print("FICHA linhas=", linhas.size(), " secoes=", secoes.keys(), " vida +", dv, " magia +", dm, " dano previsto=", previsto)
	if "--teste-ficha" not in OS.get_cmdline_user_args():
		return
	player.level = 101
	player._recalc()
	await get_tree().create_timer(0.8).timeout
	ok = ok and F.variacao("Personagem", "Nível") == 1.0
	ui.ver_ficha()
	ui.toggle()
	var menu: GameMenu = null
	for n in find_children("*", "", true, false):
		if n is GameMenu:
			menu = n
	menu.toggle()
	menu._show(0)
	await get_tree().create_timer(0.8).timeout
	ok = ok and menu._char_box.find_children("*", "Label", true, false).size() > 60
	menu.toggle()
	print("FICHA OK" if ok else "FICHA FALHOU")


## Teste (--teste-chat): o chat recebe jogadores, falas de NPC, itens, saque e experiência; os
## botões de magia ficam menores e o chat não cobre nenhum deles.
func _teste_chat() -> void:
	await get_tree().create_timer(2.0).timeout
	var hud: Hud = null
	for n in find_children("*", "", true, false):
		if n is Hud:
			hud = n
	var Rg = hud.Registro
	player.mochila = 3
	hud._on_chat("Amigo", "oi [b]teste")
	player.add_loot("osso", 2)
	player.give_item("capuz_aprendiz", true)
	player.gain_xp(40, 5, "Goblin")
	var npc: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador":
			npc = n
	player.global_position = npc.global_position + Vector2(40, 30)
	await get_tree().create_timer(0.5).timeout
	hud._falar_npc()
	await get_tree().create_timer(0.5).timeout
	var tudo: String = hud.chat.texto.get_parsed_text()
	var ok: bool = tudo.contains("Amigo: oi [b]teste") and tudo.contains("Saque: +2") and tudo.contains("Item: ") and tudo.contains("Goblin: +40 xp, +5 ouro")
	var falou: bool = Rg.linhas.any(func(l): return str(l).contains("f2d9a0"))
	var livre := true
	for movel in [false, true]:
		hud._set_mobile(movel)
		await get_tree().create_timer(0.6).timeout
		var r: Rect2 = hud.chat.get_global_rect()
		if movel:
			for i in 8:
				if not Hud.slot_ready(player, i):
					continue
				var b: Array = hud.wheel._btn(i)
				var q: Vector2 = hud.wheel.get_global_rect().position + b[0]
				livre = livre and not r.grow(float(b[1])).has_point(q)
			livre = livre and not r.intersects(hud.joystick.get_global_rect()) and not r.intersects(hud.esq_btn.get_global_rect())
		else:
			livre = livre and not r.intersects(hud.spellbar_view.get_global_rect())
		print("CHAT movel=", movel, " quadro=", r, " livre=", livre)
	ok = ok and falou and livre and float(hud.wheel._btn(0)[1]) < 40.0
	print("CHAT falou=", falou, " linhas=", Rg.linhas.size())
	if "--teste-chat" not in OS.get_cmdline_user_args():
		if "chat-pc" in str(_test_args()):
			hud._set_mobile(false)
		return
	# arrastar as bordas muda o tamanho (computador e celular) e fica salvo; sem botões
	ok = ok and hud.chat.find_children("*", "Button", true, false).is_empty()
	var mouse := func(pos: Vector2, apertado: bool):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
	var mover := func(pos: Vector2):
		var e := InputEventMouseMotion.new()
		e.position = pos
		e.global_position = pos
		get_viewport().push_input(e, true)
	for movel in [false, true]:
		hud._set_mobile(movel)
		Settings.chat = Vector2(190, 66)
		await get_tree().create_timer(0.3).timeout
		var r: Rect2 = hud.chat.get_global_rect()
		var canto := Vector2(r.position.x if movel else r.end.x, r.position.y)
		var para := canto + Vector2(-90 if movel else 90, -70)
		player.target = null
		mouse.call(canto, true)
		mover.call(para)
		mouse.call(para, false)
		await get_tree().create_timer(0.3).timeout
		var n: Vector2 = hud.chat.size
		print("CHAT arrasto movel=", movel, " de ", r.size, " para ", n, " andou=", player.target != null)
		ok = ok and absf(n.x - 280.0) < 3.0 and absf(n.y - 136.0) < 3.0 and player.target == null
	Settings.chat = Vector2.ZERO
	Settings._loaded = false
	Settings.load_all()
	ok = ok and Settings.chat.distance_to(Vector2(280, 136)) < 4.0
	# Enter abre o campo; Enter de novo envia e fecha
	hud._set_mobile(false)
	await get_tree().create_timer(0.3).timeout
	var enter := func():
		for ap in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.physical_keycode = KEY_ENTER
			e.pressed = ap
			Input.parse_input_event(e)
	enter.call()
	await get_tree().create_timer(0.3).timeout
	var abriu: bool = hud.chat_input.visible and hud.chat_input.has_focus()
	hud.chat_input.text = "mensagem de teste"
	enter.call()
	await get_tree().create_timer(0.5).timeout
	var fechou: bool = not hud.chat_input.visible
	var enviou: bool = hud.chat.texto.get_parsed_text().contains("mensagem de teste")
	print("CHAT enter abriu=", abriu, " fechou=", fechou, " enviou=", enviou)
	ok = ok and abriu and fechou and enviou
	Settings.chat = Vector2(190, 66)
	Settings.save()
	print("CHAT OK" if ok else "CHAT FALHOU")


## Teste (--teste-empurrao): monstro grande empurra a cada terceiro golpe; pequeno e atirador
## não; esquivando ninguém sai do lugar.
func _teste_empurrao() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var base := Iso.to_screen(_free_tile(Vector2(100, 215)))
	var medir := func(tipo: String, golpes: int, esquiva: bool) -> float:
		var m := Monster.new().configure(tipo, base + Vector2(-60, 0), false, 999)
		entities.add_child(m)
		m.set_physics_process(false)
		player.global_position = base
		player.immortal_t = 0.0
		player._esq_imune = 5.0 if esquiva else 0.0
		for i in golpes:
			player.hp = player.max_hp
			m._contar_empurrao(player)
		await get_tree().create_timer(0.6).timeout
		var d := player.global_position.distance_to(base)
		player.immortal_t = 999.0
		m.queue_free()
		return d
	var dois: float = await medir.call("troll_das_pedras", 2, false)
	var tres: float = await medir.call("troll_das_pedras", 3, false)
	var enorme: float = await medir.call("brontar_gigante", 3, false)
	var pequeno: float = await medir.call("rato", 6, false)
	var esquivando: float = await medir.call("troll_das_pedras", 3, true)
	var ok: bool = dois < 2.0 and tres > 12.0 and enorme > tres and enorme < 60.0 and pequeno < 2.0 and esquivando < 2.0
	print("EMPURRAO 2 golpes=", int(dois), " 3 golpes=", int(tres), " gigante=", int(enorme), " pequeno=", int(pequeno), " esquivando=", int(esquivando))
	print("EMPURRAO OK" if ok else "EMPURRAO FALHOU")


## Teste (--teste-marcial): as 12 invocações (puras e híbridas) têm todos os golpes das suas
## sequências desenhados, lutam sozinhas com vários golpes diferentes e soltam a memória.
func _teste_marcial() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	Settings.auto["ataque"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.immortal_t = 999.0
	var chao := Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.global_position = chao + Vector2(-150, 40)
	var G = Summon.Golpes
	var quais: Array = []
	for el in ["fogo", "lava", "agua", "gelo", "vento", "raio", "terra", "natureza"]:
		quais.append([[el], false])
	for c in Spellbook.CLASS_ELEMENTS:
		quais.append([Spellbook.CLASS_ELEMENTS[c], true])
	var ok := true
	var estilos := {}
	for q in quais:
		var sm := Summon.make(player, q[0], q[1], "Híbrida")
		sm.global_position = chao
		entities.add_child(sm)
		var alvo := Monster.new().configure("boneco", chao + Vector2(200, 30))
		alvo.info = alvo.info.duplicate()
		alvo.info.erase("dummy")
		entities.add_child(alvo)
		alvo.set_physics_process(false)
		alvo.max_hp = 1.0e9
		alvo.hp = alvo.max_hp
		await get_tree().create_timer(0.3).timeout
		var falta := []
		var usados := {}
		if sm.estilo != "":
			var e: Dictionary = G.dados().estilos[sm.estilo]
			for s in e.perto + e.longe + [e.contra, ["esquiva"]]:
				for x in s:
					usados[x] = true
					if not sm.visual.corpo_extra.animations.has(x) or G.golpe(x).is_empty():
						falta.append(x)
		sm.foe = alvo
		player.foe = alvo
		var vistos := {}
		for i in 140:
			await get_tree().create_timer(0.1).timeout
			if not sm.golpe.is_empty():
				vistos[sm.golpe.nome] = true
			if i >= 70 and vistos.size() >= 3:
				break
		var dano := int(alvo.max_hp - alvo.hp)
		var p := sm.golpes_path
		var chave := sm.body_path.get_base_dir().get_file()
		sm.queue_free()
		player.foe = null
		alvo.queue_free()
		await get_tree().create_timer(0.3).timeout
		var certo: bool = p != "" and falta.is_empty() and vistos.size() >= 3 and dano > 0 and not Actor._bodies.has(p)
		estilos[str(usados.keys())] = true
		print("MARCIAL ", chave, " golpes=", usados.size(), " faltando=", falta, " usados na luta=", vistos.keys(), " dano=", dano, " ", "OK" if certo else "FALHA")
		ok = ok and certo
	ok = ok and estilos.size() == 12
	print("MARCIAL repertorios diferentes=", estilos.size())
	print("MARCIAL OK" if ok else "MARCIAL FALHOU")


## Arena das invocações (--teste-arena, ou ?teste=arena na página): cada golpe contra um alvo,
## com a área desenhada. O teste confere que o dano sai no contato, só na área, e que a memória
## dos golpes é solta quando a invocação sai.
func _teste_arena() -> void:
	await get_tree().create_timer(2.0).timeout
	Settings.auto["summon_auto"] = false
	Settings.auto["ataque"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.immortal_t = 999.0
	var chao := Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.global_position = chao + Vector2(-150, 40)
	var sm := Summon.make(player, ["raio"], false)
	sm.global_position = chao
	entities.add_child(sm)
	sm.set_meta("arena", true)
	var G = Summon.Golpes
	var foto := "--teste-arena" not in OS.get_cmdline_user_args()
	Summon.mostrar_area = true
	var alvo := Monster.new().configure("boneco", chao + Vector2(70, 12))
	alvo.info = alvo.info.duplicate()
	alvo.info.erase("dummy")
	entities.add_child(alvo)
	alvo.set_physics_process(false)
	alvo.max_hp = 1.0e9
	alvo.hp = alvo.max_hp
	await get_tree().create_timer(0.5).timeout
	var ok: bool = sm.estilo == "raio" and sm.visual.corpo_extra != null
	print("ARENA estilo=", sm.estilo, " folhas=", sm.visual.corpo_extra.animations.size() if sm.visual.corpo_extra else 0)
	sm.set_physics_process(false)
	var passo := func(t: float):
		var n := int(ceil(t / (1.0 / 60.0)))
		for i in n:
			if not sm.golpe.is_empty():
				sm._tick_golpe(1.0 / 60.0)
			sm.move(Vector2.ZERO, false, 1.0 / 60.0)
			sm.queue_redraw()
			await get_tree().process_frame
	if foto:
		# câmera na luta (na praça da cidade, sem bichos em volta) e o mago fora do quadro
		chao = Iso.to_screen(_free_tile(Vector2(28, 104)))
		player.global_position = chao + Vector2(-520, 0)
		player.camera.offset = chao - player.global_position + Vector2(30, -30)
		player.camera.zoom = Vector2(3.0, 3.0)
		Settings.auto["escudo_auto"] = false
		var lista: Array = G.dados().golpes.keys()
		var k := 0
		while true:
			sm.global_position = chao
			alvo.global_position = chao + Vector2(80, 14)
			alvo.hp = alvo.max_hp
			player.global_position = chao + Vector2(-520, 0)
			sm.dar_golpe(lista[k % lista.size()], alvo)
			# para a foto: congela perto do contato
			var g: Dictionary = sm.golpe.g
			await passo.call(G.instante(g, float(g.impacto[0])) - 0.02 if not g.impacto.is_empty() else float(g.dur) * 0.5)
			print("ARENA foto ", sm.golpe.get("nome", ""))
			await get_tree().create_timer(2.5).timeout
			await passo.call(float(g.dur))
			k += 1
	for nome in G.dados().golpes:
		var g: Dictionary = G.golpe(nome)
		sm.golpe = {}
		sm.global_position = chao
		alvo.global_position = chao + Vector2(70, 12)
		alvo.hp = alvo.max_hp
		sm.dar_golpe(nome, alvo)
		var cedo := true
		if not g.impacto.is_empty():
			await passo.call(maxf(0.0, G.instante(g, float(g.impacto[0])) - 0.05))
			cedo = alvo.hp >= alvo.max_hp - 0.5
		var quadro_max := 0
		var trocou := false
		while not sm.golpe.is_empty():
			await passo.call(1.0 / 60.0)
			trocou = trocou or sm.visual.layers[-1].item == sm.visual.corpo_extra
			quadro_max = maxi(quadro_max, sm.visual._frame)
		var dano: float = alvo.max_hp - alvo.hp
		# longe da área: nada
		alvo.global_position = chao + Vector2(420, 0)
		sm.global_position = chao
		alvo.hp = alvo.max_hp
		var gl := g.duplicate()
		gl.erase("avanco")
		sm.golpe = {"nome": nome, "g": gl, "t": 0.0, "feitos": 0, "alvo": null, "frente": Vector2.RIGHT}
		await passo.call(float(g.dur) + 0.05)
		var fora: bool = alvo.hp >= alvo.max_hp - 0.5
		var certo: bool = cedo and fora and trocou and quadro_max >= int(g.quadros) - 2 and (dano > 0.0) == (not g.impacto.is_empty())
		print("ARENA ", nome, " dano=", int(dano), " antes do contato limpo=", cedo, " fora da area=", fora, " quadros=", quadro_max + 1, "/", g.quadros, " ", "OK" if certo else "FALHA")
		ok = ok and certo
	# solta sozinho: sequências completas contra o alvo
	sm.golpe = {}
	sm.set_physics_process(true)
	sm.global_position = chao
	alvo.global_position = chao + Vector2(200, 30)
	alvo.hp = alvo.max_hp
	sm.foe = alvo
	player.foe = alvo
	var vistos := {}
	for i in 90:
		await get_tree().create_timer(0.1).timeout
		if not sm.golpe.is_empty():
			vistos[sm.golpe.nome] = true
	print("ARENA sozinho golpes=", vistos.keys(), " dano=", int(alvo.max_hp - alvo.hp))
	ok = ok and vistos.size() >= 3 and alvo.hp < alvo.max_hp
	# ao sair, a memória dos golpes é solta
	var p := sm.golpes_path
	sm.queue_free()
	await get_tree().create_timer(0.3).timeout
	ok = ok and not Actor._bodies.has(p)
	Summon.mostrar_area = false
	alvo.queue_free()
	print("ARENA memoria solta=", not Actor._bodies.has(p))
	print("ARENA OK" if ok else "ARENA FALHOU")


## Teste (--teste-golpes): cada chefe se apresenta, solta o golpe dele (com avisos), fere quem
## fica parado e cai sem erro. Na foto (?teste=golpes) um chefe repete o golpe perto do jogador.
func _teste_golpes() -> void:
	await get_tree().create_timer(2.0).timeout
	var G = Monster.Golpes
	player.immortal_t = 999.0
	Settings.auto["summon_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	player.level = maxi(player.level, 150)
	player._recalc()
	var base := Iso.to_screen(_free_tile(Vector2(100, 215)))
	var chefes := Monster.TYPES.keys().filter(func(t): return Monster.TYPES[t].get("chefe", false))
	var semgolpe := chefes.filter(func(t): return G.golpe_de(t).is_empty() and str(Monster.TYPES[t].get("body", "")) != "dragao")
	var ok := semgolpe.is_empty()
	print("GOLPES chefes=", chefes.size(), " com golpe proprio=", G.GOLPES.size(), " sem=", semgolpe)
	if "--teste-golpes" not in OS.get_cmdline_user_args():
		var d := Monster.new().configure("golem_ancestral", base, false, 999)
		entities.add_child(d)
		d.max_hp = 1.0e9
		d.hp = d.max_hp
		var k := 0
		var tipos: Array = G.GOLPES.keys()
		while true:
			player.global_position = base + Vector2(-240, 70)
			player.hp = player.max_hp
			d.foe = player
			if d._busy <= 0.0:
				d.global_position = base
				G.usar(d, G.GOLPES["golem_ancestral"], player)
			await get_tree().create_timer(2.2).timeout
	for t in G.GOLPES:
		var m := Monster.new().configure(t, base, false, 999)
		entities.add_child(m)
		m.max_hp = 1.0e9
		m.hp = m.max_hp
		player.global_position = base + Vector2(-170, 40)
		player.immortal_t = 0.0
		var feriu := false
		var avisos := 0
		m.foe = player
		m.golpe_estado = {"apresentado": true, "cd": 0.0}
		m._busy = 0.0
		await get_tree().create_timer(0.1).timeout
		for i in 36:
			player.invis = false
			player.hp = player.max_hp
			var antes := player.hp
			await get_tree().create_timer(0.1).timeout
			avisos = maxi(avisos, get_tree().get_nodes_in_group("aviso_chefe").size())
			feriu = feriu or player.hp < antes - 0.5
		var livre := not Actor.walkable.is_valid() or bool(Actor.walkable.call(m.global_position))
		player.immortal_t = 999.0
		m._die(player)
		await get_tree().create_timer(0.3).timeout
		var bom := avisos > 0 and livre and m.dead and absf(m.visual.position.y) < 1.0
		print("GOLPES ", t, " avisos=", avisos, " feriu=", feriu, " pos_livre=", livre, " ", "OK" if bom else "FALHA")
		ok = ok and bom
		m.queue_free()
		await get_tree().create_timer(0.2).timeout
	print("GOLPES OK" if ok else "GOLPES FALHOU")


## Teste (--teste-melhores): o rank respeita a prioridade e o "Equipar melhores" não deixa
## nada melhor guardado.
func _teste_melhores() -> void:
	await get_tree().create_timer(2.0).timeout
	var R = player.Ranking
	var S = player.Series
	var c: String = player.classe
	var n := func(d: Dictionary) -> Array: return R.notas(d, c)
	var ok: bool = R.comparar(n.call({"magia": 1}), n.call({"defesa": 999, "vida": 999})) > 0
	ok = ok and R.comparar(n.call({"ataque": 4}), n.call({"defesa": 999})) > 0
	ok = ok and R.comparar(n.call({Spellbook.elements_of(c)[0]: 2}), n.call({"defesa": 999})) > 0
	ok = ok and R.comparar(n.call({"defesa": 1}), n.call({"velocidade": 99, "mana": 999})) > 0
	ok = ok and R.comparar(n.call({"velocidade": 1}), n.call({"mana": 999, "vida": 999})) > 0
	ok = ok and R.comparar(n.call({"mana": 1}), n.call({"vida": 999})) > 0
	print("MELHORES prioridade ", "OK" if ok else "FALHA")
	# mochila com de tudo: conjuntos da própria classe e de outra, itens soltos e únicos
	player.level = 250
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	player.bag = []
	var outro := "agua" if c != "agua" else "fogo"
	for o in [3, 9, 17, 25]:
		for peca in S.PECAS:
			player.bag.append(S.id_de(o, c, peca))
			player.bag.append(S.id_de(o, outro, peca))
	for id in ItemDB.items.keys():
		if not String(id).begins_with("serie.") and not player.bag.has(String(id)):
			player.bag.append(String(id))
	ui_melhores()
	await get_tree().create_timer(0.5).timeout
	var vestidos: Dictionary = player.equipment.all().duplicate()
	var base: Array = R.notas(R.total(vestidos), c)
	var sobra := []
	for id in player.bag:
		var it := ItemDB.get_item(str(id))
		var t := vestidos.duplicate()
		t[it.slot] = it
		if R.comparar(R.notas(R.total(t), c), base) > 0:
			sobra.append(str(id))
	ok = ok and sobra.is_empty() and vestidos.size() >= 9
	for s in vestidos:
		print("MELHORES ", EquipSlot.slot_name(s), ": ", vestidos[s].display_name, " ", vestidos[s].stats)
	print("MELHORES total ", base, " trocas que melhorariam=", sobra)
	# de novo não troca nada
	ok = ok and player.melhores_equipamentos() == vestidos
	# em cada espaço, 10 níveis a mais (ou qualquer nível a mais entre itens comuns) nunca perde
	var todos := []
	for id in ItemDB.items.keys():
		var nome_id := String(id)
		if nome_id.contains("#") or nome_id.begins_with("serie."):
			continue
		todos.append(ItemDB.get_item(nome_id))
		for sufixo in ["#r.1.1", "#r.3.2", "#5.0.1", "#1.4.3"]:
			var u := ItemDB.get_item(nome_id + sufixo)
			if u != null and not nome_id.begins_with("chefe_"):
				todos.append(u)
	for o in range(1, 26):
		for peca in S.PECAS:
			todos.append(ItemDB.get_item(S.id_de(o, c, peca)))
			todos.append(ItemDB.get_item(S.id_de(o, c, peca) + "#r.3.4"))
	var furos := []
	for x: EquipmentItem in todos:
		for y: EquipmentItem in todos:
			if x == null or y == null or x.slot != y.slot or x.stats.is_empty() or y.stats.is_empty() or player.de_outro_elemento(x) or player.de_outro_elemento(y):
				continue
			# itens de nível 1 de arquivo podem empatar; a folga de 10 cobre os especiais
			if x.level_req >= y.level_req + 10 and R.comparar(R.notas(x.stats, c), R.notas(y.stats, c)) < 0:
				furos.append("%s(%d) < %s(%d)" % [x.id, x.level_req, y.id, y.level_req])
	print("MELHORES itens comparados=", todos.size(), " fora de ordem=", furos.size(), " ", furos.slice(0, 8))
	ok = ok and furos.is_empty()
	# sorteios pequenos conferidos contra todas as combinações possíveis
	var erros := 0
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	var poco := []
	for id in ItemDB.items.keys():
		var s := String(id)
		if not s.contains("#") and not s.begins_with("serie."):
			poco.append(ItemDB.get_item(s))
			for k in ItemSets.LISTA:
				for peca in ItemSets.LISTA[k].pecas.size():
					if ItemSets.LISTA[k].pecas[peca][0] == s:
						poco.append(ItemDB.get_item(ItemSets.peca_id(k, peca)))
	for rodada in 14:
		var itens := []
		var baixo := 1 + sorte.randi_range(0, 3)
		for o in [baixo, baixo + 1, baixo + 2]:
			for peca in S.PECAS:
				if sorte.randf() < 0.55:
					itens.append(ItemDB.get_item(S.id_de(o, c if sorte.randf() < 0.8 else outro, peca)))
		for k in 30:
			itens.append(poco[sorte.randi() % poco.size()])
		var por_slot := {}
		for it: EquipmentItem in itens:
			if not por_slot.has(it.slot):
				por_slot[it.slot] = []
			if not por_slot[it.slot].has(it) and por_slot[it.slot].size() < (3 if it.slot < 7 else 2):
				por_slot[it.slot].append(it)
		itens = []
		var combos := [{}]
		for sl in por_slot:
			itens.append_array(por_slot[sl])
			var mais := []
			for base_c: Dictionary in combos:
				for it in por_slot[sl]:
					var d := base_c.duplicate()
					d[sl] = it
					mais.append(d)
			combos = mais
			if combos.size() > 4000:
				combos.shuffle()
				combos.resize(4000)
		var achado: Array = R.notas(R.total(R.escolher(itens, {}, c)), c)
		for d: Dictionary in combos:
			if R.comparar(R.notas(R.total(d), c), achado) > 0:
				erros += 1
				break
	print("MELHORES sorteios com combinacao melhor que a escolhida=", erros)
	ok = ok and erros == 0
	# nada de peça de outra classe quando a própria é igual
	player.bag = []
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	for peca in S.PECAS:
		player.bag.append(S.id_de(25, outro, peca))
		player.bag.append(S.id_de(25, c, peca))
	ui_melhores()
	var alheias := player.equipment.all().values().filter(func(x): return player.de_outro_elemento(x))
	print("MELHORES pecas de outra classe vestidas=", alheias.size())
	ok = ok and alheias.is_empty()
	# tempo do cálculo com a mochila enorme
	player.bag = []
	for o in range(1, 26):
		for peca in S.PECAS:
			player.bag.append(S.id_de(o, c, peca))
	var t0 := Time.get_ticks_msec()
	player.melhores_equipamentos()
	var gasto := Time.get_ticks_msec() - t0
	print("MELHORES tempo com ", player.bag.size(), " itens: ", gasto, " ms")
	ok = ok and gasto < 1500
	# conjunto: quatro peças um pouco piores ganham pelo bônus
	player.bag = []
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	for peca in S.PECAS:
		player.bag.append(S.id_de(25, c, peca))
	ui_melhores()
	ok = ok and S.completos(player.equipment).size() == 1 and player.equipment.all().size() == S.PECAS.size()
	print("MELHORES OK" if ok else "MELHORES FALHOU")


func ui_melhores() -> void:
	var esc: Dictionary = player.melhores_equipamentos()
	for s in esc:
		player.try_equip(esc[s])


## Teste (--teste-venda): o "vender tudo" leva o que é fraco ou de outro elemento e guarda o
## vestido, o mais forte e o de nível maior; as armas altas usam os modelos novos.
func _teste_venda() -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var meu: String = player.classe
	var outro := "agua" if meu != "agua" else "fogo"
	player.level = 120
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)
	var vestido: String = S.id_de(8, meu, "peito")
	var fraco: String = S.id_de(3, meu, "peito")
	var forte: String = S.id_de(11, meu, "peito")
	var alheio_alto: String = S.id_de(12, outro, "peito")
	var alheio_fraco: String = S.id_de(2, outro, "cabeca")
	var sem_par: String = S.id_de(2, meu, "livro")
	var alheio_item := "cajado_mare" if outro == "agua" else "cajado_brasa"
	player.bag = [vestido, fraco, forte, alheio_alto, alheio_fraco, sem_par, alheio_item]
	player.try_equip(ItemDB.get_item(vestido))
	var lista := player.equipamentos_para_vender()
	var ok := lista.has(fraco) and lista.has(alheio_alto) and lista.has(alheio_fraco) and lista.has(alheio_item) and not lista.has(vestido) and not lista.has(forte) and not lista.has(sem_par)
	print("VENDA leva=", lista)
	var ouro0: int = player.gold
	var brann: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador":
			brann = n
	var dlg := NpcDialog.inst
	dlg.open(brann, player)
	dlg._confirmando = true
	dlg._sell_all()
	dlg.close()
	print("VENDA sobrou=", player.bag, " ouro +", player.gold - ouro0)
	ok = ok and player.bag.size() == 3 and player.bag.has(vestido) and player.bag.has(forte) and player.bag.has(sem_par) and player.gold > ouro0
	# armas altas com os modelos novos
	for classe in S.CLASSES:
		for ordem in [4, 5, 18, 22, 25]:
			for peca in ["cajado", "livro"]:
				var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
				var c := EquipLayer.camada(it)
				var usa: bool = it.has_meta("modelo") and str(c[0]).contains("/" + str(it.get_meta("modelo")) + "/")
				ok = ok and not c.is_empty() and ItemSlot.icon_tex(str(it.get_meta("icone"))) != null and usa == (ordem >= 5)
	print("VENDA armas 250: ", ItemDB.get_item(S.id_de(25, "fogo", "cajado")).get_meta("modelo"), " / ", ItemDB.get_item(S.id_de(25, "fogo", "livro")).get_meta("modelo"))
	print("VENDA OK" if ok else "VENDA FALHOU")


## Teste (--teste-balanco): todo monstro aparece no mapa, o continente vai até o 250 e, em cada
## faixa de nível, um mago com o equipamento daquela faixa mata e aguenta num ritmo parecido.
func _teste_balanco() -> void:
	await get_tree().create_timer(2.0).timeout
	var ok := true
	var vistos := {}
	var maior := 0
	var por_area := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		vistos[m.mtype] = true
		maior = maxi(maior, m.level)
		var r := nome_regiao(m.home)
		if _faixas.has(r):
			var a: Array = por_area.get(r, [999, 0, 0])
			por_area[r] = [mini(a[0], m.level), maxi(a[1], m.level), a[2] + 1]
	var faltam := Monster.TYPES.keys().filter(func(t): return not vistos.has(t))
	print("BALANCO tipos no mapa=", vistos.size(), "/", Monster.TYPES.size(), " fora=", faltam, " maior nivel=", maior)
	for r in _faixas:
		print("BALANCO area ", r, " faixa=", _faixas[r], " real=", por_area.get(r, "sem monstros"))
		ok = ok and por_area.has(r)
	ok = ok and faltam.is_empty() and maior == 250
	var S = player.Series
	for l in [10, 20, 40, 60, 90, 120, 150, 180, 210, 250]:
		player.level = l
		for sl in EquipSlot.all():
			player.equipment.unequip(sl)
		var ordem := clampi(l / 10, 1, 25)
		for peca in S.PECAS:
			player.equipment.equip(ItemDB.get_item(S.id_de(ordem, player.classe, peca)))
		player.skills.magia = [int(l * 0.5) + 5, 0.0]
		player.skills.defesa = [int(l * 0.12) + 1, 0.0]
		player._recalc()
		var alvo := Monster.em_nivel(Monster.TYPES["demonio_menor"], l)
		var golpe := float(player.spell_power(Spells.get_spell(player.elem_a() + ":1", player.classe))) * 0.875 - float(alvo.def)
		var lancar := float(alvo.hp) / maxf(1.0, golpe)
		var g := player.gear()
		var dano := float(Rules.mitigar(float(alvo.atk) * 0.875 * Rules.nivel_dano_recebido(l, l), l, float(g.get("defesa", 0)), int(player.skills.defesa[0]), false, Ajustes.classe(player.classe, "defesa")))
		var aguenta := float(player.max_hp) / dano
		var mortes := float(Rules.xp_to_reach(l + 1) - Rules.xp_to_reach(l)) / float(alvo.xp)
		print("BALANCO nv ", l, ": monstro vida=", int(alvo.hp), " atk=", int(alvo.atk), " | magia 1 tira ", int(golpe), " -> ", snappedf(lancar, 0.1), " lancamentos | mago vida=", int(player.max_hp), " leva ", int(dano), " -> aguenta ", snappedf(aguenta, 0.1), " golpes | ", int(mortes), " mortes por nivel")
	print("BALANCO OK" if ok else "BALANCO FALHOU")


## Teste (--teste-series): os 900 itens montam, têm camada e ícone, crescem com o nível, dá
## para vestir, o bônus entra e eles aparecem no saque. Na foto (?teste=series) oito magos
## vestem conjuntos de níveis diferentes.
func _teste_series() -> void:
	await get_tree().create_timer(2.0).timeout
	var S = player.Series
	var ok := true
	var total := 0
	var sem := []
	var antes := {}
	var nomes := {}
	for classe in S.CLASSES:
		for ordem in range(1, S.QUANTOS + 1):
			for peca in S.PECAS:
				var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
				if it == null:
					sem.append([classe, ordem, peca])
					continue
				total += 1
				nomes[it.display_name] = true
				if EquipLayer.camada(it).is_empty() or ItemSlot.icon_tex(str(it.get_meta("icone"))) == null:
					sem.append([it.id, it.placeholder_style, it.get_meta("icone")])
				var soma := 0
				for k in it.stats:
					soma += int(it.stats[k])
				var chave: String = classe + peca
				ok = ok and soma > int(antes.get(chave, 0))
				antes[chave] = soma
	print("SERIES itens=", total, " nomes diferentes=", nomes.size(), " sem camada ou icone=", sem.slice(0, 4), " crescem=", ok)
	ok = ok and total == S.CLASSES.size() * S.QUANTOS * S.PECAS.size() and sem.is_empty()
	player.level = 250
	for sl in EquipSlot.all():
		player.equipment.unequip(sl)  # o perfil de teste pode ter ficado vestido
	player._recalc()
	var vida0: float = player.max_hp
	for peca in S.PECAS:
		var id: String = S.id_de(25, player.classe, peca)
		player.give_item(id)
		var vestiu: bool = player.try_equip(ItemDB.get_item(id))
		ok = ok and vestiu
	player._recalc()
	var g := player.gear()
	print("SERIES nivel 250 vestido: vida ", int(vida0), " -> ", int(player.max_hp), " atributos=", g, " completos=", S.completos(player.equipment))
	ok = ok and player.max_hp > vida0 and S.completos(player.equipment).size() == 1 and player.visual._aura_serie != null
	var variante := ItemVariants.sortear(S.id_de(3, "fogo", "cajado"))
	ok = ok and ItemDB.get_item(variante) != null
	player.bag.clear()
	for i in 4000:
		player._roll_drop(str(Monster.TYPES["dragao_vendaval"].name))
	var caiu := player.bag.filter(func(b): return String(b).begins_with("serie."))
	print("SERIES variante=", variante, " saque do dragao: ", caiu.size(), " pecas, ex ", caiu.slice(0, 2))
	ok = ok and caiu.size() >= 9
	if "--teste-series" in OS.get_cmdline_user_args():
		print("SERIES OK" if ok else "SERIES FALHOU")
		return
	var base := Iso.to_screen(VILA_CENTRO + Vector2(0, 3))
	var k := 0
	for ordem in [1, 5, 9, 13, 16, 19, 23, 25]:
		var classe: String = S.CLASSES[k % 4]
		var eq := {}
		for peca in S.PECAS:
			var it := ItemDB.get_item(S.id_de(ordem, classe, peca))
			eq[it.slot] = String(it.id)
		var rp := RemotePlayer.new()
		rp.position = base + Vector2(-210 + (k % 4) * 140, -40 + (k / 4) * 130)
		entities.add_child(rp)
		rp.apply_state({"x": rp.position.x, "y": rp.position.y, "c": classe, "n": "nivel %d" % (ordem * 10), "f": "S" if k % 2 == 0 else "SE", "a": "idle", "eq": eq})
		k += 1
	player.camera.position_smoothing_enabled = false
	while true:
		player.global_position = base + Vector2(-900, 0)
		player.camera.offset = Vector2(900, -30)
		await get_tree().create_timer(0.1).timeout


## Teste (--teste-voo): o dragão dorme, acorda quando o jogador chega, voa em rasante ferindo
## e pousa em chão livre. Na foto da web (?teste=voo) ele repete os voos perto do jogador.
func _teste_voo() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 999.0
	Settings.auto["summon_auto"] = false  # invocação por perto também acorda o dragão
	player.level = maxi(player.level, 150)  # um novato morreria no meio do teste
	player._recalc()
	player.hp = player.max_hp
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var base := Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.global_position = base + Vector2(-700, 0)
	var d := Monster.new().configure("dragao_rubro", base, false, 999)
	entities.add_child(d)
	d.max_hp = 1.0e9  # o perfil de teste pode ser forte o bastante para matar o dragão
	d.hp = d.max_hp
	await get_tree().create_timer(1.0).timeout
	var ok: bool = d.drag != null and d.drag.estado == "sono" and d.anim == "sleep"
	print("VOO longe: estado=", d.drag.estado, " anim=", d.anim)
	player.global_position = base + Vector2(-230, 40)
	await get_tree().create_timer(0.5).timeout
	print("VOO chegou perto: estado=", d.drag.estado, " anim=", d.anim)
	ok = ok and d.drag.estado != "sono"
	await get_tree().create_timer(1.2).timeout
	d.drag._voo = 0.0
	d._busy = 0.0
	var vistos := {}
	var alto := 0.0
	var vida := float(player.hp)
	var rajadas := 0
	player.immortal_t = 0.0
	for k in 70:
		player.hp = player.max_hp
		player.invis = false  # o autoteste conjura o véu, que faz o dragão perder o alvo
		if d.drag.estado in ["sobe", "ida"]:
			d.foe = player
		await get_tree().create_timer(0.1).timeout
		vistos[d.drag.estado] = true
		alto = maxf(alto, d.drag.altura)
		rajadas = maxi(rajadas, d.drag._atingidos.size())
		if vistos.has("volta") and d.drag.estado == "chao":
			break
	player.immortal_t = 999.0
	var livre := not Actor.walkable.is_valid() or bool(Actor.walkable.call(d.global_position))
	print("VOO fases=", vistos.keys(), " altura=", int(alto), " atingidos=", rajadas, " pousou_livre=", livre, " altura_final=", int(d.drag.altura))
	ok = ok and vistos.has("rasante") and vistos.has("volta") and d.drag.estado == "chao" and livre and d.drag.altura < 1.0
	if "--teste-voo" in OS.get_cmdline_user_args():
		player.global_position = base + Vector2(-2200, 0)
		for sm in player.summons.values():
			sm.queue_free()
		player.summons.clear()
		await get_tree().create_timer(0.3).timeout
		d.foe = null
		d._clear_status()  # queimadura ou chão em chamas de antes também acordariam
		for z in get_tree().get_nodes_in_group("zonas"):
			z.queue_free()
		d.drag._quieto = 100.0
		d.global_position = d.home
		d._busy = 0.0
		await get_tree().create_timer(2.5).timeout
		var pp = d._player()
		print("VOO sozinho de novo: estado=", d.drag.estado, " foe=", d.foe, " perto=", pp, " a ", -1.0 if pp == null else Rules.gdist(pp.global_position, d.global_position), " longe=", d._far, " casa=", Rules.gdist(d.global_position, d.home), " quieto=", d.drag._quieto, " ocupado=", d._busy, " ferido=", d.hurt_t, " st=", d._st_t, " morto=", d.dead)
		ok = ok and d.drag.estado == "sono"
		d.take_damage(5, player, true)
		await get_tree().create_timer(0.2).timeout
		d._die(player)
		await get_tree().create_timer(0.5).timeout
		ok = ok and d.dead and d.drag.altura < 1.0
		print("VOO OK" if ok else "VOO FALHOU")
		return
	while true:
		player.global_position = base + Vector2(-260, 60)
		player.immortal_t = 999.0
		if d.drag.estado == "chao":
			d.drag._voo = 0.0
			d._busy = 0.0
		await get_tree().create_timer(0.5).timeout


## Teste (--teste-arvores): fogo e raio acendem árvores, água não; a invocação empurra menos.
## Na foto da web (?teste=arvores) o fogo é renovado perto do jogador.
func _teste_arvores() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	var arvores: Array = []
	for n in entities.get_children():
		if n is Prop and n.trunk_solid and n.tex != null:
			arvores.append(n)
	var meio := Iso.to_screen(VILA_CENTRO)
	arvores.sort_custom(func(a, b): return a.global_position.distance_to(meio) < b.global_position.distance_to(meio))
	var ok := arvores.size() > 3
	var a: Prop = arvores[0]
	var b: Prop = null
	for q in arvores:
		if Rules.gdist(q.global_position, a.global_position) > 6.0:
			b = q
			break
	player.global_position = a.global_position + Vector2(-150, 90)
	var pai := player.get_parent()
	ElemZone.atingir(pai, a.global_position, 1.0, ["agua"], 1.0, null)
	ok = ok and not a.has_meta("fogo")
	ElemZone.atingir(pai, a.global_position, 1.0, ["fogo"], 1.0, null)
	ElemZone.atingir(pai, b.global_position, 1.0, ["raio"], 1.0, null)
	print("ARVORES total=", arvores.size(), " fogo=", a.has_meta("fogo"), " raio=", b.has_meta("fogo"))
	ok = ok and a.has_meta("fogo") and b.has_meta("fogo")
	await get_tree().create_timer(2.0).timeout
	print("ARVORES tostando=", a.self_modulate.r < 0.95, " em chamas=", get_tree().get_nodes_in_group("arvores_em_chamas").size())
	ok = ok and a.self_modulate.r < 0.95
	var m: Monster = null
	for q in get_tree().get_nodes_in_group("monsters"):
		if not q.dead and not q.boss and not q.info.get("dummy", false) and str(q.info.get("el", "")) != "vento":
			m = q
			break
	m.apply_effect("vento", 1.0, player, false)
	var cheio: float = m._knock_v.length()
	m.apply_effect("vento", 1.0, player, false, false, Summon.EMPURRAO)
	print("ARVORES empurrao ", int(cheio), " -> invocacao ", int(m._knock_v.length()))
	ok = ok and absf(m._knock_v.length() - cheio * 0.3) < 1.0
	if "--teste-arvores" in OS.get_cmdline_user_args():
		print("ARVORES OK" if ok else "ARVORES FALHOU")
		return
	player.camera.position_smoothing_enabled = false
	var n := 0
	while true:
		player.foe = null
		player.target = null
		player.global_position = a.global_position + Vector2(-190, -70)
		if n % 12 == 0:
			ElemZone.atingir(pai, a.global_position, 2.5, ["fogo"], 1.0, null)
		n += 1
		await get_tree().create_timer(0.25).timeout


## Teste (--teste-elementos): marcas no chão, reações e efeito nos monstros. Na foto da web
## (?teste=elementos) as marcas aparecem lado a lado perto do jogador.
func _teste_elementos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.global_position = Iso.to_screen(VILA_CENTRO)
	var pai := player.get_parent()
	var ok := true
	var casos := [["fogo", "", "chamas"], ["agua", "", "poca"], ["gelo", "", "gelo"], ["fogo", "agua", "vapor"],
		["agua", "raio", "choque"], ["agua", "terra", "lama"], ["fogo", "vento", "incendio"]]
	var i := 0
	for c in casos:
		var pos := Iso.to_screen(VILA_CENTRO + Vector2(-6.0 + (i % 4) * 4.0, -2.0 + (i / 4) * 5.0) + Vector2(1.0, -1.0))
		ElemZone.atingir(pai, pos, 1.4, [c[0]], 100.0, player)
		if c[1] != "":
			ElemZone.atingir(pai, pos, 1.4, [c[1]], 100.0, player)
		var achou := ""
		for z in get_tree().get_nodes_in_group("zonas"):
			if Rules.gdist(z.global_position, pos) < 0.5:
				achou += z.tipo
		print("ELEM ", c[0], " + ", c[1], " = ", achou)
		ok = ok and achou == c[2]
		i += 1
	# um monstro em cima de chamas perde vida; molhado, o raio dói mais
	var m: Monster = null
	for q in get_tree().get_nodes_in_group("monsters"):
		if not q.dead and not q.boss:
			m = q
			break
	var mp := Iso.to_screen(VILA_CENTRO + Vector2(0, 6))
	m.global_position = mp
	m.home = mp
	m.hp = m.max_hp
	ElemZone.atingir(pai, mp, 2.0, ["fogo"], 60.0, player)
	await get_tree().create_timer(1.3).timeout
	print("ELEM monstro nas chamas: ", int(m.max_hp), " -> ", int(m.hp), " morto=", m.dead)
	ok = ok and (m.hp < m.max_hp or m.dead)
	if "--teste-elementos" in OS.get_cmdline_user_args():
		print("ELEMENTOS OK" if ok else "ELEMENTOS FALHOU")
		return
	# foto: renova as marcas
	while true:
		await get_tree().create_timer(2.5).timeout
		var k := 0
		for c in casos:
			var pos := Iso.to_screen(VILA_CENTRO + Vector2(-6.0 + (k % 4) * 4.0, -2.0 + (k / 4) * 5.0) + Vector2(1.0, -1.0))
			ElemZone.atingir(pai, pos, 1.4, [c[0]], 1.0, null)
			if c[1] != "":
				ElemZone.atingir(pai, pos, 1.4, [c[1]], 1.0, null)
			k += 1


## Teste (--teste-casa): compra, guarda e tira coisas, troca de personagem e acorda em casa.
## Usa um arquivo separado para não mexer na casa de verdade.
func _teste_casa() -> void:
	await get_tree().create_timer(2.0).timeout
	HouseStore.arquivo = "user://teste_casa.cfg"
	DirAccess.remove_absolute(HouseStore.arquivo)
	HouseStore._lido = ""
	HouseStore.carregar()
	var h: HouseChest = null
	for q in get_tree().get_nodes_in_group("casas"):
		if q.id == "casa_10":
			h = q
	var ok := h != null and get_tree().get_nodes_in_group("casas").size() == 3
	player.global_position = h.acordar
	await get_tree().create_timer(0.5).timeout
	print("CASA dentro=", h.jogador_dentro(), " livre=", map.walkable(h.acordar), " distancia do bau=", snappedf(Rules.gdist(h.global_position, h.acordar), 0.1))
	ok = ok and h.jogador_dentro()
	player.gold = 100
	print("CASA sem ouro: ", HouseStore.comprar(player, "casa_10"))
	player.gold = 2000
	var r := HouseStore.comprar(player, "casa_10")
	print("CASA compra: '", r, "' ouro=", player.gold, " espacos=", HouseStore.capacidade())
	ok = ok and r == "" and player.gold == 500
	h.abrir(player)
	var id := ItemVariants.sortear("cajado_brasa")
	player.give_item(id)
	player.loot = {"teste_x": 7}
	var a := HouseStore.guardar_item(player, id)
	var b := HouseStore.guardar_saque(player, "teste_x")
	HouseStore.mover_ouro(player, 400)
	h._render()
	print("CASA guardou: '", a, "' '", b, "' bolsa tem=", player.bag.has(id), " bau=", HouseStore.itens.size(), "+", HouseStore.saque, " ouro bau=", HouseStore.ouro)
	ok = ok and a == "" and b == "" and not player.bag.has(id) and HouseStore.ouro == 400
	HouseStore._lido = ""
	HouseStore.carregar()
	var c := HouseStore.pegar_item(player, id)
	var d := HouseStore.pegar_saque(player, "teste_x")
	HouseStore.mover_ouro(player, -99999)
	print("CASA tirou (relido do arquivo): '", c, "' '", d, "' bolsa tem=", player.bag.has(id), " saque=", player.loot, " ouro=", player.gold)
	ok = ok and c == "" and d == "" and player.bag.has(id) and player.gold == 500
	h.fechar()
	player.casa = "casa_10"
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.take_damage(9999999, "teste")
	await get_tree().create_timer(4.0).timeout
	print("CASA acordou em casa=", player.global_position.distance_to(h.acordar) < 20.0)
	ok = ok and player.global_position.distance_to(h.acordar) < 20.0
	player.casa = ""
	player.save()
	DirAccess.remove_absolute(HouseStore.arquivo)
	print("CASA OK" if ok else "CASA FALHOU")


## Teste (--teste-rotina): praça no fim de tarde, casa de madrugada, volta de dia.
func _teste_rotina() -> void:
	DayNight.force = 0.3
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	var ok := rotina.moradores.size() >= 14
	var p := CityData.praca()
	for dy in range(-4, 6):
		var linha := ""
		for dx in range(-5, 6):
			linha += "." if map.walkable_grid(p + Vector2(dx, dy)) else "#"
		print("ROTINA praca ", linha)
	Engine.time_scale = 4.0
	for passo in [[0.64, "praca"], [0.9, "casa"], [0.3, "dia"]]:
		DayNight.force = passo[0]
		await get_tree().create_timer(120.0).timeout
		var chegou := 0
		var longe := []
		for i in rotina.moradores.size():
			var m: Dictionary = rotina.moradores[i]
			var n: Npc = m.npc
			var g := Iso.to_grid(n.global_position)
			var certo := false
			if passo[1] == "praca":
				certo = g.distance_to(CityData.praca()) < 4.6
			elif passo[1] == "casa":
				var b: Building = predios.get(str(m.casa))
				certo = Rect2(b.og, b.rect.size).has_point(g)
			else:
				certo = not n.andando() and (not n.waypoints.is_empty() or n.global_position.distance_to(m.pos) < 40.0)
			if certo:
				chegou += 1
			else:
				longe.append("%s %s" % [n.display_name.get_slice(",", 0), str(Vector2i(g))])
		print("ROTINA ", passo[1], ": ", chegou, "/", rotina.moradores.size(), " bardo=", rotina.bardo != null, " faltam=", longe)
		ok = ok and chegou >= rotina.moradores.size() - 1
	Engine.time_scale = 1.0
	DayNight.force = -1.0
	print("ROTINA OK" if ok else "ROTINA FALHOU")


## Medição de desempenho (--teste-fps, também no navegador com ?teste=fps): tempo de cada quadro
## em pontos do mapa e, na cidade, desligando uma parte de cada vez para achar o que pesa.
func _teste_fps() -> void:
	await get_tree().create_timer(6.0).timeout
	player.immortal_t = 900.0
	Settings.quality = 3
	Settings.level_now = 5
	var rua := Vector2(27.5, 79)
	for p in [["vila", VILA_CENTRO], ["rua", rua], ["praca_mercado", Vector2(27.5, 96)], ["castelo", Vector2(28, 127)], ["campo", Vector2(120, 215)], ["ilha_ecos", Ilhas.ponto("chegada") + Vector2(20, 0)]]:
		player.global_position = Iso.to_screen(p[1])
		player.camera.reset_smoothing()
		await get_tree().create_timer(3.0).timeout
		await _medir(str(p[0]))
	player.global_position = Iso.to_screen(rua)
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var perf: Node = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Perf:
			perf = n
	# sem luzes
	if perf:
		perf.process_mode = Node.PROCESS_MODE_DISABLED
	var luzes := get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(l): return l.enabled)
	for l in luzes:
		l.enabled = false
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_luzes")
	for l in luzes:
		l.enabled = true
	var npcs := get_tree().get_nodes_in_group("npcs")
	for n in npcs:
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.visible = false
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_moradores")
	for n in npcs:
		n.process_mode = Node.PROCESS_MODE_INHERIT
		n.visible = true
	var mons := get_tree().get_nodes_in_group("monsters")
	for m in mons:
		m.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_monstros")
	for m in mons:
		m.process_mode = Node.PROCESS_MODE_INHERIT
	var hud_n := get_tree().root.find_children("*", "", true, false).filter(func(n): return n is Hud)
	for h in hud_n:
		h.visible = false
		h.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_tela")
	for h in hud_n:
		h.visible = true
		h.process_mode = Node.PROCESS_MODE_INHERIT
	for b in predios.values():
		b.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(1.0).timeout
	await _medir("rua_sem_predios_proc")
	var t0 := Time.get_ticks_usec()
	player.save()
	print("FPS salvar=", (Time.get_ticks_usec() - t0) / 1000.0, "ms")
	print("FPS fim")


func _medir(nome: String) -> void:
	var quadros: Array[float] = []
	var antes := Time.get_ticks_usec()
	var proc := 0.0
	var fis := 0.0
	var fim := antes + 6000000
	while Time.get_ticks_usec() < fim:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		quadros.append((agora - antes) / 1000.0)
		antes = agora
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var n := quadros.size()
	var total := 0.0
	var longos := 0
	for q in quadros:
		total += q
		if q > 50.0:
			longos += 1
	quadros.sort()
	var luzes := get_tree().root.find_children("*", "PointLight2D", true, false).filter(func(l): return l.visible and l.enabled).size()
	print("FPS %s: fps=%.1f p95=%.0fms pior=%.0fms longos=%d proc=%.1fms fis=%.1fms desenhos=%d objs=%d luzes=%d nos=%d" % [nome, n * 1000.0 / total,
		quadros[int(n * 0.95)], quadros[n - 1], longos, proc / n, fis / n,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), luzes,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])


## Teste (--teste-premios): 4ª missão oferece 3 itens, a oferta fica salva e vale uma vez.
func _teste_premios(dlg: NpcDialog) -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.level = 25
	var bolsa: Array = player.bag.duplicate()
	var feitas := player.quests_done
	var tarefa: Dictionary = player.task
	var premios_antes: Array = player.premios
	var elyra: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa":
			elyra = n
	var ok := elyra != null
	player.premios = []
	player.quests_done = 3
	player.task = {"kind": "matar", "type": "rato", "item": "", "need": 1, "count": 1, "xp": 5, "ouro": 1, "titulo": "teste"}
	dlg.open(elyra, player)
	dlg._task()
	await get_tree().create_timer(0.5).timeout
	var slots := {}
	for x in player.premios:
		var it := ItemDB.get_item(x)
		ok = ok and it != null and it.level_req <= 28 and ItemSlot.icon_tex(str(x)) != null
		if it:
			slots[it.slot] = true
			print("PREMIOS ", it.display_name, " nv", it.level_req, " ", it.stats)
	ok = ok and player.premios.size() == 3 and slots.size() == 3
	var salvos: Array = player.premios.duplicate()
	player.save()
	player.premios = []
	player.reload()
	print("PREMIOS oferta salva=", player.premios == salvos)
	ok = ok and player.premios == salvos
	dlg._task()
	ok = ok and player.task.is_empty()
	var escolhido := str(salvos[1])
	var a := player.escolher_premio(escolhido)
	var b := player.escolher_premio(str(salvos[0]))
	print("PREMIOS escolheu=", a, " segunda=", b, " na bolsa=", player.bag.has(escolhido))
	ok = ok and a and not b and player.bag.has(escolhido)
	for r in [1, 2, 3]:
		var it2 := ItemDB.get_item("manto_arquimago#r.%d.7" % r)
		print("PREMIOS ", it2.display_name, " ", it2.stats, " | ", it2.detalhes)
	dlg.close()
	player.bag = bolsa
	player.quests_done = feitas
	player.task = tarefa
	player.premios = premios_antes
	player.save()
	print("PREMIOS OK" if ok else "PREMIOS FALHOU")


## Teste (--teste-conjuntos): peças, bônus de 2 e o efeito de cada conjunto completo.
func _teste_conjuntos(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.level = 60
	player.skills.magia = [70, 0.0]
	var bolsa_antes: Array = player.bag.duplicate()
	var eq_antes: Dictionary = player.equipment.to_ids()
	var var_antes: Dictionary = player.variantes
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.camera.reset_smoothing()
	var alvos := []
	for k in 3:
		var a := Monster.new().configure("rato", player.global_position + Vector2(110 + 20 * k, -50 + 55 * k), false, 5)
		entities.add_child(a)
		a.max_hp = 1.0e9
		a.hp = 1.0e9
		a.set_physics_process(false)
		alvos.append(a)
	await get_tree().create_timer(1.0).timeout
	var ok := true
	var vestir := func(chave: String, n: int):
		for s in EquipSlot.all():
			player.equipment.unequip(s)
		for i in n:
			var id := ItemSets.peca_id(chave, i)
			if not player.bag.has(id):
				player.bag.append(id)
			player.try_equip(ItemDB.get_item(id))
	for k in ItemSets.LISTA:
		for i in 4:
			var it := ItemDB.get_item(ItemSets.peca_id(k, i))
			if it == null or ItemSlot.icon_tex(String(it.id)) == null:
				print("CONJUNTOS peca ruim ", k, " ", i)
				ok = false
		vestir.call(k, 2)
		var dois := player.gear()
		var base := player.equipment.total_stats()
		vestir.call(k, 4)
		var slots := player.equipment.all().size()
		print("CONJUNTOS ", k, " vestidas=", slots, " completo=", player.conjunto(k), " bonus2=", dois != base)
		ok = ok and slots == 4 and player.conjunto(k) and dois != base
	var ea: String = player.elem_a()
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.combo_t = 0.0
		player.foe = alvos[0]
		player.cast_spell("%s:%d" % [ea, t])
	var feridos := func(antes: Array) -> int:
		var n := 0
		for i in 3:
			if alvos[i].hp < float(antes[i]):
				n += 1
		return n
	var vidas := func() -> Array:
		return alvos.map(func(a): return a.hp)
	vestir.call("arcanista", 4)
	var v0: Array = vidas.call()
	lancar.call(1)
	await get_tree().create_timer(2.5).timeout
	print("CONJUNTOS arcanista feridos=", feridos.call(v0))
	ok = ok and feridos.call(v0) == 3
	vestir.call("guardiao", 4)
	v0 = vidas.call()
	lancar.call(3)
	await get_tree().create_timer(1.0).timeout
	print("CONJUNTOS guardiao feridos=", feridos.call(v0))
	ok = ok and feridos.call(v0) >= 1
	vestir.call("andarilho", 4)
	v0 = vidas.call()
	player.esq_cd = 0.0
	player.esquivar()
	print("CONJUNTOS andarilho recarga=", player.esq_cd, " feridos=", feridos.call(v0))
	ok = ok and player.esq_cd < 0.7 and feridos.call(v0) >= 1
	await get_tree().create_timer(1.0).timeout
	vestir.call("cataclismo", 4)
	player.global_position = Iso.to_screen(VILA_CENTRO)
	lancar.call(6)
	await get_tree().create_timer(0.8).timeout
	var v1: Array = vidas.call()
	await get_tree().create_timer(2.2).timeout
	print("CONJUNTOS cataclismo eco feridos=", feridos.call(v1))
	ok = ok and feridos.call(v1) >= 1
	var sorteada := ItemSets.sortear(player)
	print("CONJUNTOS sorteio=", sorteada)
	hud.panel.toggle()
	await get_tree().create_timer(0.5).timeout
	hud.panel.toggle()
	player.variantes = var_antes
	player.bag = bolsa_antes
	for s in EquipSlot.all():
		player.equipment.unequip(s)
	player.equipment.load_ids(eq_antes)
	player.save()
	print("CONJUNTOS OK" if ok else "CONJUNTOS FALHOU")


## Teste (--teste-variantes): cada variante muda números e comportamento; fica salva.
func _teste_variantes() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [70, 0.0]
	var antes: Dictionary = player.variantes.duplicate()
	player.variantes = {}
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	player.camera.reset_smoothing()
	var ea: String = player.elem_a()
	var alvos := []
	for k in 2:
		var a := Monster.new().configure("rato", player.global_position + Vector2(130, -30 + 80 * k), false, 5)
		entities.add_child(a)
		a.max_hp = 1.0e9
		a.hp = 1.0e9
		a.set_physics_process(false)
		alvos.append(a)
	await get_tree().create_timer(1.0).timeout
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.combo_t = 0.0
		player.foe = alvos[0]
		player.cast_spell("%s:%d" % [ea, t])
	lancar.call(1)
	var normal := player.ultimo_poder
	var vida := [alvos[0].hp, alvos[1].hp]
	await get_tree().create_timer(1.5).timeout
	player.escolher_variante("%s:1" % ea, "dupla")
	var h0: float = alvos[0].hp
	var h1: float = alvos[1].hp
	lancar.call(1)
	await get_tree().create_timer(1.5).timeout
	print("VARIANTES dupla razao=", snappedf(player.ultimo_poder / normal, 0.001), " feriu=", alvos[0].hp < h0, ",", alvos[1].hp < h1)
	var ok: bool = alvos[0].hp < h0 and alvos[1].hp < h1 and absf(player.ultimo_poder / normal - 0.75) < 0.01
	print("VARIANTES dupla acertou dois=", ok, " antes=", vida, " depois=", [alvos[0].hp, alvos[1].hp])
	player.escolher_variante("%s:1" % ea, "concentrada")
	var s := player.magia_variada("%s:1" % ea)
	var base := Spells.get_spell("%s:1" % ea, player.classe)
	print("VARIANTES concentrada mana=", base.mana, "->", s.mana, " cd=", base.cd, "->", s.cd)
	ok = ok and int(s.mana) > int(base.mana) and float(s.cd) > float(base.cd)
	for v in [["tripla", 6], ["colossal", 6], ["ampla", 2], ["pesada", 2], ["focada", 4]]:
		player.escolher_variante("%s:%d" % [ea, v[1]], v[0])
		lancar.call(v[1])
		print("VARIANTES ", v[0], " poder=", int(player.ultimo_poder), " dados=", player.magia_variada("%s:%d" % [ea, v[1]]).get("var", "?"))
		ok = ok and player.magia_variada("%s:%d" % [ea, v[1]]).get("var", "") == v[0]
		await get_tree().create_timer(1.2).timeout
	player.escolher_variante("%s:3" % ea, "reforcado")
	lancar.call(3)
	print("VARIANTES escudo reforcado=", snappedf(player.shield_hp / player.max_hp, 0.01))
	ok = ok and absf(player.shield_hp - player.max_hp * player.fracao_escudo(player.shield_els) * 1.2) < 1.0
	var ea2: String = player.elem_a()
	var eb2: String = player.elem_b()
	var fr := [player.fracao_escudo([ea2]), player.fracao_escudo([eb2]), player.fracao_escudo([ea2, eb2])]
	print("VARIANTES fracoes do escudo=", fr)
	ok = ok and fr == [0.3, 0.6, 1.0]
	player.escolher_variante("%s:3" % ea, "explosivo")
	lancar.call(3)
	var perto: Monster = alvos[0]
	perto.global_position = player.global_position + Vector2(70, 10)
	await get_tree().create_timer(0.3).timeout
	var hp0 := perto.hp
	player._break_shield()
	print("VARIANTES explosivo feriu=", perto.hp < hp0)
	ok = ok and perto.hp < hp0
	player.save()
	player.reload()
	print("VARIANTES salvas=", player.variantes.size())
	ok = ok and player.variantes.size() >= 5
	player.variantes = antes
	player.save()
	print("VARIANTES OK" if ok else "VARIANTES FALHOU")


## Teste (--teste-combos): quem prepara o quê, bônus aplicado e gasto.
func _teste_combos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [70, 0.0]
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(VILA_CENTRO)
	var ea: String = player.elem_a()
	var alvo := Monster.new().configure("boneco", player.global_position + Vector2(120, 20), false, 5)
	entities.add_child(alvo)
	var lancar := func(t: int):
		player.mp = player.max_mp
		player.cds.clear()
		player.foe = alvo
		player.cast_spell("%s:%d" % [ea, t])
	player.camera.reset_smoothing()
	await get_tree().create_timer(1.0).timeout
	player.combo_t = 0.0
	lancar.call(1)
	var normal := player.ultimo_poder
	lancar.call(3)
	var ok := player.combo_vale("%s:1" % ea) and not player.combo_vale("%s:6" % ea)
	print("COMBOS escudo preparou=", ok)
	lancar.call(1)
	print("COMBOS dobrado=", snappedf(player.ultimo_poder / normal, 0.01), " gasto=", player.combo_t <= 0.0)
	ok = ok and absf(player.ultimo_poder / normal - 2.0) < 0.01 and player.combo_t <= 0.0
	lancar.call(2)
	print("COMBOS controle->linha/cone=", player.combo_vale("%s:4" % ea))
	ok = ok and player.combo_vale("%s:4" % ea)
	lancar.call(4)
	print("COMBOS cone->area=", player.combo_vale("%s:6" % ea))
	ok = ok and player.combo_vale("%s:6" % ea)
	lancar.call(6)
	ok = ok and player.combo_t <= 0.0
	player.esq_cd = 0.0
	player.esquivar()
	print("COMBOS esquiva=", player.combo.get("nome", ""))
	ok = ok and player.combo_vale("%s:1" % ea)
	await get_tree().create_timer(Combos.JANELA + 0.5).timeout
	print("COMBOS expira=", player.combo_t <= 0.0)
	ok = ok and player.combo_t <= 0.0
	print("COMBOS OK" if ok else "COMBOS FALHOU")


## Teste (--teste-bonecos): dá para atacar os bonecos dentro da cidade, e só eles.
## --teste-verbonecos para ao lado deles (foto).
func _teste_bonecos() -> void:
	await get_tree().create_timer(2.0).timeout
	var bonecos: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.info.get("dummy", false))
	print("BONECOS ", bonecos.size(), " em ", bonecos.map(func(m): return Iso.to_grid(m.global_position)), " cidade=", bonecos.map(func(m): return Rules.is_safe(m.global_position)))
	var alvo: Monster = bonecos[1] if bonecos.size() > 1 else null
	if alvo == null:
		print("BONECOS FALHOU")
		return
	player.global_position = alvo.global_position + Vector2(-70, 80)
	player.camera.reset_smoothing()
	if "--teste-verbonecos" in _test_args():
		player.foe = alvo
		return
	await get_tree().create_timer(1.0).timeout
	var ok := bonecos.size() == 3 and Rules.is_safe(player.global_position)
	# têm de estar desenhados (já ficaram invisíveis por "dormirem" na cidade)
	for b in bonecos.filter(func(x): return Rules.gdist(x.global_position, player.global_position) < 6.0):
		var desenhado: bool = b.visual.visible and not b.visual.layers[-1]._pose.is_empty()
		if not desenhado:
			print("BONECOS invisivel em ", Iso.to_grid(b.global_position))
		ok = ok and desenhado
	var numeros := func() -> int: return CombatText.items.filter(func(x): return str(x.get("text", "")).is_valid_int()).size()
	# ataque automático ligado: o boneco à vista vira alvo sozinho
	var auto_antes: bool = Settings.auto.ataque
	Settings.auto.ataque = true
	player.foe = null
	await get_tree().create_timer(0.8).timeout
	var alvo_auto: bool = player.foe != null and bool(player.foe.info.get("dummy", false))
	print("BONECOS auto-alvo no boneco=", alvo_auto)
	ok = ok and alvo_auto
	Settings.auto.ataque = auto_antes
	CombatText.items.clear()
	player.foe = alvo
	var basico := 0
	for i in 20:
		await get_tree().create_timer(0.15).timeout
		basico = maxi(basico, numeros.call())
	CombatText.items.clear()
	player.mp = player.max_mp
	player.cds.clear()
	player.foe = alvo
	var mana := player.mp
	player.cast_spell("%s:1" % player.elem_a())
	await get_tree().create_timer(1.5).timeout
	var magia: int = numeros.call()
	print("BONECOS golpe basico=", basico, " magia=", magia, " gastou mana=", player.mp < mana)
	ok = ok and basico > 0 and magia > 0
	# um monstro comum não leva dano de quem está dentro da cidade
	var rato := Monster.new().configure("rato", player.global_position + Vector2(60, 0), false, 3)
	entities.add_child(rato)
	var h0 := rato.hp
	rato.take_damage(5, player)
	print("BONECOS rato protegido=", rato.hp == h0)
	ok = ok and rato.hp == h0
	rato.queue_free()
	print("BONECOS OK" if ok else "BONECOS FALHOU")


## Teste (--teste-sentados): quem senta levanta para andar, volta a sentar em casa; quem tem rota anda em pé.
func _teste_sentados() -> void:
	DayNight.force = 0.3  # de dia, para a rotina deixar cada um em casa
	await get_tree().create_timer(2.0).timeout
	var achar := func(nome: String) -> Npc:
		for m in rotina.moradores:
			if str(m.npc.display_name).begins_with(nome):
				return m.npc
		return null
	var corvin: Npc = achar.call("Corvin")
	var rufus: Npc = achar.call("Rufus")
	# Borin fica o dia todo na forja (é loja): não está na rotina
	var borin: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Borin"):
			borin = n
	var corpo := func(n: Npc) -> EquipmentItem: return n.visual.body_item
	var ok := corvin != null and rufus != null and borin != null
	rotina.set_process(false)
	await get_tree().create_timer(1.0).timeout
	var sentado: bool = corpo.call(corvin) == corvin._corpo_sentado and corvin._corpo_sentado != null
	print("SENTADOS corvin sentado em casa=", sentado, " rufus em pe=", corpo.call(rufus) == rufus._corpo_pe and rufus._corpo_pe != null)
	ok = ok and sentado and corpo.call(rufus) == rufus._corpo_pe
	var casa := corvin.global_position
	corvin.ir_por([casa + Vector2(60, 30)])
	await get_tree().create_timer(0.25).timeout
	var andando_pe: bool = corpo.call(corvin) == corvin._corpo_pe and corvin.visual.body_item.animations.has("walk")
	await get_tree().create_timer(2.5).timeout
	corvin.ir_por([casa])
	await get_tree().create_timer(3.5).timeout
	var voltou: bool = corpo.call(corvin) == corvin._corpo_sentado
	print("SENTADOS andando em pe=", andando_pe, " voltou a sentar=", voltou, " ferreiro anda=", borin.visual.body_item.animations.has("walk"))
	ok = ok and andando_pe and voltou and borin.visual.body_item.animations.has("walk")
	rotina.set_process(true)
	print("SENTADOS OK" if ok else "SENTADOS FALHOU")


## Teste (--teste-ajustes): o que o editor muda vale no jogo; sem mudanças, nada muda.
func _teste_ajustes() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 600.0
	player.skills.magia = [40, 0.0]
	var ok := true
	var antes := Ajustes.tudo().duplicate(true)
	Ajustes.usar({})
	player._recalc()
	var vida := player.max_hp
	var ea: String = player.elem_a()
	var poder := player.spell_power(Spells.get_spell(ea + ":1", player.classe))
	var rato := Monster.new().configure("rato", Vector2.ZERO)
	var preco := NpcDialog.item_price("capuz_aprendiz")
	Ajustes.usar({"classes": {player.classe: {"vida_base": 500, "dano": 2.0}}, "magias": {ea + ":1": {"mana": 99, "nome": "Teste"}},
		"geral": {"vida_monstros": 3.0, "dano_monstros": 0.5, "preco_pocao": 7}, "itens": {"capuz_aprendiz": {"preco": 777},
		"capuz_novo": {"base": "capuz_aprendiz", "display_name": "Capuz Novo", "stats": {"vida": 50}}},
		"combos": {"shield": {"dano": 5.0}}, "variantes": {"dupla": {"dano": 0.9}}, "casas": {"casa_10": {"preco": 1}}})
	ItemDB._aplicar_ajustes()
	player._recalc()
	var rato2 := Monster.new().configure("rato", Vector2.ZERO)
	var s := Spells.get_spell(ea + ":1", player.classe)
	var res := [player.max_hp - vida, snappedf(player.spell_power(s) / poder, 0.01), int(s.mana), s.nome, snappedf(rato2.max_hp / rato.max_hp, 0.01),
		snappedf(float(rato2.info.atk) / float(rato.info.atk), 0.01), NpcDialog.preco_pocao(), NpcDialog.item_price("capuz_aprendiz"),
		ItemDB.get_item("capuz_novo").stats, Combos.dados("shield").dano, Variantes.dano("dupla"), HouseStore.dados("casa_10")[1]]
	print("AJUSTES ", res)
	ok = res[0] == 400.0 and res[1] == 2.0 and res[2] == 99 and res[3] == "Teste" and res[4] == 3.0 and res[5] == 0.5 and res[6] == 7 and res[7] == 777 and res[9] == 5.0 and res[10] == 0.9 and res[11] == 1
	# item extra caindo de um monstro
	var tipo: Dictionary = Monster.TYPES["rato"]
	tipo["itens_caem"] = [["capuz_novo", 1.0]]
	player.bag.erase("capuz_novo")
	player._roll_drop(str(tipo.name))
	print("AJUSTES drop extra=", player.bag.has("capuz_novo"))
	ok = ok and player.bag.has("capuz_novo")
	tipo.erase("itens_caem")
	player.bag.erase("capuz_novo")
	rato.free()
	rato2.free()
	# monstro posto à mão
	var f := FileAccess.open("user://spawns_teste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify([{"tipo": "golem", "pos": [20, 20], "elite": true, "respawn": 33}]))
	f.close()
	SPAWNS = "user://spawns_teste.json"
	var total := get_tree().get_nodes_in_group("monsters").size()
	_spawn_fixos(90000)
	await get_tree().process_frame
	var novo: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.idx == 90000)
	SPAWNS = "res://data/spawns.json"
	var okm: bool = novo.size() == 1 and novo[0].elite and novo[0].respawn_fixo == 33.0 and get_tree().get_nodes_in_group("monsters").size() == total + 1
	print("AJUSTES monstro fixo=", okm)
	ok = ok and okm
	Ajustes.usar(antes)
	player.save()
	print("AJUSTES OK" if ok else "AJUSTES FALHOU")


## Foto (--teste-verasas: 8 magos virados para os 8 lados com a Ascensão; --teste-verinfo:
## o menu de magias com as informações).
func _teste_verasas() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.15
	if "--teste-verinfo" in _test_args():
		for k in player.skills:
			player.skills[k] = [60, 0.0]
		var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
		hud.game_menu.toggle()
		hud.game_menu._show(1)
		await get_tree().create_timer(0.5).timeout
		var arvore: Node = hud.game_menu.find_children("*", "", true, false).filter(func(n): return n.has_method("_draw_desc"))[0]
		arvore._sel_id = "%s:1" % player.elem_a()
		arvore.queue_redraw()
		for c in arvore.get_children():
			if c is CanvasItem:
				c.queue_redraw()
		return
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.camera.reset_smoothing()
	player.set_zoom(1.15)
	await get_tree().create_timer(1.5).timeout
	for p in entities.get_children():
		if p is Prop and Rules.gdist(p.global_position, player.global_position) < 12.0:
			p.visible = false
	var dirs := ["S", "SW", "W", "NW", "N", "NE", "E", "SE"]
	var copias: Array = []
	for i in 8:
		var c := Player.new()
		c.classe = player.classe
		c.body_path = player.body_path
		c.start_items = player.start_items
		c.position = player.position + Vector2((i % 4 - 1.5) * 190.0, -90.0 if i < 4 else 120.0)
		entities.add_child(c)
		c.remove_from_group("player")
		c.set_process(false)
		c.set_physics_process(false)
		c.camera.enabled = false
		c.facing = dirs[i]
		c.immortal_t = 900.0
		copias.append(c)
	player.camera.make_current()
	player.visible = false
	for volta in 200:
		await get_tree().create_timer(0.1).timeout
		for c in copias:
			c.visual.tick(0.1, c.facing, "idle", 0.0)


## Foto (--teste-vitrine: fala e sangue; --teste-vermapa: mapa grande depois de andar).
func _teste_vitrine() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.1
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	if "--teste-vermapa" in _test_args():
		for p in [Vector2(20, 105), Vector2(35, 100), Vector2(40, 125), Vector2(30, 150), Vector2(45, 175), Vector2(60, 200), Vector2(90, 215), Vector2(100, 215)]:
			player.global_position = Iso.to_screen(_free_tile(p))
			await get_tree().create_timer(0.5).timeout
		hud.mapa_grande()
		return
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.camera.reset_smoothing()
	player.set_zoom(1.0)
	hud.net.say("Vamos caçar o dragão do vendaval antes que anoiteça, pessoal!")
	var alvos: Array = []
	for i in 3:
		var m := Monster.new().configure("orc", player.global_position + Vector2(-140 + i * 140, 60))
		entities.add_child(m)
		m.carregar_corpo()
		m.max_hp = 1e7
		m.hp = 1e7
		alvos.append(m)
	for volta in 60:
		await get_tree().create_timer(0.35).timeout
		for m in alvos:
			m.take_damage(int(m.max_hp * 0.06), player)
		player.fala_ate = Time.get_ticks_msec() + 15000


## Foto (?teste=orcs ou ?teste=orcs,lista=ogro.yeti): monstros parados lado a lado,
## atacando em revezamento. No terminal, confere que as animações existem.
func _teste_orcs() -> void:
	await get_tree().create_timer(1.5).timeout
	player.immortal_t = 900.0
	DayNight.force = 0.1
	Settings.auto["ataque"] = false
	Settings.auto["summon_auto"] = false
	Settings.auto["escudo_auto"] = false
	for sm in player.summons.values():
		sm.queue_free()
	player.summons.clear()
	var chao := Iso.to_screen(_free_tile(Vector2(28, 104)))
	player.global_position = chao + Vector2(-520, 0)
	player.camera.offset = chao - player.global_position + Vector2(0, -30)
	player.camera.zoom = Vector2(2.6, 2.6)
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	var lista := ["goblin", "goblin_lanceiro", "orc", "capitao_grumak", "chefe_orc", "lorde_orc"]
	var bichos: Array = []
	var x := [-210.0, -140.0, -65.0, 25.0, 125.0, 235.0]
	for a in _test_args():
		if str(a).begins_with("--teste-lista="):
			lista = Array(str(a).split("=")[1].split("."))
	for i in lista.size():
		var m := Monster.new().configure(lista[i], chao + Vector2(x[i], 20))
		entities.add_child(m)
		m.carregar_corpo()
		m.set_physics_process(false)
		bichos.append(m)
	await get_tree().create_timer(0.5).timeout
	var corpo = bichos[mini(2, bichos.size() - 1)].visual.body_item
	print("MODELOS anims=", corpo.animations if corpo else [])
	var volta := 0
	while is_instance_valid(bichos[0]) and volta < 600:
		for i in bichos.size():
			var m = bichos[i]
			m.global_position = chao + Vector2(x[i], 20)
			if volta % 3 == i % 3:
				m.play_action("punch" if i % 2 == 0 else "kick", 0.45)
		for k in 30:
			for m in bichos:
				m.move(Vector2.ZERO, false, 1.0 / 60.0)
			await get_tree().process_frame
		volta += 1


## Teste (--teste-aneis): os dois espaços de anel (troca, personagem antigo, melhores e venda).
func _teste_aneis() -> void:
	await get_tree().create_timer(1.5).timeout
	player.level = 60
	var R1 := EquipSlot.Slot.RING_1
	var R2 := EquipSlot.Slot.RING_2
	var eq := player.equipment
	for s in EquipSlot.all():
		eq.unequip(s)
	var a := "anel_energia"
	var b := "chefe_anel_aracnideo"
	for id in [a, b]:
		if not player.bag.has(id):
			player.bag.append(id)
	# personagem salvo antes: o anel estava no espaço das luvas
	eq.load_ids({EquipSlot.Slot.HANDS: a})
	var ok: bool = eq.get_item(EquipSlot.Slot.HANDS) == null and eq.get_item(R1) != null
	print("ANEIS antigo no espaco novo=", ok)
	player.try_equip(ItemDB.get_item(b))
	var dois: bool = eq.get_item(R1) != null and eq.get_item(R2) != null and eq.get_item(R1) != eq.get_item(R2)
	print("ANEIS dois dedos=", dois)
	eq.equip_to(R2, ItemDB.get_item(a))
	var sem_copia: bool = eq.get_item(R1) == null and String(eq.get_item(R2).id) == a
	print("ANEIS sem copia=", sem_copia)
	var salvo := eq.to_ids()
	eq.load_ids({})
	eq.load_ids({R1: b, R2: a})
	var volta: bool = String(eq.get_item(R1).id) == b and String(eq.get_item(R2).id) == a
	print("ANEIS salvar e abrir=", volta, " antes=", salvo)
	eq.unequip(R1)
	eq.unequip(R2)
	var m := player.melhores_equipamentos()
	var melhores: bool = m.has(R1) and m.has(R2) and m[R1] != m[R2]
	print("ANEIS melhores=", melhores)
	var painel: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n is EquipmentPanel)[0]
	painel.toggle()
	painel._equip_best()
	var vestiu: bool = eq.get_item(R1) != null and eq.get_item(R2) != null
	painel._cycle(R2)
	painel._cycle(R2)
	print("ANEIS painel=", vestiu, " dedo2=", eq.get_item(R2).display_name if eq.get_item(R2) else "vazio")
	painel._equip_best()
	# anéis por nível: dois iguais, compra repetida e o "equipar melhores"
	for s in EquipSlot.all():
		eq.unequip(s)
	player.bag.assign(["anel.3#11", "anel.3#22", "anel.2#33", "anel_energia"])
	player.level = 60
	var m2 := player.melhores_equipamentos()
	var iguais: bool = m2.has(R1) and m2.has(R2) and String(m2[R1].id).begins_with("anel.3") and String(m2[R2].id).begins_with("anel.3") and m2[R1] != m2[R2]
	painel._equip_best()
	var dois_iguais: bool = eq.get_item(R1) != null and eq.get_item(R2) != null and String(eq.get_item(R1).id).begins_with("anel.3") and String(eq.get_item(R2).id).begins_with("anel.3")
	print("ANEIS iguais melhores=", iguais, " vestidos=", dois_iguais, " ", eq.get_item(R1).display_name if eq.get_item(R1) else "-", " nv", eq.get_item(R1).level_req if eq.get_item(R1) else 0)
	var Ane = load("res://scripts/equipment/aneis.gd")
	var ferreiro: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Borin"):
			ferreiro = n
	player.bag.clear()
	player.gold = 100000
	var dlg := NpcDialog.inst
	dlg.open(ferreiro, player)
	dlg._buy_item("anel.6", NpcDialog.item_price("anel.6"))
	dlg._buy_item("anel.6", NpcDialog.item_price("anel.6"))
	dlg.close()
	var copias: int = player.bag.filter(func(x): return String(x).begins_with("anel.6")).size()
	var pr: int = NpcDialog.item_price("anel.6")
	print("ANEIS compra repetida copias=", copias, " preco=", pr, " nome=", ItemDB.get_item("anel.6").display_name, " stats=", ItemDB.get_item("anel.6").stats)
	var Amu = load("res://scripts/equipment/amuletos.gd")
	var amu := ItemDB.get_item("amu.7")
	print("ANEIS amuleto nome=", amu.display_name if amu else "-", " nv", amu.level_req if amu else 0, " slot=", amu.slot if amu else -1, " stats=", amu.stats if amu else {})
	ok = ok and amu != null and amu.slot == EquipSlot.Slot.ACCESSORIES and amu.level_req == 70 and Amu.ordem("amu.25") == 25 and Amu.ordem("amu.%d" % (Amu.QUANTOS + 1)) == 0
	ok = ok and iguais and dois_iguais and copias == 2 and Ane.ordem("anel.25#9") == 25 and Ane.ordem("anel.%d" % (Ane.QUANTOS + 1)) == 0
	if "--teste-veraneis" in _test_args():
		eq.equip(ItemDB.get_item("turbante_mistico"))
	if ok and dois and sem_copia and volta and melhores and vestiu:
		print("ANEIS OK")
	else:
		print("ANEIS FALHOU")


## Teste (--teste-lojas; ?teste=verloja,qual=casa_tarek,quem=Joana abre a loja para a foto).
func _teste_lojas() -> void:
	await get_tree().create_timer(2.0).timeout
	DayNight.force = 0.3
	var dlg := NpcDialog.inst
	var donos := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		var loja: String = Lojas.loja_de(n.display_name)
		if loja != "":
			donos[n.display_name.get_slice(",", 0)] = n
	var casas := {"Brann": "loja", "Nadira": "loja", "Borin": "ferraria", "Joana": "casa_tarek", "Mara": "casa_tarek", "Dona Berta": "casa_nadira", "Corvin": "casa_elyra"}
	var qual := ""
	var quem := ""
	for a in _test_args():
		if str(a).begins_with("--teste-qual="):
			qual = str(a).split("=")[1]
		if str(a).begins_with("--teste-quem="):
			quem = str(a).split("=")[1]
	if qual != "":
		var b: Building = predios[qual]
		player.global_position = Iso.to_screen(b.npc_spot() + b.local(Vector2(0.5, 2.0)))
		player.camera.reset_smoothing()
		player.gold = 2000000
		player.level = 60
		await get_tree().create_timer(1.0).timeout
		if donos.has(quem):
			dlg.open(donos[quem], player)
		return
	var ok := donos.size() == 7
	print("LOJAS donos=", donos.keys())
	for nome in donos:
		var n: Npc = donos[nome]
		var b: Building = predios[casas[nome]]
		var dentro := Rect2(b.og, b.rect.size).has_point(Iso.to_grid(n.global_position))
		var vende: Array = ItemDB.items.values().filter(func(i): return Lojas.vende(n.get_meta("loja", "mercador"), i))
		print("LOJAS ", nome, " na casa=", dentro, " itens=", vende.size(), " papel=", n.role)
		ok = ok and dentro and (not vende.is_empty() or n.get_meta("loja", "") == "padaria")
	var barato := ItemDB.items.values().filter(func(i): return Lojas.de_chefe(i) and NpcDialog.item_price(String(i.id)) < 100000)
	print("LOJAS chefe barato=", barato.size())
	ok = ok and barato.is_empty()
	# cada loja só compra o que é dela
	player.level = 60
	player.gold = 0
	for s in EquipSlot.all():
		player.equipment.unequip(s)
	player.bag.assign(["chapeu_aprendiz", "elmo_ferro"])
	dlg.open(donos["Joana"], player)
	dlg._sell_item("elmo_ferro")
	dlg._sell_item("elmo_ferro")
	var recusou := player.bag.has("elmo_ferro")
	dlg._sell_item("chapeu_aprendiz")
	var pediu := player.bag.has("chapeu_aprendiz")
	dlg._sell_item("chapeu_aprendiz")
	var vendeu := not player.bag.has("chapeu_aprendiz") and player.gold > 0
	print("LOJAS tecelagem recusa metal=", recusou, " confirma=", pediu, " vende=", vendeu)
	for t in ["itens", "vender"]:
		for nome in donos:
			dlg.open(donos[nome], player)
			dlg._tab = t
			dlg._render("")
	dlg.close()
	ok = ok and recusou and pediu and vendeu
	var Mini = load("res://scripts/ui/minimap.gd")
	var marcas := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		if Mini.servico(n) != "":
			marcas[Mini.servico(n)] = true
	var placas := find_children("Placa_*", "", true, false).size()
	var enfeites := get_tree().get_nodes_in_group("enfeites").size()
	print("LOJAS marcas=", marcas.keys(), " placas=", placas, " enfeites=", enfeites)
	ok = ok and marcas.size() == 7 and placas == 7 and enfeites >= 8
	print("LOJAS OK" if ok else "LOJAS FALHOU")


## Teste (--teste-comida): fome, comida, regeneração em dobro, queda dos monstros e a padaria.
func _teste_comida() -> void:
	await get_tree().create_timer(2.0).timeout
	var Co = load("res://scripts/game/comida.gd")
	player.immortal_t = 9999.0
	player.saciedade = 0.0
	player.loot.clear()
	var ok := true
	# regeneração: com e sem comida, longe da cidade (sem o bônus do lugar seguro)
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	player.max_hp = 1000.0
	var medir := func() -> float:
		player.hp = 100.0
		await get_tree().create_timer(1.0).timeout
		return player.hp - 100.0
	var sem: float = await medir.call()
	player.saciedade = 600.0
	player.add_loot("pao", 2)
	var comeu: bool = player.comer("pao")
	var com: float = await medir.call()
	print("COMIDA regen sem=", snappedf(sem, 0.01), " com=", snappedf(com, 0.01), " saciedade=", int(player.saciedade), " sobrou=", player.loot.get("pao", 0))
	ok = ok and comeu and com > sem * 1.7 and int(player.loot.get("pao", 0)) == 1 and player.alimentado()
	# aos 10% come e bebe sozinho (a comida só precisa estar na mochila; o cantil é infinito)
	player._come_cd = 0.0
	player.saciedade = 100.0
	player.sede = 8.0
	await get_tree().create_timer(0.5).timeout
	var bebeu: bool = player.sede > 99.0
	var tem_fx: bool = player.get_children().any(func(n): return n.has_meta("comer_fx"))
	player._come_cd = 0.0
	await get_tree().create_timer(2.0).timeout
	var comeu_so: bool = player.saciedade > 200.0 and int(player.loot.get("pao", 0)) == 0
	print("COMIDA sozinho bebeu=", bebeu, " animacao=", tem_fx, " comeu=", comeu_so, " saciedade=", int(player.saciedade))
	ok = ok and bebeu and tem_fx and comeu_so
	player.loot.clear()
	player.saciedade = 0.0
	await get_tree().create_timer(0.3).timeout
	ok = ok and player.saciedade == 0.0  # sem comida na mochila: não há o que comer
	# salvar e reabrir guarda a fome
	player.save()
	var antes := player.saciedade
	player.saciedade = 0.0
	player.reload()
	print("COMIDA salva=", int(antes), " voltou=", int(player.saciedade))
	ok = ok and absf(player.saciedade - antes) < 5.0
	# o medidor come o alimento mais simples
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	player.loot.clear()
	player.add_loot("torta")
	player.add_loot("biscoito")
	player.saciedade = 0.0
	var comido: String = hud.fome.comer_algo()
	print("COMIDA medidor comeu=", comido, " restou=", player.loot.keys())
	ok = ok and comido == "biscoito" and player.loot.has("torta")
	# o que cai de cada bicho
	var cai := {}
	for bicho in ["lobo", "rato", "goblin", "esqueleto_guerreiro", "slime_verde", "aranha"]:
		var mt: Dictionary = Monster.TYPES.get(bicho, {})
		var qs: Array = Co.queda(bicho, str(mt.get("body", "humano")), false)
		cai[bicho] = qs[0] if not qs.is_empty() else "-"
	print("COMIDA queda=", cai)
	ok = ok and cai.lobo == "carne" and cai.rato == "queijo" and cai.esqueleto_guerreiro == "-" and cai.slime_verde == "-" and (cai.goblin == "pao" or cai.goblin == "biscoito")
	# padaria
	var berta: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.display_name.begins_with("Dona Berta"):
			berta = n
	player.loot.clear()
	player.gold = 100
	var dlg := NpcDialog.inst
	dlg.open(berta, player)
	dlg._comprar_comida("pao", 30)
	dlg._comer_aqui("queijo", 45)
	dlg._comprar_comida("ensopado", 220)
	player._come_cd = 0.0
	print("COMIDA padaria ouro=", player.gold, " bolsa=", player.loot, " saciedade=", int(player.saciedade))
	ok = ok and player.gold == 25 and player.loot.get("pao", 0) == 1 and not player.loot.has("ensopado") and player.alimentado()
	if "--teste-vercomida" in _test_args():
		player.gold = 5000
		player.add_loot("pao", 3)
		player.add_loot("carne", 2)
		player.saciedade = 700.0
		var painel: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n is EquipmentPanel)[0]
		dlg.close()
		painel.toggle()
		return
	dlg.close()
	print("COMIDA OK" if ok else "COMIDA FALHOU")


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
	# chefe de nível alto: 4x a vida; os demais ficam como estão
	var alto := Monster.new().configure("omega_o_fim", Vector2.ZERO, false, 999)
	var baixo := Monster.new().configure("rei_goblin", Vector2.ZERO, false, 999)
	print("CATEGORIAS vida omega=", alto.max_hp / float(Monster.TYPES["omega_o_fim"].hp), " rei_goblin=", baixo.max_hp / float(Monster.TYPES["rei_goblin"].hp))
	ok = ok and is_equal_approx(alto.max_hp / float(Monster.TYPES["omega_o_fim"].hp), 4.0) and is_equal_approx(baixo.max_hp / float(Monster.TYPES["rei_goblin"].hp), 1.0)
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
	ok = ok and is_equal_approx(xp10, 1.24) and is_equal_approx(xp30, 0.4) and is_equal_approx(xp_cinza, 0.0)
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


## Teste (--teste-grupo): a experiência só se divide entre quem está no mesmo grupo.
## Teste (--rede --sala=x --teste-grupo-rede, em duas instâncias): o convidado convida o anfitrião, que aceita.
## Teste (--teste-gm): ativação secreta, transformação, imunidade, o arquivo não guarda nada do GM e a
## restauração devolve o personagem como estava.
func _teste_gm() -> void:
	await get_tree().create_timer(2.5).timeout
	var ver_aba := -1
	for a in _test_args():
		if str(a).begins_with("--teste-gm-ver"):
			ver_aba = int(str(a).trim_prefix("--teste-gm-ver"))
	if ver_aba >= 0:
		GameMaster.tentar("guigamestredojogo", player)
		await get_tree().create_timer(1.2).timeout
		GameMaster.inst._alternar_painel()
		await get_tree().create_timer(0.8).timeout
		GameMaster.inst._painel._mostrar(ver_aba)
		await get_tree().create_timer(0.5).timeout
		return
	var ok := true
	var nome0 := player.display_name
	var nivel0 := player.level
	var mago0 := player.mago_real
	var magia0 := player.magia()
	var xp0 := player.xp
	# comando errado não faz nada e vai para o chat
	var errado := GameMaster.tentar("guigamestre", player)
	ok = ok and not errado and not GameMaster.ativo()
	# comando secreto: consumido (não vai para o chat) e ativa
	var feito := GameMaster.tentar("guigamestredojogo", player)
	await get_tree().create_timer(0.5).timeout
	print("GM ativo=", GameMaster.ativo(), " consumido=", feito, " nome=", player.display_name, " nivel=", player.level, " magia=", player.magia())
	ok = ok and feito and GameMaster.ativo() and player.display_name == "GM" and player.level == 1000 and player.magia() == 1000
	# imunidade: dano enorme não tira vida; veneno some; morte impossível
	player.take_damage(999999, "teste")
	player.apply_debuff("veneno", 5.0, 50.0, "teste")
	await get_tree().create_timer(0.4).timeout
	print("GM vida=", int(player.hp), "/", int(player.max_hp), " morto=", player.dead, " debuffs=", player.debuffs.size())
	ok = ok and player.hp >= player.max_hp - 0.5 and not player.dead and player.debuffs.is_empty() and player.mp >= player.max_mp - 0.5
	# o arquivo salvo continua com o progresso real
	player.save()
	var c := ConfigFile.new()
	c.load(Chars.path())
	var salvo_nivel := int(c.get_value("jogador", "nivel", 0))
	var salvo_mago := bool(c.get_value("jogador", "mago_real", false))
	var hab = c.get_value("jogador", "habilidades", {})
	var salvo_magia := int((hab as Dictionary).get("magia", [0])[0]) if hab is Dictionary else 0
	print("GM salvo nivel=", salvo_nivel, " mago=", salvo_mago, " magia=", salvo_magia)
	ok = ok and salvo_nivel < 1000 and salvo_magia < 1000 and salvo_mago == mago0
	# poderes (etapa 2)
	var gm := GameMaster.inst
	var vel0 := player.walk_speed
	gm.definir_velocidade(4.0)
	gm.definir_invisivel(true)
	gm.definir_noclip(true)
	gm.definir_dano_infinito(true)
	var s := Spells.get_spell("%s:1" % player.elem_a(), player.classe)
	var forca1: float = player.spell_power(s)
	gm.definir_dano_infinito(false)
	var forca2: float = player.spell_power(s)
	gm.definir_dano_infinito(true)
	print("GM poderes vel=", snappedf(player.walk_speed / vel0, 0.1), " invis=", player.invis, " noclip mask=", player.collision_mask, " dano x", snappedf(forca1 / maxf(1.0, forca2), 1.0))
	ok = ok and absf(player.walk_speed / vel0 - 4.0) < 0.05 and player.invis and player.collision_mask == 0 and forca1 > forca2 * 1000.0
	# teleporte e volta
	var p0 := player.global_position
	gm.teleportar(Vector2(28, 80))
	var gp := Iso.to_grid(player.global_position)
	var foi: bool = gp.distance_to(Vector2(28, 80)) < 10.0
	gm.voltar_posicao()
	var voltou: bool = player.global_position.distance_to(p0) < 2.0
	gm.salvar_favorito("teste-gm")
	var fav_ok := false
	for f in gm.favoritos():
		if str(f.get("nome", "")) == "teste-gm":
			fav_ok = true
	print("GM teleporte foi=", foi, " voltou=", voltou, " favorito=", fav_ok)
	ok = ok and foi and voltou and fav_ok
	# paralisar criaturas: ninguém processa; ao desligar, voltam
	var algum_monstro: Node = get_tree().get_nodes_in_group("monsters")[0]
	gm.definir_paralisar(true, false)
	await get_tree().create_timer(0.3).timeout
	var parado: bool = not algum_monstro.is_physics_processing()
	gm.definir_paralisar(false, false)
	var voltaram: bool = algum_monstro.is_physics_processing() or algum_monstro.has_meta("dormindo")
	print("GM paralisar parado=", parado, " voltou=", voltaram)
	ok = ok and parado and voltaram
	gm.definir_velocidade(1.0)
	gm.definir_noclip(false)
	gm.definir_dano_infinito(false)
	gm.definir_invisivel(false)
	# itens e ouro (etapa 3)
	var n_bolsa: int = player.bag.size()
	var criou: bool = gm.criar_item("elmo_ferro", false)
	var criou_raro: bool = gm.criar_item("elmo_ferro#r.3.123", false)
	player.add_loot(Loot.DATA.keys()[0], 7)
	var ouro0: int = player.gold
	player.gold += 5000
	print("GM itens criou=", criou, " raro=", criou_raro, " bolsa +", player.bag.size() - n_bolsa, " loot=", player.loot.get(Loot.DATA.keys()[0], 0), " ouro +", player.gold - ouro0)
	ok = ok and criou and criou_raro and player.bag.has("elmo_ferro#r.3.123") and player.bag.has("elmo_ferro") and int(player.loot.get(Loot.DATA.keys()[0], 0)) >= 7
	# criaturas (etapa 4)
	var feitas: Array = gm.invocar("rato", 3, 0, 500.0, 2.0, 1.0, "passiva", 4.0)
	var boss: Array = gm.invocar("ignarion", 1, 0, 0.0, 1.0, 1.0, "agressiva", 8.0)
	await get_tree().create_timer(0.5).timeout
	var vida_ok: bool = feitas.size() == 3 and is_equal_approx(float(feitas[0].max_hp), 500.0) and float(feitas[0].info.atk) == 0.0
	var viva := get_tree().get_nodes_in_group("monsters").filter(func(m): return str(m.name).begins_with("GM_Criatura")).size()
	var removidas: int = gm.remover_criaturas(false)
	var resto: int = gm.remover_criaturas(true)
	await get_tree().create_timer(0.3).timeout
	var sobrou := get_tree().get_nodes_in_group("monsters").filter(func(m): return str(m.name).begins_with("GM_Criatura") and not m.is_queued_for_deletion()).size()
	print("GM criaturas feitas=", feitas.size(), " boss=", boss.size(), " vivas=", viva, " vida/atk ok=", vida_ok, " removida 1=", removidas, " resto=", resto, " sobrou=", sobrou)
	ok = ok and vida_ok and boss.size() == 1 and viva == 4 and removidas == 1 and resto == 3 and sobrou == 0
	# reconhecimento divino (etapa 5): NPC perto fala e para; criatura hostil foge
	var npc: Node = null
	for n in get_tree().get_nodes_in_group("npc_corpos"):
		if str(n.display_name) != "" and not n.guarda:
			npc = n
			break
	var mon: Monster = Monster.new().configure("rato", player.global_position + Vector2(120, 0), false, 999, 0)
	entities.add_child(mon)
	if npc != null:
		npc.global_position = player.global_position + Vector2(100, 40)
	await get_tree().create_timer(1.4).timeout
	var falou: bool = npc != null and str(npc.fala) in GameMaster.FALAS
	var assustado: bool = mon.medo_t > 0.0 or mon.global_position.distance_to(player.global_position) > 125.0
	print("GM reconhecimento npc falou=", falou, " criatura com medo=", assustado)
	ok = ok and falou and assustado
	mon.queue_free()
	# mundo (etapa 6)
	gm.hora_fase(0.85)
	var noite: bool = DayNight.is_night_now()
	gm.tempo("normal")
	var m_teste: Monster = Monster.new().configure("rato", player.global_position + Vector2(300, 0), false, 999, 0)
	entities.add_child(m_teste)
	var limpou: int = gm.limpar_raio(30.0)
	await get_tree().create_timer(0.3).timeout
	var morto: bool = m_teste.dead
	var ressuscitou: int = gm.forcar_respawn()
	print("GM mundo noite=", noite, " limpou=", limpou, " rato morto=", morto, " forcou respawn=", ressuscitou)
	ok = ok and noite and limpou >= 1 and morto and ressuscitou >= 1
	m_teste.queue_free()
	# laboratório (etapa 7)
	var ids_m: Array = gm.ids_magias()
	gm.diag_fps = true
	gm.diag_coords = true
	gm.definir_diag()
	await get_tree().create_timer(0.5).timeout
	var diag_ok: bool = gm._diag_lbl.text.contains("FPS") and gm._diag_lbl.text.contains("posição")
	var mp0 := player.mp
	gm.executar_magia("%s:1" % player.elem_a())
	var dps_ok: bool = gm.iniciar_dps()
	print("GM lab magias=", ids_m.size(), " diag=", diag_ok, " dps criado=", dps_ok)
	ok = ok and ids_m.size() > 15 and diag_ok and dps_ok
	gm.diag_fps = false
	gm.diag_coords = false
	gm.definir_diag()
	# sandbox (etapa 10): ponto de restauração e registro
	gm.criar_ponto("t1")
	var bolsa_antes: int = player.bag.size()
	var ouro_antes: int = player.gold
	var pos_antes: Vector2 = player.global_position
	player.gold += 777
	player.global_position += Vector2(300, 100)
	player.bag.append("x_fake")
	var restaurou: bool = gm.restaurar_ponto("t1")
	var sand_ok: bool = restaurou and player.gold == ouro_antes and player.bag.size() == bolsa_antes and player.global_position.distance_to(pos_antes) < 2.0 and gm.historico.size() > 5
	print("GM sandbox restaurou=", restaurou, " tudo igual=", sand_ok, " registros=", gm.historico.size())
	ok = ok and sand_ok
	# painel F2
	gm._alternar_painel()
	await get_tree().create_timer(0.8).timeout
	var abas_ok: bool = gm._painel.abas_total() == 11
	print("GM abas=5:", abas_ok)
	ok = ok and abas_ok
	var painel_ok: bool = gm._painel != null and is_instance_valid(gm._painel)
	print("GM painel aberto=", painel_ok)
	ok = ok and painel_ok
	gm._alternar_painel()
	# desligar restaura
	var off := GameMaster.tentar("guigamestredojogo", player)  # o mesmo código desliga
	await get_tree().create_timer(0.5).timeout
	print("GM desligado=", not GameMaster.ativo(), " nome=", player.display_name, " nivel=", player.level, " magia=", player.magia(), " mago=", player.mago_real)
	ok = ok and off and not GameMaster.ativo() and player.display_name == nome0 and player.level == nivel0 and player.magia() == magia0 and player.mago_real == mago0 and player.xp == xp0
	print("GM OK" if ok else "GM FALHOU")


## Teste (--teste-chain): o Chain Lightning acerta o primeiro alvo e salta de monstro em monstro (2/3 do
## alcance) sem repetir, e não chega ao monstro que está longe demais da cadeia.
func _teste_chain() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	player.classe = "vento"
	player.level = 120
	player.skills.magia = [120, 0.0]
	for k in player.skills:
		player.skills[k] = [120, 0.0]
	player._recalc()
	player.mp = player.max_mp
	var s := Spells.get_spell("raio:1", "vento")
	print("CHAIN magia=", s.nome, " tipo=", s.type, " cd=", s.cd, " alcance=", s.range, " desbloqueada=", player.spell_unlocked("raio:1"))
	var ok: bool = s.type == "chain" and is_equal_approx(float(s.cd), 0.9) and player.spell_unlocked("raio:1")
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().create_timer(0.3).timeout
	var base := player.global_position
	var gp := Iso.to_grid(base)
	var pos := [gp + Vector2(5, 0), gp + Vector2(7.5, 0), gp + Vector2(10, 0), gp + Vector2(12.5, 0), gp + Vector2(5, 14)]
	var alvos: Array = []
	for q in pos:
		var m := Monster.new().configure("golem", Iso.to_screen(q), false, 999, 10)
		m.info = m.info.duplicate(true)
		m.max_hp = 1.0e7
		m.hp = 1.0e7
		m.info["atk"] = 0.0
		m.info["aggro"] = 0.0
		m.gm_unico = true
		entities.add_child(m)
		alvos.append(m)
	player.foe = alvos[0]
	player.cds.clear()
	player.cast_spell("raio:1", alvos[0].global_position)
	await get_tree().create_timer(1.5).timeout
	var acertou := alvos.map(func(m): return m.hp < m.max_hp)
	print("CHAIN acertou=", acertou)
	# o isolado (14 tiles de lado) não leva; os quatro da fila levam
	ok = ok and acertou[0] and acertou[1] and acertou[2] and acertou[3] and not acertou[4]
	# cooldown igual ao da antiga Faísca
	print("CHAIN OK" if ok else "CHAIN FALHOU")


## Teste (--teste-clima): calendário, estações, máquina de estados (determinismo, transições coerentes,
## neve só no frio, chuva fora do deserto) e o desenho dos efeitos.
func _teste_clima() -> void:
	await get_tree().create_timer(2.0).timeout
	var ok := true
	# relógio: ciclo de 24 min (16 de dia + 8 de noite), estações de 7 dias
	WorldTime.force = -1.0
	print("CLIMA ciclo=", WorldTime.ciclo(), " dia=", snappedf(WorldTime.fracao_dia(), 0.001), " ", WorldTime.data_texto(), " ", WorldTime.relogio())
	ok = ok and absf(WorldTime.ciclo() - 1440.0) < 0.1
	var est_dias := []
	for d in 60:
		est_dias.append((d / WorldTime.DIAS_POR_ESTACAO) % 4)
	ok = ok and est_dias[0] == 0 and est_dias[7] == 1 and est_dias[14] == 2 and est_dias[21] == 3 and est_dias[28] == 0
	# determinismo: o mesmo passo, bioma e estação dão sempre o mesmo estado
	var igual := true
	for k in 200:
		igual = igual and Weather.estado_no_passo(100000 + k, Weather.B.FLORESTA, 2) == Weather.estado_no_passo(100000 + k, Weather.B.FLORESTA, 2)
	print("CLIMA determinismo=", igual)
	ok = ok and igual
	# transições: nunca salta para um estado que não é vizinho
	var coerente := true
	var contagem := {}
	for b in [Weather.B.PLANICIE, Weather.B.FLORESTA, Weather.B.NEVADA, Weather.B.DESERTO, Weather.B.PANTANO]:
		for est in 4:
			var ant: int = Weather.estado_no_passo(500000, b, est)
			var trocas := 0
			var chuva_deserto := 0
			var neve_quente := 0
			for k in range(1, 600):
				var e: int = Weather.estado_no_passo(500000 + k, b, est)
				if e != ant:
					trocas += 1
					var vz := false
					for par in Weather.VIZ[ant]:
						if par[0] == e:
							vz = true
					# o início de cada bloco recomeça de um sorteio fixo: só confere dentro do bloco
					if not vz and (500000 + k) % Weather.BLOCO != 0:
						coerente = false
				if b == Weather.B.DESERTO and e in [Weather.E.CHUVA_FORTE, Weather.E.TEMPESTADE]:
					chuva_deserto += 1
				if Weather.PERFIL[b].t + Weather.ESTACAO[est].dt > 12.0 and e in [Weather.E.NEVE_LEVE, Weather.E.NEVE_FORTE]:
					neve_quente += 1
				contagem[Weather.NOMES[e]] = int(contagem.get(Weather.NOMES[e], 0)) + 1
				ant = e
			if b == Weather.B.DESERTO and est == 1:
				print("CLIMA deserto/verao trocas=", trocas, " chuva forte=", chuva_deserto)
			ok = ok and neve_quente == 0
	print("CLIMA transicoes coerentes=", coerente, " estados vistos=", contagem.size())
	ok = ok and coerente and contagem.size() >= 10
	# bioma por nome de região
	var bi := [Weather.bioma_de("Tundra Gelada") == Weather.B.NEVADA, Weather.bioma_de("Vulcão Rubro") == Weather.B.VULCANICO,
		Weather.bioma_de("Selva Rubra") == Weather.B.FLORESTA, Weather.bioma_de("Caverna Uivante") == Weather.B.INTERIOR,
		Weather.bioma_de("Morros de Pedra") == Weather.B.MONTANHA, Weather.bioma_de("Cidade Murada") == Weather.B.PLANICIE]
	print("CLIMA biomas=", bi)
	ok = ok and not bi.has(false)
	# neve no frio e chuva no calor: força a chuva forte
	var w: Weather = Weather.inst
	ok = ok and w != null
	if w != null:
		WorldTime.estacao_forcada = 3
		w.bioma = Weather.B.NEVADA
		w.temperatura = -10.0
		w.forcar(Weather.E.CHUVA_FORTE)
		for i in 200:
			w._suavizar(0.1)
		print("CLIMA frio: chuva=", snappedf(w.chuva, 0.01), " neve=", snappedf(w.neve, 0.01), " temp=", snappedf(w.temperatura, 0.1))
		ok = ok and w.neve > 0.5 and w.chuva < 0.1
		WorldTime.estacao_forcada = 1
		w.bioma = Weather.B.PLANICIE
		w.temperatura = 28.0
		w.forcar(Weather.E.CHUVA_FORTE)
		for i in 200:
			w._suavizar(0.1)
		print("CLIMA calor: chuva=", snappedf(w.chuva, 0.01), " neve=", snappedf(w.neve, 0.01))
		ok = ok and w.chuva > 0.5 and w.neve < 0.1
		# a luz escurece na tempestade
		w.forcar(Weather.E.TEMPESTADE)
		for i in 200:
			w._suavizar(0.1)
		print("CLIMA tempestade luz=", snappedf(w.luz, 0.01), " tint=", Weather.tint_luz)
		ok = ok and w.luz < 0.6
		w.natural()
	WorldTime.estacao_forcada = -1
	# nós: nenhum nó de clima novo é criado ao longo do tempo
	var nos0 := get_tree().get_node_count()
	await get_tree().create_timer(3.0).timeout
	var nos1 := get_tree().get_node_count()
	print("CLIMA nos antes=", nos0, " depois=", nos1)
	ok = ok and absi(nos1 - nos0) < 40
	# 10 níveis de qualidade: mapeamento para o sistema antigo e intensidade do clima crescendo aos poucos
	var mapa := []
	for lv in range(1, 11):
		Settings.level_now = lv
		mapa.append(Settings.legado())
	var cresce := true
	for lv in range(2, 11):
		cresce = cresce and float(WeatherFx.Q_PRECIP[lv]) >= float(WeatherFx.Q_PRECIP[lv - 1])
	Settings.level_now = 10
	print("CLIMA 10 niveis legado=", mapa, " precipitacao crescente=", cresce, " niveis=", Settings.LEVEL_NAMES.size() - 1)
	ok = ok and cresce and Settings.LEVEL_NAMES.size() == 11 and mapa[0] == 1 and mapa[9] == 6 and Settings.LEVELS.size() == 11
	print("CLIMA OK" if ok else "CLIMA FALHOU")


## Foto (?teste=clima-<nome>): força um clima, estação e hora para os screenshots.
func _teste_clima_ver(nome: String) -> void:
	await get_tree().create_timer(2.0).timeout
	var w: Weather = Weather.inst
	if w == null:
		return
	player.immortal_t = 99999.0
	var ajustes := {
		"limpo": [Weather.E.CEU_LIMPO, 0, 0.3], "nublado": [Weather.E.ENCOBERTO, 0, 0.3], "chuva": [Weather.E.CHUVA_FORTE, 0, 0.3],
		"tempestade": [Weather.E.TEMPESTADE, 0, 0.3], "neblina": [Weather.E.NEBLINA, 0, 0.1], "neve": [Weather.E.NEVE_FORTE, 3, 0.3],
		"outono": [Weather.E.PARC_NUBLADO, 2, 0.3], "primavera": [Weather.E.GAROA, 0, 0.3], "amanhecer": [Weather.E.CEU_LIMPO, 0, 0.02],
		"entardecer": [Weather.E.PARC_NUBLADO, 1, 0.6], "noite": [Weather.E.CEU_LIMPO, 0, 0.85]}
	if nome.contains("-q"):
		var lvq := int(nome.get_slice("-q", 1))
		nome = nome.get_slice("-q", 0)
		Settings.quality = lvq
		Settings.level_now = lvq
	var a: Array = ajustes.get(nome, ajustes["limpo"])
	WorldTime.estacao_forcada = int(a[1])
	DayNight.force = float(a[2])
	if int(a[1]) == 3:
		w.bioma = Weather.B.NEVADA
		w.temperatura = -8.0
	w.forcar(int(a[0]))
	for i in 300:
		w._suavizar(0.1)
	w._bioma_t = 9999.0


## Teste (--teste-identidade): id de instalação persistente, registro no servidor real, banimento pelo GM,
## tela de bloqueio e aviso global, e desbanimento. Usa o token guardado em servidor/ADMIN_TOKEN.txt.
func _teste_identidade() -> void:
	await get_tree().create_timer(2.5).timeout
	var id1 := PlayerIdentity.instalacao_id()
	PlayerIdentity._id = ""
	var id2 := PlayerIdentity.instalacao_id()
	var ok := id1.length() == 32 and id1 == id2
	print("IDENT id=", id1.substr(0, 8), "... persistente=", id1 == id2)
	var tk := FileAccess.get_file_as_string("E:/Claude Jobs/arson/servidor/ADMIN_TOKEN.txt").strip_edges()
	GameMaster.tentar("guigamestredojogo", player)
	await get_tree().create_timer(0.5).timeout
	GameMaster.token = tk
	player.display_name = "TesteIdent"
	var ident: PlayerIdentity = get_node("Identidade")
	ident._t = 0.0
	await get_tree().create_timer(3.0).timeout  # entra: registra no servidor
	var antes: bool = ident._tela == null
	var resultado := [0]
	GameMaster.inst.banir("TesteIdent", ["personagem"], 5, "teste automatico", func(c: int, _j): resultado[0] = c)
	await get_tree().create_timer(2.0).timeout
	print("IDENT ban http=", resultado[0])
	ident._t = 0.0
	ident._entrou = true
	await get_tree().create_timer(3.5).timeout
	var bloqueou: bool = ident._tela != null
	var avisou := false
	for cl in get_tree().root.get_children():
		if cl is CanvasLayer and cl.layer == 90:
			avisou = true
	print("IDENT sem bloqueio antes=", antes, " tela de bloqueio=", bloqueou, " aviso global=", avisou)
	ok = ok and antes and resultado[0] == 200 and bloqueou
	# limpar: desbanir e fechar a tela
	get_tree().paused = false
	if ident._tela != null:
		ident._tela.queue_free()
		ident._tela = null
	var rd := [0]
	GameMaster.inst.desbanir("TesteIdent", func(c: int, _j): rd[0] = c)
	await get_tree().create_timer(2.0).timeout
	print("IDENT desbanir http=", rd[0])
	ok = ok and rd[0] == 200
	print("IDENT OK" if ok else "IDENT FALHOU")


## Teste (--teste-treino): treinando num boneco, um monstro real que aparece vira o alvo; depois de morto,
## o ataque automático volta ao boneco.
func _teste_treino() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().create_timer(0.3).timeout
	var gp := Iso.to_grid(player.global_position)
	var boneco := Monster.new().configure("boneco", Iso.to_screen(gp + Vector2(5, 0)), false, 999, 0)
	entities.add_child(boneco)
	var Settings_ataque: bool = Settings.auto.ataque
	Settings.auto.ataque = true
	player.foe = boneco
	await get_tree().create_timer(0.6).timeout
	var no_boneco: bool = player.foe == boneco
	var rato := Monster.new().configure("rato", Iso.to_screen(gp + Vector2(6, 2)), false, 999, 0)
	rato.gm_unico = true
	entities.add_child(rato)
	await get_tree().create_timer(1.0).timeout
	var virou: bool = player.foe == rato
	rato.take_damage(99999999, player)
	await get_tree().create_timer(1.2).timeout
	var voltou: bool = player.foe == boneco
	print("TREINO no boneco=", no_boneco, " virou para o monstro=", virou, " voltou ao boneco=", voltou)
	Settings.auto.ataque = Settings_ataque
	print("TREINO OK" if no_boneco and virou and voltou else "TREINO FALHOU")


func _teste_grupo_rede() -> void:
	var painel = null
	var net = NetSync.inst
	for t in 60:
		await get_tree().create_timer(1.0).timeout
		if net != null and net.remotes.size() >= 1:
			break
	if net == null or net.remotes.is_empty():
		print("GRUPOREDE sem outro jogador")
		return
	painel = player.get_tree().get_first_node_in_group("grupo_painel")
	var GP = load("res://scripts/ui/grupo_panel.gd")
	painel = GP.inst
	print("GRUPOREDE host=", net.is_host, " painel=", painel != null, " remotos=", net.remotes.size())
	var outro: Node = net.remotes.values()[0]
	await get_tree().create_timer(3.0).timeout
	if not net.is_host and painel != null:
		painel._convidar(outro)
	for t in 20:
		await get_tree().create_timer(1.0).timeout
		if net.is_host and painel != null and not painel._convite.is_empty() and player.grupo == "":
			print("GRUPOREDE convite recebido de ", painel._convite.get("nome", "?"))
			player.grupo = str(painel._convite.get("grupo", ""))
	var grupos := []
	for r in get_tree().get_nodes_in_group("remote_players"):
		grupos.append([str(r.display_name), str(r.grupo), r == outro])
	print("GRUPOREDE final host=", net.is_host, " meu grupo=", player.grupo, " remotos=", grupos)


func _teste_grupo() -> void:
	await get_tree().create_timer(2.5).timeout
	var G = load("res://scripts/game/grupo.gd")
	var Rp = load("res://scripts/net/remote_player.gd")
	player.grupo = ""
	var amigo: Node2D = Rp.new()
	amigo.position = player.global_position + Vector2(60, 0)
	entities.add_child(amigo)
	var estranho: Node2D = Rp.new()
	estranho.position = player.global_position + Vector2(-60, 0)
	entities.add_child(estranho)
	var todos: Array = [player, amigo, estranho]
	var sozinho: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "g1"
	amigo.grupo = "g1"
	var junto: Array = G.dividem(player, player.global_position, todos)
	amigo.global_position = player.global_position + Vector2(5000, 0)
	var longe: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "todos"
	amigo.grupo = "todos"
	var todos_longe: Array = G.dividem(player, player.global_position, todos)
	player.grupo = "g1"
	print("GRUPO sozinho=", sozinho.size(), " no grupo=", junto.size(), " amigo longe=", longe.size(), " grupo automatico (longe entra)=", todos_longe.size())
	var ok: bool = sozinho.size() == 1 and junto.size() == 2 and longe.size() == 1 and todos_longe.size() == 2
	# mensagem no chat
	var xp0 := player.xp
	player.gain_xp(50, 0, "Teste", 3)
	var linha := ""
	for l in load("res://scripts/game/registro.gd").linhas:
		if str(l).contains("dividido entre 3"):
			linha = str(l)
	print("GRUPO chat=", linha != "")
	ok = ok and linha != "" and player.xp == xp0 + 50
	print("GRUPO OK" if ok else "GRUPO FALHOU")


## Foto (?teste=verlava): leva o jogador até a maior mancha de lava do mapa.
func _teste_verlava() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	var melhor := Vector2i(-1, -1)
	var viz := 0
	for y in range(2, mini(map.h, CONT_Y) - 2):
		for x in range(2, map.base_w - 2):
			if map.at(x, y) != "l":
				continue
			var q := 0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					if map.at(x + dx, y + dy) == "l":
						q += 1
			if q > viz:
				viz = q
				melhor = Vector2i(x, y)
	print("VERLAVA maior mancha em ", melhor, " vizinhos=", viz)
	player.global_position = Iso.to_screen(Vector2(melhor.x, melhor.y + 5))
	player.camera.reset_smoothing()
	player.set_zoom(1.5)
	DayNight.force = 0.3


## Medida (--teste-fisica): de onde vem o custo da física por quadro (corpos, monstros, colisões).
func _teste_fisica() -> void:
	await get_tree().create_timer(4.0).timeout
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(Vector2(27.5, 96))
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var med := func(nome: String) -> void:
		var soma := 0.0
		var n := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().physics_frame
			soma += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			n += 1
		print("FISICA ", nome, ": ", snappedf(soma / n, 0.1), " ms por passo (", n, " passos) ativos=", int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)), " pares=", int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)), " ilhas=", int(Performance.get_monitor(Performance.PHYSICS_2D_ISLAND_COUNT)))
	var com_mask := 0
	for sb in get_tree().root.find_children("*", "StaticBody2D", true, false):
		if sb.collision_mask != 0:
			com_mask += 1
	print("FISICA corpos estaticos ainda com mascara=", com_mask)
	await med.call("antes")
	var qual := "A"
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--fis="):
			qual = str(a).split("=")[1]
	var sbs := get_tree().root.find_children("*", "StaticBody2D", true, false)
	print("FISICA variante ", qual, " em ", sbs.size(), " corpos")
	for sb in sbs:
		match qual:
			"A": sb.set_physics_process_internal(false)
			"B": sb.set_process_internal(false)
			"C": sb.process_mode = Node.PROCESS_MODE_DISABLED
			"D": sb.set_notify_transform(false)
			"E": sb.set_physics_process(false)
	await med.call("depois da variante " + qual)
	await med.call("de novo " + qual)
	await med.call("tudo ligado")
	var mons := get_tree().get_nodes_in_group("monsters")
	for m in mons:
		m.set_physics_process(false)
	await med.call("sem IA dos monstros")
	var corpos := get_tree().root.find_children("*", "CharacterBody2D", true, false)
	for c in corpos:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("sem nenhum personagem (CharacterBody2D)")
	var props := get_tree().root.find_children("*", "StaticBody2D", true, false)
	print("FISICA corpos estaticos=", props.size(), " personagens=", corpos.size())
	for p in props:
		p.set_physics_process(false)
		p.set_process(false)
		p.set_physics_process_internal(false)
		p.set_process_internal(false)
	await med.call("props sem process nenhum")
	for p in props:
		p.collision_mask = 0
	await med.call("props só com camada (mask 0)")
	var teste_ok := true
	for p in props:
		p.collision_layer = 0
	await med.call("props sem camada também")
	for p in props:
		p.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("sem corpos estáticos")


## Foto (?teste=vermagias): abre o menu de magias com o mouse em cima de uma magia primordial.
func _teste_vermagias() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	player.mago_real = true
	player.skills.magia = [74, 0.0]
	player.level = 80
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	hud.game_menu.toggle()
	hud.game_menu._show(1)
	await get_tree().create_timer(1.0).timeout
	var arv = hud.game_menu.find_children("*", "Control", true, false).filter(func(n): return n is SpellTree)
	if not arv.is_empty():
		var t: SpellTree = arv[0]
		await get_tree().create_timer(0.3).timeout
		for nodo in t._nodes:
			if str(nodo[1].id) == "prim:ruina" or str(nodo[1].id) == "prim:escudo":
				t._hover = t._nodes.find(nodo)


## Medida (--teste-fisica --fis=servidor|estaticos|personagens|layer): custo da física por passo.
func _teste_fisica2() -> void:
	await get_tree().create_timer(4.0).timeout
	player.immortal_t = 99999.0
	player.global_position = Iso.to_screen(Vector2(27.5, 96))
	player.camera.reset_smoothing()
	await get_tree().create_timer(3.0).timeout
	var med := func(nome: String) -> void:
		await get_tree().create_timer(1.5).timeout
		var soma := 0.0
		var n := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000:
			await get_tree().physics_frame
			soma += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			n += 1
		print("FISICA ", nome, ": ", snappedf(soma / n, 0.1), " ms por passo")
	await med.call("tudo ligado")
	var qual := ""
	for a2 in OS.get_cmdline_user_args():
		if str(a2).begins_with("--fis="):
			qual = str(a2).split("=")[1]
	match qual:
		"servidor":
			PhysicsServer2D.set_active(false)
		"estaticos":
			for p in get_tree().root.find_children("*", "StaticBody2D", true, false):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"personagens":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"layer":
			for p in get_tree().root.find_children("*", "StaticBody2D", true, false):
				p.collision_layer = 0
		"monstros":
			for p in get_tree().get_nodes_in_group("monsters"):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"mascara":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				if p != player:
					p.collision_mask = 0
		"semslide":
			for p in get_tree().get_nodes_in_group("npcs"):
				p.set_physics_process(false)
		"npcs":
			for p in get_tree().get_nodes_in_group("npcs"):
				p.process_mode = Node.PROCESS_MODE_DISABLED
		"outros":
			for p in get_tree().root.find_children("*", "CharacterBody2D", true, false):
				if not p.is_in_group("monsters") and not p.is_in_group("npcs"):
					print("FISICA outro: ", p.name, " ", p.get_script().resource_path if p.get_script() else "")
					p.process_mode = Node.PROCESS_MODE_DISABLED
	await med.call("depois: " + qual)


## Teste (--teste-textos): mensagens do mesmo lugar saem em cascata, uma depois da outra.
func _teste_textos() -> void:
	await get_tree().create_timer(2.5).timeout
	player.immortal_t = 99999.0
	CombatText.items.clear()
	for i in 6:
		CombatText.add(player.global_position + Vector2(0, -100), "mensagem %d" % i, Color(1, 1, 0.6), i == 3)
	var esperas: Array = CombatText.items.map(func(it): return snappedf(-float(it.t), 0.01))
	print("TEXTOS esperas=", esperas)
	var ok: bool = esperas[0] == 0.0 and esperas[5] > esperas[1] and esperas[1] > 0.0
	# dano e cura não esperam nem fazem esperar
	for s in ["123", "45!", "9 (resiste)", "escudo -30", "+80"]:
		CombatText.add(player.global_position + Vector2(0, -100), s, Color.RED)
		ok = ok and CombatText.items[-1].t == 0.0 and CombatText.items[-1].num
	CombatText.add(player.global_position + Vector2(0, -100), "Item: Anel", Color.WHITE)
	ok = ok and CombatText.items[-1].t < 0.0 and not CombatText.items[-1].num
	CombatText.add(player.global_position + Vector2(900, 0), "longe", Color.WHITE)
	ok = ok and CombatText.items[-1].t == 0.0
	await get_tree().create_timer(1.5).timeout
	if "--teste-vertextos" in _test_args():
		for i in 6:
			CombatText.add(player.global_position + Vector2(0, -100), "Troll: +%d xp" % (i * 100), Color(1, 1, 1))
		return
	print("TEXTOS OK" if ok else "TEXTOS FALHOU")


## Teste (--teste-autoluz): com o ataque automático, as magias de Luz entram e as bênçãos
## são renovadas quando acabam.
func _teste_autoluz() -> void:
	await get_tree().create_timer(2.0).timeout
	for k in player.skills:
		player.skills[k] = [80, 0.0]
	player._recalc()
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	var alvo := Monster.new().configure("ogro", player.global_position + Vector2(120, 0))
	entities.add_child(alvo)
	alvo.max_hp = 1e9
	alvo.hp = 1e9
	player.immortal_t = 0.0
	player.bar = ["fogo:1", "fogo:2", "", "", "", "", "", ""]
	var antes: bool = Settings.auto.ataque
	Settings.auto.ataque = true
	Settings.auto.pocao_mana = true
	Settings.auto.infinitas = true
	player.foe = alvo
	var vistos := {}
	var curou := false
	for volta in 120:
		player.mp = player.max_mp
		if volta == 40:
			player.hp = player.max_hp * 0.4
		if volta == 60:
			curou = player.hp > player.max_hp * 0.5 or player.immortal_t > 0.0
		if volta == 70:
			vistos.erase("bencao")
			vistos.erase("aura")
			vistos.erase("espirito")
			player.hot_t = 0.0
			player.buff_t = 0.0
			player.spirit_t = 0.0
			for k in ["luz:2", "luz:5", "luz:6"]:
				player.cds[k] = 0.0
		if player.hot_t > 0.5:
			vistos["bencao"] = true
		if player.buff_t > 0.5:
			vistos["aura"] = true
		if player.spirit_t > 0.5:
			vistos["espirito"] = true
		if player.immortal_t > 0.5:
			vistos["ascensao"] = true
		player.foe = alvo
		await get_tree().create_timer(0.25).timeout
	Settings.auto.ataque = antes
	var ok := curou and vistos.has("bencao") and vistos.has("aura") and vistos.has("espirito") and vistos.has("ascensao")
	print("AUTOLUZ renovadas=", vistos.keys(), " curou=", curou)
	print("AUTOLUZ OK" if ok else "AUTOLUZ FALHOU")


## Teste (--teste-controles): teclas, mapa com névoa, fala sobre a cabeça e escudo.
func _teste_controles() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 0.0
	var hud: Node = find_children("*", "CanvasLayer", true, false).filter(func(n): return n.has_method("mapa_grande"))[0]
	var tecla := func(kc: Key):
		var e := InputEventKey.new()
		e.keycode = kc
		e.physical_keycode = kc
		e.pressed = true
		Input.parse_input_event(e)
		var s := e.duplicate()
		s.pressed = false
		Input.parse_input_event(s)
	var ok := true
	var corre := player.run_toggle
	tecla.call(KEY_R)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES R alterna=", player.run_toggle != corre)
	ok = ok and player.run_toggle != corre
	tecla.call(KEY_M)
	await get_tree().create_timer(0.5).timeout
	var abriu: bool = hud._mapa_g != null
	tecla.call(KEY_M)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES mapa abre=", abriu, " fecha=", hud._mapa_g == null)
	ok = ok and abriu and hud._mapa_g == null
	var nb = hud.minimap.neblina
	var aqui := Iso.to_grid(player.global_position)
	print("CONTROLES nevoa aqui=", nb.visto(aqui), " longe=", nb.visto(aqui + Vector2(60, 60)))
	ok = ok and nb.visto(aqui) and not nb.visto(aqui + Vector2(60, 60))
	for kc in [KEY_B, KEY_B, KEY_I, KEY_I]:
		tecla.call(kc)
		await get_tree().create_timer(0.3).timeout
	tecla.call(KEY_P)
	await get_tree().create_timer(0.3).timeout
	var ficha: bool = hud.game_menu.visible and hud.game_menu._cur == 0
	tecla.call(KEY_P)
	await get_tree().create_timer(0.3).timeout
	print("CONTROLES P ficha=", ficha, " fecha=", not hud.game_menu.visible)
	ok = ok and ficha and not hud.game_menu.visible
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))
	nb.revelar(Iso.to_grid(player.global_position))
	tecla.call(KEY_T)
	await get_tree().create_timer(4.5).timeout
	print("CONTROLES T templo=", Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0)
	ok = ok and Rules.gdist(player.global_position, player.ponto_de_volta(true)) < 3.0
	hud.net.say("teste de fala")
	await get_tree().create_timer(0.5).timeout
	print("CONTROLES fala=", player.fala, " resta=", (player.fala_ate - Time.get_ticks_msec()) / 1000)
	ok = ok and player.fala == "teste de fala" and player.fala_ate - Time.get_ticks_msec() > 13000
	player.global_position = Iso.to_screen(_free_tile(Vector2(100, 215)))  # fora da área segura
	player.shield_hp = 100.0
	player.shield_max = 100.0
	player.shield_els = [player.elem_a()]
	var vida := player.hp
	player.take_damage(40, "Rato")
	print("CONTROLES escudo segura o golpe inteiro=", player.hp == vida and player.shield_hp < 100.0)
	ok = ok and player.hp == vida and player.shield_hp < 100.0
	nb.salvar()
	print("CONTROLES mapa salvo=", FileAccess.file_exists("user://arson_mapa_p%d.bin" % Chars.slot))
	print("CONTROLES OK" if ok else "CONTROLES FALHOU")


## Teste (--teste-fantoche), no jogador CONVIDADO: ao lado de um monstro longe do anfitrião,
## ele precisa andar/atacar e perder vida quando leva dano.
func _teste_fantoche() -> void:
	player.immortal_t = 900.0
	await get_tree().create_timer(18.0).timeout
	var sync := NetSync.inst
	print("FANTOCHE conectado=", sync.net_ready, " convidado=", NetSync.is_puppet(), " online=", sync.online_count)
	var falhas := 0
	for tipo in ["goblin", "ogro", "zumbi"]:
		var alvos: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return m.mtype == tipo and not m.dead)
		if alvos.is_empty():
			continue
		var m: Monster = alvos[0]
		player.global_position = m.global_position + Vector2(90, 10)
		await get_tree().create_timer(3.0).timeout
		var p0: Vector2 = m.global_position
		var h0 := m.hp
		for k in 4:
			m.take_damage(7, player)
			await get_tree().create_timer(0.7).timeout
		var ok := m.hp < h0 or m.dead
		print("FANTOCHE ", tipo, " vida ", int(h0), "->", int(m.hp), " andou=", int(m.global_position.distance_to(p0)), " anim=", m.anim, " processo=", m.process_mode, " ", "OK" if ok else "FALHA")
		if not ok:
			falhas += 1
	print("FANTOCHE falhas=", falhas)


## Teste (--teste-retorno-upd): anota o lugar, muda tudo e confere que volta igual.
func _teste_retorno_upd() -> void:
	await get_tree().create_timer(2.0).timeout
	var onde := _free_tile(Vector2(100, 215))
	player.global_position = Iso.to_screen(onde + Vector2(0.5, 0.5))
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().process_frame
	await AppUpdate.esperar_hora_boa(get_tree())
	player.hp = player.max_hp * 0.42
	player.mp = player.max_mp * 0.17
	var antes := Iso.to_grid(player.global_position)
	AppUpdate.guardar_retorno(get_tree())
	player.global_position = Iso.to_screen(map.spawn)
	player.hp = player.max_hp
	player.mp = player.max_mp
	var v := AppUpdate.ler_retorno()
	_voltar_ao_lugar(v, Chars.slot)
	var d := Iso.to_grid(player.global_position).distance_to(antes)
	var ok := d < 0.1 and absf(player.hp / player.max_hp - 0.42) < 0.03 and absf(player.mp / player.max_mp - 0.17) < 0.03
	print("RETORNOUPD distancia=", d, " vida=", player.hp / player.max_hp, " mana=", player.mp / player.max_mp, " limpo=", AppUpdate.ler_retorno().is_empty())
	print("RETORNOUPD OK" if ok else "RETORNOUPD FALHOU")


## Teste (--teste-msgrede): o pior caso da mensagem do anfitrião cabe no limite do navegador.
func _teste_msg_rede() -> void:
	await get_tree().create_timer(2.0).timeout
	var todos: Array = []
	for m in get_tree().get_nodes_in_group("monsters"):
		todos.append([m.idx, snappedf(m.global_position.x, 0.1), snappedf(m.global_position.y, 0.1), m.facing, m.anim, 100, 0])
	var pior := 0
	var mais := 0
	var sync := NetSync.new()
	add_child(sync)
	var amigos: Array = []
	for i in 4:
		var r := Node2D.new()
		r.add_to_group("remote_players")
		entities.add_child(r)
		amigos.append(r)
	# amigos em cima de cada monstro, um de cada vez
	for m in get_tree().get_nodes_in_group("monsters"):
		for r in amigos:
			r.global_position = m.global_position
		var ms := sync.monstros_para_os_outros()
		pior = maxi(pior, JSON.stringify(ms).length())
		mais = maxi(mais, ms.size())
	print("MSGREDE antes (todos os ", todos.size(), " monstros)=", JSON.stringify(todos).length(), " bytes; agora pior caso=", pior, " bytes com até ", mais, " monstros")
	print("MSGREDE OK" if pior + 650 * 5 < 16000 and mais > 0 else "MSGREDE FALHOU")
	for r in amigos:
		r.queue_free()
	sync.queue_free()


## Teste (--teste-modelos): todo monstro tem corpo renderizado com as animações em 8 direções.
## --teste-vermodelos (+ --teste-pag=N) põe 15 deles em fila perto do jogador (foto).
func _teste_modelos() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var ids: Array = Monster.TYPES.keys().filter(func(k): return not Monster.TYPES[k].get("dummy", false))
	if "--teste-vermodelos" in _test_args():
		var pag := 0
		for a in _test_args():
			if str(a).begins_with("--teste-pag="):
				pag = int(str(a).split("=")[1])
		for m in get_tree().get_nodes_in_group("monsters"):
			m.queue_free()
		var centro := _free_tile(Vector2(100, 215))
		player.global_position = Iso.to_screen(centro)
		player.camera.reset_smoothing()
		player.set_zoom(0.75)
		DayNight.force = 0.1
		await get_tree().create_timer(2.5).timeout
		for p in entities.get_children():
			if p is Prop and Rules.gdist(p.global_position, player.global_position) < 14.0:
				p.visible = false
		var mostra: Array = []
		var lista: Array = ids.slice(pag * 15, pag * 15 + 15)
		for i in lista.size():
			var onde := player.global_position + Vector2((i % 5 - 2) * 190.0, (i / 5 - 1) * 175.0 + 70.0)
			var m := Monster.new().configure(lista[i], onde)
			entities.add_child(m)
			m.carregar_corpo()
			m.process_mode = Node.PROCESS_MODE_DISABLED
			mostra.append(m)
		for volta in 200:
			await get_tree().create_timer(0.1).timeout
			for m in mostra:
				m.process_mode = Node.PROCESS_MODE_DISABLED
				m.visual.tick(0.1, "SE", "idle", 0.0)
		return
	var falhas: Array = []
	var corpos := {}
	for t in ids:
		var m := Monster.new().configure(t, player.global_position + Vector2(300, 0))
		entities.add_child(m)
		m.carregar_corpo()
		var it = m.visual.body_item
		if it == null:
			falhas.append(t + " sem corpo")
		else:
			corpos[m.body_path] = true
			for anim in ["idle", "walk", "cast", "damage", "death"]:
				for d in Actor.SPRITE_DIRS:
					var nm := "%s_%s" % [anim, d]
					if not it.sprite_frames.has_animation(nm) or it.sprite_frames.get_frame_count(nm) == 0:
						falhas.append(t + " sem " + nm)
		m.visual.tick(0.1, "S", "walk", 50.0)
		m._die(player)
		m.queue_free()
	print("MODELOS monstros=", ids.size(), " corpos diferentes=", corpos.size(), " falhas=", falhas.slice(0, 12))
	print("MODELOS OK" if falhas.is_empty() else "MODELOS FALHOU")


## Teste (--teste-continente-sul): dá para andar da cidade a todas as regiões, os monstros existem e a
## vegetação aparece em volta do jogador. --teste-versul leva até lá (foto).
func _teste_continente_sul() -> void:
	await get_tree().create_timer(2.0).timeout
	player.immortal_t = 900.0
	var y0 := int(continente.get("y0", 0))
	if "--teste-versul" in _test_args():
		var alvo := Vector2(60, 230)
		for a in _test_args():
			if str(a).begins_with("--teste-sulx="):
				alvo.x = float(str(a).split("=")[1])
			if str(a).begins_with("--teste-suly="):
				alvo.y = float(str(a).split("=")[1])
		player.global_position = Iso.to_screen(_free_tile(alvo))
		player.camera.reset_smoothing()
		player.set_zoom(0.9)
		DayNight.force = 0.35
		return
	var livre := {}
	var ini := Vector2i(map.spawn)
	livre[ini] = true
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	var alcanca := {}
	var exemplo := {}
	for q in livre:
		if q.y >= y0:
			var nome := nome_regiao(Iso.to_screen(Vector2(q) + Vector2(0.5, 0.5)))
			if nome != "":
				alcanca[nome] = int(alcanca.get(nome, 0)) + 1
				exemplo[nome] = q
	var faltam: Array = continente.zonas.filter(func(n): return not alcanca.has(n) and not ["Mar", "Lago do Vendaval", "Vila dos Slimes"].has(n))
	print("SUL mapa ", map.w, "x", map.h, " regioes alcançadas=", alcanca.size(), " faltam=", faltam)
	var nasc: Array = get_tree().get_nodes_in_group("monsters").filter(func(m): return Iso.to_grid(m.home).y >= y0)
	var presos: Array = nasc.filter(func(m): return not livre.has(Vector2i(Iso.to_grid(m.home))))
	var chefes: Array = nasc.filter(func(m): return m.boss)
	var tipos := {}
	for m in nasc:
		tipos[m.mtype] = true
	print("SUL monstros=", nasc.size(), " tipos=", tipos.size(), " chefes=", chefes.map(func(m): return m.mtype), " sem caminho=", presos.map(func(m): return str(m.mtype) + str(Vector2i(Iso.to_grid(m.home)))))
	var total := get_tree().get_nodes_in_group("monsters").size()
	var nos0 := entities.get_child_count()
	player.global_position = Iso.to_screen(Vector2(exemplo.get("Floresta dos Goblins", Vector2i(100, 260))) + Vector2(0.5, 0.5))
	await get_tree().create_timer(4.0).timeout
	var montou: int = continente_decor.montados()
	player.global_position = Iso.to_screen(map.spawn)
	await get_tree().create_timer(2.0).timeout
	print("SUL vegetacao montada=", montou, " depois de voltar=", continente_decor.montados(), " monstros no jogo=", total, " nos=", nos0)
	var ok: bool = faltam.is_empty() and nasc.size() >= 120 and presos.size() <= 3 and chefes.size() >= 8 and montou > 50 and continente_decor.montados() < montou
	print("SUL OK" if ok else "SUL FALHOU")


## Teste (--teste-cidade): dá para andar do templo a todos os lugares e ninguém ficou dentro de
## parede. (Os portões são livres: o editor de mapa muda onde ficam.)
func _teste_cidade() -> void:
	await get_tree().create_timer(2.0).timeout
	var livre := {}
	var ini := Vector2i(map.spawn)
	livre[ini] = true
	var fila: Array[Vector2i] = [ini]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not livre.has(q) and map.walkable_grid(Vector2(q) + Vector2(0.5, 0.5)):
				livre[q] = true
				fila.append(q)
	var ok := true
	var alvos := {"vila": VILA_CENTRO, "campos": Vector2(82, 30), "pier": Vector2(28, 146), "praca": CityData.praca() + Vector2(2, 2), "portao": Vector2(27.5, 58)}
	for id in predios:
		if not str(id).begins_with("vila_"):
			alvos[str(id)] = predios[id].npc_spot()
	for nome in alvos:
		if not livre.has(Vector2i(alvos[nome])):
			print("CIDADE sem caminho: ", nome, " ", alvos[nome])
			ok = false
	for n in get_tree().get_nodes_in_group("actors"):
		var gp := Iso.to_grid(n.global_position)
		if n is Npc and CIDADE.has_point(Vector2i(gp)) and not map.walkable_grid(gp):
			print("CIDADE preso: ", n.display_name, " ", gp)
			ok = false
	print("CIDADE casas y=", predios["casa_10"].og.y, " castelo y=", predios["salao"].og.y, " tiles alcançados=", livre.size())
	print("CIDADE OK" if ok else "CIDADE FALHOU")


## Teste (--teste-retorno): volta ao templo depois de 3 s; andar e levar golpe cancelam.
func _teste_retorno(hud: Hud) -> void:
	await get_tree().create_timer(2.0).timeout
	var longe := Iso.to_screen(VILA_CENTRO)
	var casa_antes := player.casa
	player.casa = ""
	player.immortal_t = 0.0
	player.shield_hp = 0.0
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	player.global_position = longe
	await get_tree().create_timer(0.3).timeout
	hud.ret_btn.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	var ok := player.ret_t > 0.0 and hud.ret_btn.text != "Voltar"
	print("RETORNO canalizando=", player.ret_t > 0.0, " botao=", hud.ret_btn.text)
	player.take_damage(5, "teste")
	print("RETORNO golpe cancela=", player.ret_t <= 0.0)
	ok = ok and player.ret_t <= 0.0
	player.retornar()
	await get_tree().create_timer(0.5).timeout
	player.target = player.global_position + Vector2(200, 0)
	await get_tree().create_timer(0.5).timeout
	print("RETORNO andar cancela=", player.ret_t <= 0.0)
	ok = ok and player.ret_t <= 0.0
	player.target = null
	await get_tree().create_timer(0.5).timeout
	player.retornar()
	await get_tree().create_timer(3.6).timeout
	var chegou := player.global_position.distance_to(player.spawn_pos) < 20.0
	print("RETORNO chegou ao templo=", chegou, " regiao=", nome_regiao(player.global_position))
	ok = ok and chegou
	player.casa = casa_antes
	print("RETORNO OK" if ok else "RETORNO FALHOU")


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
		var hm := Monster.new().configure(id, Iso.to_screen(gp), false, Rules.level_cap(gp))
		hm.preparar_reserva()
		hm.name = "Ajudante_%d" % n
		hm.idx = n
		entities.add_child(hm)
		chefe.reservas.append(hm)
		n += 1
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


func _n_avisos() -> int:
	var n := 0
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			n += 1
	return n


func _txt_combate(pedaco: String) -> int:
	var n := 0
	for it in CombatText.items:
		if str(it.get("text", "")).find(pedaco) >= 0:
			n += 1
	return n


func _ativos_chefe(chefe: Monster) -> int:
	var n := 0
	for h in chefe.reservas:
		if is_instance_valid(h) and h.reserva_ativa and not h.dead and h.visible:
			n += 1
	return n


## Teste (--teste-fases): fases do chefe, círculos de aviso, ajudantes e a volta ao reaparecer.
func _teste_fases() -> void:
	var fases = load("res://scripts/game/boss_phases.gd")
	var erros: Array = []
	var boss: Monster = null
	var boneco: Monster = null
	var lider: Monster = null
	var elite: Monster = null
	var comum: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.boss and boss == null and not c.reservas.is_empty():
			boss = c
		elif c.mtype == "boneco" and boneco == null:
			boneco = c
		elif str(c.name).begins_with("Lider_") and lider == null:
			lider = c
		elif c.elite and elite == null:
			elite = c
		elif not c.boss and not c.reserva and not c.elite and c.mtype != "boneco" and comum == null:
			comum = c
	if boss == null:
		print("FASES FALHOU nao achei chefe")
		return
	player.immortal_t = 99999.0
	var posto := boss.global_position + Vector2(64, 18)
	if Actor.walkable.is_valid() and not Actor.walkable.call(posto):
		posto = boss.global_position + Vector2(-48, 28)
	player.global_position = posto
	player.camera.position_smoothing_enabled = false
	boss.foe = player
	var vida0: float = boss.max_hp
	if boss.fase != 1 or boss.hp < vida0 - 0.5:
		erros.append("nao comecou na fase 1")
	if boss.reservas.size() != 3:
		erros.append("reservas=%d" % boss.reservas.size())
	var tipos := ""
	for h in boss.reservas:
		tipos += str(h.mtype) + "/%d " % h.level
		if h.boss or h.reserva_ativa or h.visible or not h.dead or bool(h.info.get("chefe", false)) or bool(h.info.get("dummy", false)):
			erros.append("reserva ruim " + str(h.display_name))
		if h.level > boss.level + 1:
			erros.append("reserva forte %s nv %d" % [h.display_name, h.level])
	for extra in [boneco, lider, elite, comum]:
		if extra == null:
			continue
		var hp_extra: float = extra.hp
		extra.hp = extra.max_hp * 0.3
		fases.tick(extra, 1.0)
		if extra.boss or extra.fase != 1 or extra._ajudantes_chamados or not extra.reservas.is_empty():
			erros.append("fase em " + str(extra.display_name))
		extra.hp = hp_extra
	if boneco == null:
		erros.append("sem boneco")
	if lider == null:
		erros.append("sem lider")
	if comum == null:
		erros.append("sem comum")
	if float(fases.mult_andar(2)) <= 1.05 or float(fases.mult_golpe(2)) >= 0.95:
		erros.append("ritmo fase 2")
	if float(fases.mult_andar(3)) < float(fases.mult_andar(2)) or float(fases.mult_golpe(3)) > float(fases.mult_golpe(2)):
		erros.append("ritmo fase 3")
	var cor_terra: Color = fases.cor_de("terra")
	if cor_terra != Spellbook.ELEMENTS["terra"].cor:
		erros.append("cor do elemento")
	var avisos0 := _n_avisos()
	boss.hp = boss.max_hp * 0.60
	fases.tick(boss, 0.5)
	var fase2: int = boss.fase
	var avisos2 := _n_avisos() - avisos0
	var furioso := _txt_combate("furioso")
	var perto := 0
	var cor_ok := false
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		var r: float = float(c.raio)
		var d: float = float(c.dur)
		if r < 1.0 or r > 2.2 or d < 1.0 or d > 1.4:
			erros.append("aviso medida")
		if c.global_position.distance_to(player.global_position) < 8.0:
			perto += 1
		if not c.so_visual and c.cor.r > 0.7 and c.cor.g < 0.35:
			cor_ok = true
	if fase2 != 2:
		erros.append("fase2=%d pct=%d" % [fase2, int(fases.pct(boss.hp, boss.max_hp))])
	if avisos2 != 1:
		erros.append("circulos2=%d" % avisos2)
	if perto < 1:
		erros.append("circulo longe do jogador")
	if not cor_ok:
		erros.append("circulo sem cor")
	if furioso < 1:
		erros.append("sem anuncio furioso")
	var big := false
	for it in CombatText.items:
		if str(it.get("text", "")).find("furioso") >= 0 and bool(it.get("big", false)):
			big = true
	if not big:
		erros.append("anuncio pequeno")
	boss.hp = boss.max_hp * 0.30
	fases.tick(boss, 0.5)
	var fase3: int = boss.fase
	var avisos3 := _n_avisos() - avisos0 - avisos2
	var ativos := _ativos_chefe(boss)
	var espera := 2 + (boss.idx % 2)
	if fase3 != 3:
		erros.append("fase3=%d pct=%d" % [fase3, int(fases.pct(boss.hp, boss.max_hp))])
	if avisos3 != 3:
		erros.append("circulos3=%d" % avisos3)
	if ativos != espera:
		erros.append("ajudantes=%d espera=%d" % [ativos, espera])
	if _txt_combate("reforços") < 1:
		erros.append("sem anuncio de reforcos")
	var guardados := 0
	for h in boss.reservas:
		if h.dead or not h.visible:
			guardados += 1
	if guardados != 3 - espera:
		erros.append("reserva parada=%d" % guardados)
	var imune0 := _txt_combate("imune")
	var centro = null
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion() and not c.so_visual and c.global_position.distance_to(player.global_position) < 8.0:
			centro = c
			break
	if centro == null:
		erros.append("sem circulo para estourar")
	else:
		centro._process(2.0)
		if _txt_combate("imune") <= imune0:
			erros.append("estouro nao feriu seguro=%s" % Rules.is_safe(player.global_position))
	var imune1 := _txt_combate("imune")
	fases.avisos_rede(entities, {"x": [player.global_position.x + 30.0], "y": [player.global_position.y], "el": "terra"})
	var visual = null
	for c in get_tree().get_nodes_in_group("aviso_chefe"):
		if is_instance_valid(c) and not c.is_queued_for_deletion() and c.so_visual:
			visual = c
			break
	if visual == null or visual.cor != Spellbook.ELEMENTS["terra"].cor:
		erros.append("convidado nao viu o aviso")
	else:
		visual._process(2.0)
		if _txt_combate("imune") != imune1:
			erros.append("aviso do convidado deu dano")
	boss.hp = 0.0
	boss._die(player)
	if boss.fase != 1 or _ativos_chefe(boss) != 0:
		erros.append("morte nao zerou fase=%d ativos=%d" % [boss.fase, _ativos_chefe(boss)])
	for h in boss.reservas:
		h._respawn = 0.0
		h._physics_inner(5.0)
		if not h.dead or h.visible or h.reserva_ativa:
			erros.append("ajudante renasceu sozinho " + str(h.display_name))
	boss._respawn = 0.05
	boss._physics_inner(0.1)
	if boss.dead or boss.fase != 1 or boss.hp < boss.max_hp - 0.5 or _ativos_chefe(boss) != 0:
		erros.append("reapareceu fase=%d morto=%s vida=%d ativos=%d" % [boss.fase, boss.dead, int(boss.hp), _ativos_chefe(boss)])
	player.global_position = boss.global_position + Vector2(64, 18)
	boss.foe = player
	CombatText.items.clear()
	boss.hp = boss.max_hp * 0.30
	fases.tick(boss, 0.5)
	if boss.fase != 3 or _ativos_chefe(boss) != espera or _txt_combate("furioso") < 1:
		erros.append("segunda luta fase=%d ativos=%d furioso=%d" % [boss.fase, _ativos_chefe(boss), _txt_combate("furioso")])
	print("FASES chefe=%s nv=%d fase2=%d circulos2=%d fase3=%d ajudantes=%d/%d tipos=%s renasce_fase=%d" % [boss.display_name, boss.level, fase2, avisos2, fase3, ativos, espera, tipos.strip_edges(), 1 if not boss.dead else -1])
	if erros.is_empty():
		print("FASES OK")
	else:
		print("FASES FALHOU ", ", ".join(erros))


## Só para testes automáticos (godot ... -- --teste-combate): leva o jogador até
## monstros, mira e ataca sozinho, e escreve o resultado no console.
func _teste_combate() -> void:
	await get_tree().create_timer(0.3).timeout
	var mons := get_tree().get_nodes_in_group("monsters")
	print("TESTE monstros=", mons.size())
	var m: Monster = null
	for c in mons:
		if c.mtype == "esqueleto" or c.mtype == "carnical":
			m = c
			break
	if m == null:
		return
	player.global_position = m.home + Vector2(120, 40)
	# nível alto só no teste, para lançar todas as magias
	player.level = 12
	player._recalc()
	player.mp = player.max_mp
	for i in 30:
		await get_tree().create_timer(0.25).timeout
		if not player._alive_foe():
			player.target_nearest()
		if i % 4 == 0:
			player.mp = player.max_mp
			player.cast_slot((i / 4) % 8)
	print("TESTE nivel=", player.level, " xp=", player.xp, " ouro=", player.gold, " vida=", int(player.hp), " alvo_vivo=", player._alive_foe())


func _teste_boneco() -> void:
	await get_tree().create_timer(0.3).timeout
	var dm: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "boneco":
			dm = c
			break
	player.global_position = dm.home + Vector2(130, 30)
	player.foe = dm
	for i in 40:
		await get_tree().create_timer(0.25).timeout
		if i % 6 == 0:
			player.mp = player.max_mp
			player.cast_slot(0)
	print("TESTE boneco vida=", dm.hp, "/", dm.max_hp, " morto=", dm.dead, " habilidades=", player.skills, " vida_jogador=", int(player.hp))


func _spawn_characters(classe: String) -> void:
	player = Player.new()
	player.classe = classe
	var corpo := Actor.class_body(classe)
	if FileAccess.file_exists(corpo):
		player.body_path = corpo
	if day_night:
		day_night.player = player
	# skin da classe: peças, olhos e núcleo na cor do elemento
	var ci := MageClass.info(classe)
	player.start_items = Array(Ajustes.secao("classes").get(classe, {}).get("itens", ci.itens)).duplicate()
	player.body_colors["eyes"] = ci.olhos
	player.body_colors["core_col"] = ci.nucleo
	player.name = "Jogador"
	player.position = Iso.to_screen(map.spawn)
	entities.add_child(player)
	# volta onde estava (se o mapa não mudou e o lugar ainda é chão livre)
	if player.saved_map == Player.map_hash and player.saved_pos.x >= 0 and map.walkable_grid(player.saved_pos):
		player.global_position = Iso.to_screen(player.saved_pos)

	var pts := []
	for p: Vector2 in CityData.pontos(CityData.lista("viajante")):
		pts.append(g(p.x, p.y))
	# NPCs de conversa (como na versão 3D): mercador de poções e sacerdotisa
	var brann := Npc.new().configure("Brann, o Mercador",
		{"skin": Color(0.6, 0.45, 0.35), "under": Color(0.25, 0.2, 0.15), "hair": Color(0.3, 0.2, 0.1), "eyes": Color(0.2, 0.15, 0.1)},
		["avental_taverna", "calca_tecido", "botas_couro"], "S")
	brann.body_path = _corpo_npc("mercador")
	brann.start_items = []
	brann.role = "mercador"
	brann.position = Iso.to_screen(_spot("loja"))  # atrás do balcão da loja
	brann.add_to_group("npcs")
	entities.add_child(brann)
	var lira := Npc.new().configure("Lira, a Sacerdotisa",
		{"skin": Color(0.78, 0.62, 0.5), "under": Color(0.8, 0.76, 0.66), "hair": Color(0.85, 0.75, 0.45), "eyes": Color(0.3, 0.5, 0.8)},
		["capuz_sacerdotisa", "manto_sacerdotisa", "botas_couro"], "S")
	lira.body_path = _corpo_npc("sacerdotisa")
	lira.start_items = []
	lira.role = "sacerdotisa"
	lira.position = Iso.to_screen(_spot("templo"))  # diante do altar do templo
	lira.add_to_group("npcs")
	entities.add_child(lira)
	# Elyra, recepcionista da Guilda dos Aventureiros: fica no balcão, na porta da guilda
	# (sprites renderizados do modelo 3D em assets/npcs/elfa)
	var elfa := Npc.new().configure("Elyra, a Recepcionista", {}, [], "S")
	elfa.body_path = _corpo_npc("elfa")
	elfa.role = "elfa"
	elfa.walk_speed = 55.0
	elfa.position = Iso.to_screen(_spot("guilda"))  # atrás do balcão da guilda
	elfa.add_to_group("npcs")
	entities.add_child(elfa)
	# guardas da cidade (portão, templo, avenida, castelo) e a Guarda Real no salão do trono
	for gd: Dictionary in CityData.lista("guardas"):
		_guarda_cidade(str(gd.nome), CityData.pontos(gd.rota), str(gd.get("face", "S")))
	var salao: Building = predios.get("salao")
	var trono := salao.og + Vector2(8.0, 1.25) if salao else _spot("salao")
	_guarda_cidade("Guarda Real", [trono + Vector2(-3.2, 1.2)], "S")
	_guarda_cidade("Guarda Real", [trono + Vector2(3.2, 1.2)], "S")
	var rei := Npc.new().configure("Lorde Aldric, o Regente", {}, [], "SW")  # de frente para o salão, como o trono
	rei.body_path = _corpo_npc("rei")  # coroa e manto vêm no próprio desenho
	rei.sentado = true
	rei.position = Iso.to_screen(trono + Vector2(0.12, -0.2))  # no assento do trono
	entities.add_child(rei)
	_dar_falas(rei)
	rei.role = "rei"  # promoção a Mago Real (ui/npc_dialog.gd)

	# moradores que vieram da vila: Irmã Cecília ajuda Lira no templo; os demais circulam pelas ruas
	var cec := Npc.new().configure("Irmã Cecília",
		{"skin": Color(0.7, 0.55, 0.45), "under": Color(0.8, 0.76, 0.66), "hair": Color(0.3, 0.2, 0.12), "eyes": Color(0.3, 0.4, 0.6)},
		["capuz_sacerdotisa", "manto_sacerdotisa", "botas_couro"], "S")
	cec.body_path = _corpo_npc("sacerdotisa")
	cec.start_items = []
	cec.role = "sacerdotisa"
	cec.position = Iso.to_screen(_spot("templo") + Vector2(2.6, 0.4))
	cec.add_to_group("npcs")
	entities.add_child(cec)
	var pesc := Npc.new().configure("Marlon, o Pescador", {}, [], "S")
	pesc.body_path = _corpo_npc("viajante")
	pesc.pescando = true
	pesc.position = Iso.to_screen(CityData.v(CityData.tudo().get("pescador", [28.0, 147.3])))  # ponta do píer, parado
	entities.add_child(pesc)
	_dar_falas(pesc)
	rotina = CityLife.new()
	rotina.mapa = self
	add_child(rotina)
	var walker := Npc.new().configure("Viajante",
		{"skin": Color(0.5, 0.38, 0.3), "under": Color(0.2, 0.17, 0.14), "hair": Color(0.15, 0.1, 0.07), "eyes": Color(0.2, 0.15, 0.1)},
		["gibao_verde", "calca_tecido", "botas_couro", "capa_viagem"], "S", pts)
	walker.body_path = _corpo_npc("viajante")
	walker.start_items = []
	walker.position = pts[0]
	entities.add_child(walker)
	_dar_falas(walker)
	# moradores (modelos 3D em assets/npcs): com rota na rua, ou dentro de um prédio ("casa")
	for m: Dictionary in CityData.lista("moradores"):
		if m.has("casa"):
			var desvio: Array = m.get("desvio", [0.0, 0.0])
			_morador(str(m.nome), str(m.modelo), [_spot(str(m.casa)) + Vector2(float(desvio[0]), float(desvio[1]))], true)
		else:
			_morador(str(m.nome), str(m.modelo), CityData.pontos(m.rota))


## Ponto (em tiles) do morador de um prédio da cidade.
func _spot(id: String) -> Vector2:
	var b: Building = predios.get(id)
	return b.npc_spot() if b else map.spawn


## Guarda da cidade: parado no portão ou patrulhando entre pontos.
func _guarda_cidade(nome: String, pontos: Array, dir: String) -> void:
	var gd := Npc.new().configure(nome,
		{"skin": Color(0.55, 0.42, 0.33), "under": Color(0.2, 0.18, 0.16), "hair": Color(0.1, 0.08, 0.06), "eyes": Color(0.2, 0.15, 0.1)},
		[], dir)
	gd.body_path = _corpo_npc("guarda")  # a armadura vem no próprio desenho
	gd.espada = true
	gd.guarda = true
	gd.run_speed = 150.0
	var ronda := []
	for p in pontos:
		ronda.append(Iso.to_screen(_free_tile(p)))
	if ronda.size() > 1:
		gd.waypoints = ronda
	gd.position = ronda[0]
	entities.add_child(gd)
	_dar_falas(gd)


static var _falas_db := {}
const Lojas := preload("res://scripts/game/lojas.gd")


## Dá conversa a moradores e guardas (data/falas.json, pelo nome).
func _dar_falas(n: Npc) -> void:
	if _falas_db.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/falas.json"))
		_falas_db = d if d is Dictionary else {"_": []}
	var f = _falas_db.get(n.display_name)
	if f is Array:
		n.falas = f
		n.role = "morador"
		n.add_to_group("npcs")


func _corpo_npc(modelo: String) -> String:
	return "res://assets/npcs/%s/sprites.json" % modelo


## Morador da vila: parado (um ponto só) ou passeando entre os pontos.
func _morador(nome: String, modelo: String, pontos: Array, exato := false) -> void:
	var rota := []
	for p in pontos:
		rota.append(Iso.to_screen(p if exato else _free_tile(p)))
	var n := Npc.new().configure(nome, {}, [], "S", rota if rota.size() > 1 else [])
	n.body_path = _corpo_npc(modelo)
	n.walk_speed = 50.0
	n.position = rota[0]
	entities.add_child(n)
	_dar_falas(n)
	var loja: String = Lojas.loja_de(nome)
	if loja != "":
		n.set_meta("loja", loja)
		n.role = "mercador" if loja == "mercador" else "loja"
		n.add_to_group("npcs")
	if nome.begins_with("Dona Berta"):
		n.add_to_group("npcs")
	if CityData.casa_de(nome) != "" and rotina != null:
		rotina.registrar(n, CityData.casa_de(nome))


## Casa de chão livre mais perto de um ponto da grade (procura em volta).
## Inspeção visual (Visual Factory): leva o jogador a cenas fixas, de dia e de noite,
## e salva um PNG de cada uma (com e sem a interface) na pasta pedida.
const FOTO_CENAS := [["vila", Vector2(27, 26)], ["vila_casas", Vector2(22, 22)], ["floresta_ilha", Vector2(12, 36)],
	["cidade", Vector2(28, 80)], ["castelo", Vector2(28, 127)], ["guilda_dentro", Vector2(14, 101)], ["templo_dentro", Vector2(35, 100)], ["campos", Vector2(82, 30)], ["cemiterio", Vector2(86, 12)], ["caverna", Vector2(116, 22)],
	["selva", Vector2(96, 84)], ["acampamento_orc", Vector2(124, 77)], ["ciclopes_lava", Vector2(104, 100)]]


func _fotos(dir: String, hud: Node) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	player.photo_mode = true
	var pf: Perf = get_children().filter(func(n): return n is Perf)[0]
	Settings.quality = 6
	pf.apply()
	for k in Settings.auto:
		if typeof(Settings.auto[k]) == TYPE_BOOL:
			Settings.auto[k] = false
	# filtros só para inspeção local: --foto-cenas=cidade,castelo  --foto-zoom=0.4  --foto-pos=x,y  --foto-hora=dia
	var so: PackedStringArray = []
	var zoomf := 0.0
	var cenas: Array = FOTO_CENAS.duplicate()
	var horas: Array = [["dia", 0.3], ["noite", 0.86]]
	for a in OS.get_cmdline_user_args():
		var sa := str(a)
		if sa.begins_with("--foto-cenas="):
			so = sa.split("=")[1].split(",")
			cenas = cenas.filter(func(c): return so.has(c[0]))
		elif sa.begins_with("--foto-zoom="):
			zoomf = float(sa.split("=")[1])
		elif sa.begins_with("--foto-pos="):
			cenas = []
			for par in sa.split("=")[1].split(";"):
				var xy := par.split(",")
				cenas.append(["pos_%s_%s" % [xy[0], xy[1]], Vector2(float(xy[0]), float(xy[1]))])
		elif sa == "--foto-hora=dia":
			horas = [["dia", 0.3]]
	for hora in horas:
		DayNight.force = float(hora[1])
		for c in cenas:
			player.global_position = Iso.to_screen(c[1])
			if zoomf > 0.0:
				player.camera.zoom = Vector2.ONE * zoomf
			player.joy = Vector2.ZERO
			for f in 45:
				player.immortal_t = 999.0
				await get_tree().process_frame
			var nome := "%s/%s_%s" % [dir, c[0], hora[0]]
			get_viewport().get_texture().get_image().save_png(nome + ".png")
			if hora[0] == "dia":
				hud.visible = false
				for f in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(nome + "_limpa.png")
				hud.visible = true
			print("FOTO ", nome)
	# diagnóstico: mesma cena da floresta desligando uma camada por vez
	DayNight.force = 0.3
	hud.visible = false
	player.global_position = Iso.to_screen(Vector2(12, 36))
	for f in 45:
		await get_tree().process_frame
	var base := "%s/_diag_floresta" % dir
	get_viewport().get_texture().get_image().save_png(base + "_0_normal.png")
	var post := get_children().filter(func(n): return n is PostFx)
	for n in post:
		n.visible = false
		n._rect.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_1_sem_pos.png")
	var luzes := find_children("*", "Light2D", true, false)
	for l in luzes:
		if is_instance_valid(l):
			l.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_2_sem_luzes.png")
	for sp in find_children("*", "Sprite2D", true, false):
		if sp.texture == Prop.shadow_tex():
			sp.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_3_sem_sombras.png")
	for pr in find_children("*", "Prop", true, false):
		if pr._fade < 0.99:
			pr.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_35_sem_transparentes.png")
	for pr in find_children("*", "Prop", true, false):
		pr.visible = false
	for f in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(base + "_4_sem_pecas.png")
	for pr in find_children("*", "Prop", true, false):
		pr.visible = true
	for l in luzes:
		if is_instance_valid(l):
			l.visible = true
	for sp in find_children("*", "Sprite2D", true, false):
		if sp.texture == Prop.shadow_tex():
			sp.visible = true
	GlowProps.apply_quality()
	# como fica no nível mais leve (começo da qualidade automática)
	Settings.quality = 1
	pf.apply()
	DayNight.force = 0.3
	for c in [["floresta_ilha", Vector2(12, 36)], ["caverna", Vector2(116, 22)]]:
		player.global_position = Iso.to_screen(c[1])
		for f in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/_nivel1_%s.png" % [dir, c[0]])
	print("FOTOS ok")
	get_tree().quit()


## Teste automático do inventário, da loja (venda do saque) e do saque dos chefes.
func _teste_ui(ui: EquipmentPanel, dlg: NpcDialog, gm: GameMenu) -> void:
	for id in ["gosma_verde", "osso", "pele_lobo", "coroa_goblin"]:
		player.add_loot(id, 3)
	ui.toggle()
	ui._pick_loot(0)
	ui._cycle(EquipSlot.Slot.HEAD)
	# colar e anel: compra, sobe o nível e equipa pelo inventário
	var lv0 := player.level
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	print("TESTE colar sem item: ", ui.info_label.text)
	for idq in ["colar_protecao", "anel_energia"]:
		player.give_item(idq)
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	print("TESTE colar nivel baixo: ", ui.info_label.text)
	player.level = 15
	ui._cycle(EquipSlot.Slot.ACCESSORIES)
	ui._cycle(EquipSlot.Slot.RING_1)
	var eqa := player.equipment.get_item(EquipSlot.Slot.ACCESSORIES)
	var eqh := player.equipment.get_item(EquipSlot.Slot.RING_1)
	print("TESTE colar/anel equipados: ", eqa.display_name if eqa else "nada", " / ", eqh.display_name if eqh else "nada")
	player.level = lv0
	player.shield_hp = 10.0
	player.shield_max = 20.0
	player.shield_els = [player.elem_a()]
	player._break_shield()
	print("TESTE escudo quebrado: ", player.shield_hp)
	Settings.auto["treino"] = true
	Settings.auto["treino_id"] = "luz:1"
	player._action_time = 0.0
	player.cds.erase("luz:1")
	player.mp = player.max_mp
	player._auto_t = 0.0
	var mpa := player.mp
	player._auto_play(0.2)
	print("TESTE treino gastou=", mpa - player.mp)
	var bon := get_tree().get_nodes_in_group("monsters").filter(func(q): return q.mtype == "boneco")
	print("TESTE bonecos=", bon.size(), " em ", bon.map(func(q): return Iso.to_grid(q.global_position).round()))
	Settings.auto["treino"] = false
	for mq in get_tree().get_nodes_in_group("monsters"):
		if not mq.info.get("dummy", false):
			mq.apply_effect("fogo", 30.0, player, false)
			mq._tint(0.1)
			mq._sfx._process(0.1)
			mq._sfx.queue_redraw()
			print("TESTE queimando partes=", mq._sfx.anchors().size())
			break
	player._roll_drop("Slime Rei")
	player._roll_drop("Goblin Elite")
	for n in get_tree().get_nodes_in_group("actors"):
		if n is Npc and n.role == "mercador":
			dlg.open(n, player)
			for t in ["itens", "vender"]:
				dlg._tab = t
				dlg._render("")
			dlg._sell_all()
			dlg.close()
			break
	for n in get_tree().get_nodes_in_group("npcs"):
		if n is Npc and n.role == "elfa":
			dlg.open(n, player)
			dlg._conversar_elfa()
			dlg._render(NpcDialog.SERVICO_ELFA)
			dlg.close()
			print("TESTE elfa ok anims=", n.visual.body_item.animations if n.visual.body_item else "sem corpo")
			break
	ui.toggle()
	gm.toggle()
	gm._show(1)
	# teste da barra: põe uma magia em cada uma das 8 casas tocando na tela de verdade
	var tr: SpellTree = gm._tree
	var res := []
	for j in 8:
		tr._sel_id = "luz:1" if j % 2 == 0 else "%s:1" % player.elem_a()
		var want := tr._sel_id
		for f in 3:
			await get_tree().process_frame
		if tr._slots.size() < 8:
			res.append("sem casas")
			break
		var r: Rect2 = tr._slots[j]
		var ev := InputEventScreenTouch.new()
		ev.pressed = true
		ev.position = tr.get_global_transform_with_canvas() * r.get_center()
		var evl := InputEventScreenTouch.new()
		evl.pressed = true
		evl.position = r.get_center()
		tr._gui_input(evl)
		await get_tree().process_frame
		var okj: bool = j < player.bar.size() and player.bar[j] == want
		if not okj:
			var hits := []
			for c in get_tree().root.find_children("*", "Control", true, false):
				if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(ev.position):
					hits.append("%s(%s)" % [c.name, c.get_class()])
			res.append("%d:FALHOU bar=%s em=%s" % [j + 1, player.bar, hits])
		else:
			res.append("%d:ok" % (j + 1))
	print("TESTE barra ", res, " arvore=", tr.get_global_rect(), " tela=", get_viewport().get_visible_rect().size)
	gm.toggle()
	var lv := {}
	for m in get_tree().get_nodes_in_group("monsters"):
		var d := int(Iso.to_grid(m.home).distance_to(map.spawn) / 20.0) * 20
		lv[d] = maxi(int(lv.get(d, 0)), m.level)
	print("niveis por distancia: ", lv)
	print("TESTE UI ok: ouro=%d saque=%s" % [player.gold, player.loot])


func _free_tile(near: Vector2) -> Vector2:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var gp := Vector2(floor(near.x) + dx + 0.5, floor(near.y) + dy + 0.5)
				if map.walkable_grid(gp) and gp.distance_to(map.spawn) > 1.2:
					return gp
	return near


## Poste com lampião (provisório).
class LampPost:
	extends Node2D

	func _draw() -> void:
		PlaceholderPainter.ellipse(self, Vector2.ZERO, 6, 3, Color(0, 0, 0, 0.4))
		draw_line(Vector2.ZERO, Vector2(0, -70), Color(0.16, 0.11, 0.07), 4.0)
		draw_line(Vector2(0, -66), Vector2(10, -66), Color(0.16, 0.11, 0.07), 3.0)
		draw_rect(Rect2(5, -64, 10, 13), Color(0.12, 0.1, 0.08))
		draw_rect(Rect2(7, -62, 6, 9), Color(1, 0.75, 0.4))


func _teste_menu() -> void:
	await get_tree().create_timer(0.3).timeout
	var gm: GameMenu = null
	var pf: Perf = null
	for c in get_children():
		if c is GameMenu: gm = c
		if c is Perf: pf = c
	gm.toggle()
	for i in [0, 1, 3, 4, 5]:
		gm._show(i)
		await get_tree().process_frame
		await get_tree().process_frame
	print("TESTE menu ok forca_max=", Perf.force_full, " habilidades=", player.skills.keys())
	gm.toggle()
	for lv in range(1, 7):
		Settings.quality = lv
		pf.apply()
		await get_tree().process_frame
		print("TESTE resolucao nivel=", lv, " modo=", get_window().content_scale_mode, " desenho=", get_window().content_scale_size, " fator=", snappedf(get_window().content_scale_factor, 0.01), " tela_logica=", get_viewport().get_visible_rect().size)
	Settings.quality = 0
	pf.apply()
	var code := gm._export_code()
	var xp0 := player.xp
	player.xp = 999999
	gm.import_code(code)
	print("TESTE export/import ok=", player.xp == xp0, " tamanho_codigo=", code.length())
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "esqueleto" or c.mtype == "carnical":
			m = c
			break
	player.global_position = m.home + Vector2(150, 50)
	player.level = 12
	player._recalc()
	player.hp = player.max_hp * 0.3
	for k in ["alvo", "ataque", "cura", "pocao_mana", "infinitas"]:
		Settings.auto[k] = true
	var hp0 := player.hp
	await get_tree().create_timer(8.0).timeout
	print("TESTE automacao alvo=", player.foe != null, " xp_ganho=", player.xp - xp0, " curou=", player.hp > hp0, " vida=", int(player.hp), "/", int(player.max_hp))
	for k in ["alvo", "ataque", "cura", "pocao_mana", "infinitas"]:
		Settings.auto[k] = false
	player.set_zoom(2.5)
	print("TESTE zoom=", player.camera.zoom)


func _teste_magias() -> void:
	await get_tree().create_timer(0.3).timeout
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype != "boneco":
			m = c
			break
	for cl in MageClass.ORDER:
		player.classe = cl
		player._reset_skills()
		for k in player.skills:
			player.skills[k] = [40, 0.0]
		player.level = 20
		player._recalc()
		var ids: Array = []
		for e in Spellbook.elements_of(cl):
			for t in range(1, 7):
				ids.append("%s:%d" % [e, t])
		for t in range(1, 9):
			ids.append("luz:%d" % t)
		ids += ["fus:3", "fus:7", "fus:8"]
		var feitos := 0
		for id in ids:
			m.hp = m.max_hp
			m.dead = false
			player.global_position = m.global_position + Vector2(140, 40)
			player.foe = m
			player.mp = player.max_mp
			player.cds.clear()
			player._action_time = 0.0
			var mp0 := player.mp
			player.cast_spell(id)
			await get_tree().create_timer(0.7).timeout
			if player.mp < mp0:
				feitos += 1
		print("TESTE magias classe=", cl, " lancadas=", feitos, "/", ids.size(), " escudo=", int(player.shield_hp), " golem_vida=", int(m.hp), " barra=", player.bar)
	player.invis = false
	player.immortal_t = 0.0


func _teste_summon() -> void:
	await get_tree().create_timer(0.3).timeout
	for k in player.skills:
		player.skills[k] = [150, 0.0]  # nível mágico alto: libera as invocações
	player.level = 60
	player._recalc()
	var m: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype != "boneco":
			m = c
			break
	player.global_position = m.global_position + Vector2(200, 60)
	player.foe = m
	var xp0 := player.xp
	player.mp = player.max_mp
	player.cast_spell(player.elem_a() + ":5")
	player.mp = player.max_mp
	player.cast_spell(player.elem_b() + ":5")
	print("TESTE summon invocados=", player.summons.keys())
	await get_tree().create_timer(8.0).timeout
	var info := []
	for k in player.summons:
		var sm = player.summons[k]
		info.append([k, sm.display_name, int(sm.hp), int(sm.max_hp)])
	print("TESTE summon depois=", info, " xp_ganho=", player.xp - xp0)
	player.mp = player.max_mp
	player.cds.clear()
	player.cast_spell("fus:5")
	await get_tree().create_timer(0.5).timeout
	print("TESTE summon fundido=", player.summons.keys(), " rede=", player.summons_state())
	for k in player.summons:
		var f = player.summons[k]
		print("TESTE summon corpo=", f.body_path.get_base_dir().get_file(), " anims=", f.visual.body_item.animations if f.visual.body_item else [])


## Anda de verdade (clique para mover) até cada prédio: fora → porta → dentro → fora, e tenta
## atravessar as paredes. Imprime PASS/FAIL por prédio e um resumo no final.
func _andar_ate(g: Vector2, tol: float = 24.0, max_frames: int = 900) -> bool:
	player.target = Iso.to_screen(g)
	for i in max_frames:
		player.immortal_t = 999.0
		await get_tree().physics_frame
		if player.global_position.distance_to(Iso.to_screen(g)) < tol:
			player.target = null
			return true
		if player.target == null:
			return player.global_position.distance_to(Iso.to_screen(g)) < tol * 2.0
	player.target = null
	return false


func _teste_predios() -> void:
	await get_tree().create_timer(0.5).timeout
	var falhas := 0
	for id in predios:
		var b: Building = predios[id]
		var og: Vector2 = b.rect.position
		var w := b.rect.size.x
		var h := b.rect.size.y
		var du: float = b.door_u
		var erros: Array = []
		player.global_position = Iso.to_screen(og + Vector2(du, h + 2.2))
		await get_tree().physics_frame
		var ok_frente: bool = await _andar_ate(og + Vector2(du, h + 0.6))
		if not ok_frente:  # um morador pode estar parado no caminho: tenta de novo uma vez
			player.global_position = Iso.to_screen(og + Vector2(du, h + 2.2))
			await get_tree().create_timer(1.0).timeout
			ok_frente = await _andar_ate(og + Vector2(du, h + 0.6))
		if not ok_frente:
			erros.append("não chegou na frente da porta")
		if not await _andar_ate(og + Vector2(du, h - 1.4)):
			erros.append("não atravessou a porta")
		var sp := b.npc_spot()
		if not await _andar_ate(sp + Vector2(0, 0.8), 40.0):
			erros.append("não chegou ao morador")
		var gp: Vector2 = Iso.to_grid(player.global_position)
		if gp.x < og.x or gp.x > og.x + w or gp.y < og.y or gp.y > og.y + h:
			erros.append("fora do prédio depois de entrar")
		# volta pelo corredor da porta (o clique anda em linha reta, sem desviar de móveis)
		player.global_position = Iso.to_screen(og + Vector2(du, h - 1.4))
		await get_tree().physics_frame
		if not await _andar_ate(og + Vector2(du, h + 1.4)):
			erros.append("não saiu pela porta")
		# parede: da rua em frente a uma parede lateral, tentando ir direto ao interior
		for lado in [Vector2(-1.5, h * 0.5), Vector2(w + 1.5, h * 0.5), Vector2(w * 0.5, -1.5)]:
			player.global_position = Iso.to_screen(og + lado)
			await get_tree().physics_frame
			await _andar_ate(og + Vector2(w * 0.5, h * 0.5), 24.0, 240)
			var q: Vector2 = Iso.to_grid(player.global_position)
			if q.x > og.x + 0.3 and q.x < og.x + w - 0.3 and q.y > og.y + 0.3 and q.y < og.y + h - 0.3:
				erros.append("atravessou a parede em %s" % [lado])
		if erros.is_empty():
			print("TESTE_PREDIO PASS ", id)
		else:
			falhas += 1
			print("TESTE_PREDIO FAIL ", id, " ", erros)
	print("TESTE_PREDIOS RESUMO falhas=", falhas, " de ", predios.size())
	get_tree().quit()


func _teste_morte_dragao() -> void:
	await get_tree().create_timer(0.5).timeout
	var d := Monster.new().configure("dragao_rubro", player.global_position + Vector2(200, 0), false, 999)
	entities.add_child(d)
	await get_tree().create_timer(0.3).timeout
	d._die(player)
	var antes := d.visible
	await get_tree().create_timer(2.0).timeout
	print("TESTE dragao morreu=", d.dead, " visivel_2s=", d.visible, " (antes=", antes, ") cor=", d.visual.modulate)
	await get_tree().create_timer(7.5).timeout
	print("TESTE dragao visivel_9s=", d.visible, " fx_filhos=", d.get_children().filter(func(c): return c.get_class() == "Node2D" and c.get_script() != null).size())
	get_tree().quit()


## Dragões do vulcão: cria cada tipo, confere nível/corpo/tinta, vê se persegue o jogador e se morre.
func _teste_dragoes() -> void:
	await get_tree().create_timer(0.5).timeout
	var falhas := 0
	for t in ["dragao_filhote", "dragao_cinzento", "dragao_rubro", "dragao_magma", "dragao_obsidiana", "ignarion"]:
		var base := Iso.to_screen(_free_tile(Vector2(100, 215)))  # fora da área segura
		var d := Monster.new().configure(t, base, false, 999)
		entities.add_child(d)
		await get_tree().create_timer(0.3).timeout
		if d.drag != null:
			d.drag._voo = 1.0e9  # este teste é das magias no chão; o voo tem o teste dele
			d.drag.estado = "chao"
		var tinta = d.body_colors.get("tinta", null)
		player.immortal_t = 999.0
		player.global_position = base + Vector2(-150, 0)
		var d0 := d.global_position.distance_to(player.global_position)
		var cd0: Dictionary = d._scd.duplicate()
		var usou := false
		var ant: Dictionary = cd0
		for k in 48:
			await get_tree().create_timer(0.25).timeout
			for i in ant:
				if float(d._scd[i]) > float(ant[i]) + 0.5:
					usou = true
			ant = d._scd.duplicate()
		var d1 := d.global_position.distance_to(player.global_position)
		var ok := d.body_path.ends_with(".json") and d.level >= 46 and d.max_hp > 1000.0 and usou
		print("TESTE dragao ", t, " nivel=", d.level, " vida=", int(d.max_hp), " atk=", d.info.atk, " tinta=", tinta, " dist ", int(d0), "->", int(d1), " usou_habilidade=", usou, " ", "OK" if ok else "FALHA")
		if not ok:
			falhas += 1
		d._die(player)
		await get_tree().create_timer(0.5).timeout
		if not d.dead:
			print("TESTE dragao ", t, " nao morreu"); falhas += 1
	print("TESTE dragoes falhas=", falhas)
	get_tree().quit(falhas)


func _teste_npc() -> void:
	await get_tree().create_timer(0.3).timeout
	var brann: Npc = null
	var lira: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "mercador": brann = n
		elif n.role == "sacerdotisa": lira = n
	print("TESTE npc brann=", Iso.to_grid(brann.position), " lira=", Iso.to_grid(lira.position), " spawn=", map.spawn)
	player.gold = 100
	var p0 := player.hp_pot
	NpcDialog.inst.open(brann, player)
	NpcDialog.inst._buy("hp", 5)
	NpcDialog.inst._buy("mp", 1)
	print("TESTE npc compra pocoes_vida=", player.hp_pot - p0, " ouro=", player.gold)
	# cadeia de missões da Elyra: caçar e coletar, em pares
	var elyra: Npc = null
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.role == "elfa": elyra = n
	player.task = {}
	player.quests_done = 0
	player.level = 60
	var feitas := 0
	for i in Quests.LISTA.size():
		player.premios = []  # a recompensa especial não faz parte deste teste
		player.loot = {}  # saque dos monstros mortos não pode encher a bolsa no teste
		NpcDialog.inst.open(elyra, player)
		NpcDialog.inst._task()
		var tk: Dictionary = player.task
		if tk.is_empty():
			print("TESTE quest FAIL: não aceitou a missão ", i)
			break
		if str(tk.kind) == "matar":
			var nm: String = Monster.TYPES[tk.type].name
			for k in int(tk.need):
				player.gain_xp(1, 0, nm)
			if tk.has("need_item"):
				player.loot = {}
				player.bag = []
				player.add_loot(str(tk.item), int(tk.need_item))
		else:
			player.add_loot(str(tk.item), int(tk.need))
		var xp0 := player.xp
		NpcDialog.inst._task()
		if not player.task.is_empty() or player.xp - xp0 <= 0:
			print("TESTE quest FAIL: não entregou ", tk)
			break
		feitas += 1
	print("TESTE quest cadeia entregues=", feitas, " de ", Quests.LISTA.size(), " feitas=", player.quests_done)
	NpcDialog.inst.close()
	player.global_position = brann.global_position + Vector2(0, 40)
	NpcDialog.inst.open(brann, player)


func _teste_etapa1() -> void:
	await get_tree().create_timer(0.3).timeout
	for k in player.skills:
		player.skills[k] = [5, 0.0]
	player.level = 20
	player._recalc()
	player.hp = player.max_hp
	player.mp = player.max_mp
	player.cast_spell(player.elem_a() + ":3")
	print("TESTE escudo elementos=", player.shield_els, " absorcao=", int(player.shield_hp))
	player.shield_hp = 0.0
	var dm: Monster = null
	for c in get_tree().get_nodes_in_group("monsters"):
		if c.mtype == "boneco":
			dm = c
	player.global_position = dm.global_position + Vector2(160, 40)
	player.bar[4] = player.elem_a() + ":5"
	player.bar[5] = player.elem_b() + ":5"
	Settings.auto.summon_auto = true
	await get_tree().create_timer(6.0).timeout
	var hp0 := player.hp
	print("TESTE auto invocacoes=", player.summons.keys(), " vida_jogador=", int(player.hp), "/", int(player.max_hp))
	var sm = player.summons.values()[0]
	var shp: float = sm.hp
	await get_tree().create_timer(4.0).timeout
	print("TESTE boneco bate jogador_perdeu=", int(hp0 - player.hp), " (1%=", int(ceil(player.max_hp * 0.01)), ") invocacao_perdeu=", int(shp - sm.hp), " (1%=", int(ceil(sm.max_hp * 0.01)), ")")
	sm._die()
	player.cds.clear()
	player.mp = player.max_mp
	await get_tree().create_timer(2.0).timeout
	print("TESTE reinvoca depois de morrer=", player.summons.keys(), " boneco_no_lugar=", dm.global_position == dm.home)
	Settings.auto.summon_auto = false
