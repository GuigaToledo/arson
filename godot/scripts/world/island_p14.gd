## Parte 14 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p13.gd"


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
	if Conta.logado() and get_tree().root.get_node_or_null("ContaGuarda") == null:
		var guarda = load("res://scripts/net/conta_guarda.gd").new()
		guarda.name = "ContaGuarda"
		get_tree().root.add_child(guarda)
	var inf := Chars.info(slot)
	var nome: String = inf.get("nome", "")
	_spawn_characters(inf.get("classe", "fogo"))
	if nome != "":
		player.display_name = nome
	_spawn_monsters()
	Summon.preparar(player.classe, get_tree(), player.vocacao)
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
	if "--teste-mineracao" in OS.get_cmdline_user_args():
		_teste_mineracao.call_deferred()
	if "--teste-ferraria" in OS.get_cmdline_user_args():
		_teste_ferraria.call_deferred()
	if "--teste-questfim" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_quest.gd").new())
	if "--teste-encerrar" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_encerrar.gd").new())
	if "--teste-portal" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_portal.gd").new())
	if "--teste-rota" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_rota.gd").new())
	if "--teste-limite" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_limite.gd").new())
	if "--teste-necro" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_necro.gd").run.call_deferred(self)
	if "--teste-menus" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_menus.gd").run(self)
	if "--teste-sabio" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_sabio.gd").run(self)
	if "--teste-rendimento" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_rendimento.gd").run(self)
	if "--teste-rede" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_acoes.gd").rede(self)
	if "--teste-aparencia" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_aparencia.gd").run(self)
	if Array(OS.get_cmdline_user_args()).any(func(x): return str(x).begins_with("--teste-vila")):
		load("res://scripts/world/teste_vila.gd").run(self)
	if "--teste-vista" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_vista.gd").run(self)
	if "--teste-bolsas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_bolsas.gd").run(self)
	if "--teste-transmog" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_transmog.gd").rodar.call_deferred(self)
	if "--teste-empregados" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_empregados.gd").rodar.call_deferred(self)
	if "--teste-montaria" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_montaria.gd").run(self)
	if "--teste-conversas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_conversas.gd").run(self)
	if "--teste-encalhe" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_encalhe.gd").run(self)
	if "--teste-chefes" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_chefes.gd").run(self)
	if "--teste-recuo" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_recuo.gd").run(self)
	if "--teste-guardas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_guardas.gd").run(self)
	if "--teste-estados" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_estados.gd").run(self)
	if "--teste-baufx" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_bau_fx.gd").run(self)
	if "--teste-teclas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_teclas.gd").run(self)
	if "--teste-necrorunas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_necrorunas.gd").run(self)
	if "--teste-frente" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_acoes.gd").frente(self)
	if "--teste-perseguir" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_acoes.gd").perseguir(self)
	if "--teste-pvp" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_acoes.gd").pvp(self)
	if "--teste-anfitriao" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_acoes.gd").anfitriao(self)
	if "--teste-morador" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_morador.gd").run.call_deferred(self)
	if "--teste-renovar" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_renovar.gd").run.call_deferred(self)
	if "--teste-vestir" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_vestir.gd").run.call_deferred(self)
	if "--teste-comuna" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_comuna.gd").run(self)
	if "--teste-pesca" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_pesca.gd").run(self)
	if "--teste-papeis" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_papeis.gd").run(self)
	if "--teste-recargas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_recargas.gd").run(self)
	if "--teste-dano" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_dano.gd").run.call_deferred(self)
	if "--teste-chefe-barra" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_barra_chefe.gd").run.call_deferred(self)
	if "--teste-queda" in OS.get_cmdline_user_args():
		add_child.call_deferred(load("res://scripts/world/teste_queda.gd").new())
	if "--teste-joalheria" in OS.get_cmdline_user_args():
		_teste_joalheria.call_deferred()
	if "--teste-marcenaria" in OS.get_cmdline_user_args():
		_teste_marcenaria.call_deferred()
	if "--teste-mapa" in OS.get_cmdline_user_args():
		_teste_mapa.call_deferred()
	if "--teste-quedas" in OS.get_cmdline_user_args():
		_teste_quedas.call_deferred()
	if "--teste-leilao" in OS.get_cmdline_user_args():
		_teste_leilao.call_deferred()
	if "--teste-corte" in OS.get_cmdline_user_args():
		_teste_corte_arvores.call_deferred()
	if "--teste-questcasa" in OS.get_cmdline_user_args():
		_teste_questcasa.call_deferred()
	if "--teste-bau" in OS.get_cmdline_user_args():
		_teste_bau.call_deferred()
	if "--teste-baus" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_baus.gd").run.call_deferred(self)
	if "--teste-fazendas" in OS.get_cmdline_user_args():
		load("res://scripts/world/teste_fazendas.gd").run.call_deferred(self)
	if "--teste-livros" in OS.get_cmdline_user_args():
		_teste_livros.call_deferred()
	if "--teste-aranhas" in OS.get_cmdline_user_args():
		_teste_aranhas.call_deferred()
	if "--teste-runas" in OS.get_cmdline_user_args():
		_teste_runas.call_deferred()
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
		player.global_position = Iso.to_screen(Vector2(325.5, 363.5))
		get_tree().create_timer(4.0).timeout.connect(func(): player.global_position = Iso.to_screen(Vector2(288.5, 386.5)))
		get_tree().create_timer(8.0).timeout.connect(func(): player.global_position = Iso.to_screen(Vector2(200.5, 438.5)))
	if "--teste-boneco" in OS.get_cmdline_user_args():
		_teste_boneco()
	var net := NetSync.new()
	net.name = "Rede"
	add_child(net)
	net.setup(player, entities)
	if NetSync.servidor():
		var srv = load("res://scripts/net/servidor.gd").new()
		srv.name = "Servidor"
		add_child(srv)
		srv.preparar(player, net)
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
	var chao := preload("res://scripts/world/clima_chao.gd").new()  # poças, neve no chão e vento nas árvores
	chao.name = "ClimaChao"
	chao.map = map
	chao.weather = clima
	add_child(chao)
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
	if "--teste-vila-ab" in _test_args():
		call("_teste_vila_ab")
	if "--teste-casas" in _test_args():
		call("_teste_casas")
	if "--teste-fps" in _test_args():
		_teste_fps()
	if "--teste-fps-combate" in _test_args():
		_teste_fps_combate()
	if "--teste-fps-partes" in _test_args() or "--teste-fps-hud" in _test_args():
		call("_teste_fps_partes")
	if "--teste-premios" in _test_args():
		_teste_premios(dlg)
	if "--teste-variantes" in _test_args():
		_teste_variantes()
	if "--teste-combos" in _test_args():
		_teste_combos()
	if "--teste-fases" in _test_args():
		_teste_fases()
	if "--teste-bonecos" in _test_args() or "--teste-verbonecos" in _test_args():
		_teste_bonecos()
	if "--teste-moradores" in _test_args():
		_teste_moradores()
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
	if "--teste-dizimo" in _test_args():
		await get_tree().create_timer(2.5).timeout
		print("DIZIMO OK" if await _teste_dizimo() else "DIZIMO FALHOU")
		get_tree().quit()
	if "--teste-primordial" in _test_args() or "--teste-verprim" in _test_args():
		_teste_primordial()
	if "--teste-arte4" in _test_args():
		_teste_arte4()
	if "--teste-arte3" in _test_args():
		_teste_arte3()
	if "--teste-arte2" in _test_args():
		_teste_arte2()
	if "--teste-arte" in _test_args():
		_teste_arte()
	if "--teste-classes" in _test_args():
		_teste_classes()
	if "--teste-nitidez" in _test_args():
		_teste_nitidez.call_deferred()
	if "--teste-corpos" in _test_args():
		_teste_corpos.call_deferred()
	if "--teste-espiral" in _test_args():
		_teste_espiral()
	if "--teste-pilares" in _test_args():
		_teste_pilares()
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


	if "--teste-cenario" in _test_args():
		load("res://scripts/world/teste_cenario.gd").run(self)
	if "--teste-clima" in _test_args():
		_teste_clima()
	for a in _test_args():
		if str(a).begins_with("--teste-clima-"):
			_teste_clima_ver(str(a).trim_prefix("--teste-clima-"))
	if "--teste-verlava" in _test_args():
		_teste_verlava()
	if "--teste-fisica" in _test_args():
		_teste_fisica()
	for ua in OS.get_cmdline_user_args():
		if str(ua).begins_with("--teste-quadrados"):
			preload("res://scripts/world/teste_quadrados.gd").run(self)
	if "--teste-coruja" in _test_args():
		load("res://scripts/world/teste_coruja.gd").run(self)
	if "--teste-olhar" in _test_args():
		preload("res://scripts/world/teste_olhar.gd").run(self)
	if "--teste-ceifador" in _test_args():
		preload("res://scripts/world/teste_ceifador.gd").run(self)
	if "--teste-gruponecro" in _test_args():
		load("res://scripts/world/teste_grupo_necro.gd").run(self)
	if "--teste-amigo" in _test_args():
		load("res://scripts/world/teste_amigo.gd").run(self)
	if "--teste-servidor" in _test_args():
		load("res://scripts/world/teste_servidor.gd").run(self)
	if "--teste-bordas" in _test_args():
		preload("res://scripts/world/teste_bordas.gd").run(self)
	if "--teste-rei" in _test_args():
		preload("res://scripts/world/teste_rei.gd").run(self)
	if "--teste-mortos" in _test_args():
		preload("res://scripts/world/teste_mortos.gd").run(self)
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
	gm.hud = hud
	gm.on_chat = hud._open_chat
	gm.on_equip = hud._toggle_panel
	gm.on_full = hud._fullscreen
	if "--teste-fotomenu" in _test_args():
		preload("res://scripts/world/fotos_menu.gd").rodar(self, hud, _test_args())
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
		if str(arg) == "--teste-progressao":
			player._reset_skills()
			var b0 := player.elem_b()
			var trava := player.spell_unlocked(b0 + ":1")
			player.level = 120
			player.skills.magia = [30, 0.0]
			player.skill_gain(player.elem_a(), Rules.skill_need("magia", 30) + 1)
			print("TESTE progressao barra=", player.bar, " segundo_liberado_antes=", trava, " depois=", player.skills, " magia_b1=", player.spell_unlocked(b0 + ":1"))
			print("TESTE melhorias luz1 nivel=", player.spell_lvl("luz:1"), " melhorias=", player.spell_up("luz:1"))
		if str(arg) == "--teste-levelup":
			player.skill_gain(player.elem_a(), Rules.skill_need("magia", player.magia()))
		# --teste-escudo: lança o escudo mágico (aura de ki) para conferir o desenho
		if str(arg) == "--teste-escudo":
			player.level = 120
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
				print("TESTE diagnostico:\n", gm._diag_lbl.text)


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
