## Parte 9 de 16 de island.gd (a classe foi dividida em arquivos curtos que se herdam em cadeia).
extends "res://scripts/world/island_p8.gd"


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
	var bolsa_gm: Array = player.bag.duplicate()
	var loot_gm: Dictionary = player.loot.duplicate()
	player.bag.clear()  # bolsa do perfil pode estar cheia
	player.loot.clear()
	var n_bolsa: int = player.bag.size()
	var criou: bool = gm.criar_item("elmo_ferro", false)
	var criou_raro: bool = gm.criar_item("elmo_ferro#r.3.123", false)
	player.add_loot(Loot.DATA.keys()[0], 7)
	var ouro0: int = player.gold
	player.gold += 5000
	print("GM itens criou=", criou, " raro=", criou_raro, " bolsa +", player.bag.size() - n_bolsa, " loot=", player.loot.get(Loot.DATA.keys()[0], 0), " ouro +", player.gold - ouro0)
	ok = ok and criou and criou_raro and player.bag.has("elmo_ferro#r.3.123") and player.bag.has("elmo_ferro") and int(player.loot.get(Loot.DATA.keys()[0], 0)) >= 7
	player.bag = bolsa_gm
	player.loot = loot_gm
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
	var abas_ok: bool = gm._painel.abas_total() == 12
	print("GM abas=12:", abas_ok)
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
	player.global_position = Iso.to_screen(CAMPO_TESTE)  # na cidade os monstros não levam dano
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
	var ok: bool = s.type == "chain" and is_equal_approx(float(s.cd), 2.0) and player.spell_unlocked("raio:1")
	for m in get_tree().get_nodes_in_group("monsters"):
		m.queue_free()
	await get_tree().create_timer(2.0).timeout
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
	# Lança da Tempestade: o alvo leva o dano da lança e a corrente sai dele para os outros três
	await get_tree().create_timer(4.0).timeout   # passa o choque do primeiro teste
	for i in alvos.size():
		alvos[i].global_position = Iso.to_screen(pos[i])
		alvos[i].hp = alvos[i].max_hp
	player.mp = player.max_mp
	player.foe = alvos[0]
	player.cds.clear()
	player.cast_spell("fus:7", alvos[0].global_position)
	await get_tree().create_timer(1.8).timeout
	var levou := alvos.map(func(m): return roundi(m.max_hp - m.hp))
	var f7 := Spells.get_spell("fus:7", "vento")
	var pw7: float = player.spell_power(f7)
	var corr: float = player._forca_corrente(f7, pw7)
	print("CHAIN lanca levou=", levou, " poder=", roundi(pw7), " corrente=", roundi(corr))
	ok = ok and levou[0] > 0 and levou[1] > 0 and levou[2] > 0 and levou[3] > 0 and levou[4] == 0
	ok = ok and corr > 0.0 and corr < pw7 and player._forca_corrente(s, 100.0) == 0.0
	print("CHAIN partes ", [s.type, s.cd - 2.0, corr, pw7, player._forca_corrente(s, 100.0)])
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
	# neve no frio e chuva no calor
	var gelo: Array = Weather.PARAMS[Weather.E.CHUVA_FORTE].duplicate()
	Weather.pela_temperatura(gelo, -10.0)
	var degelo: Array = Weather.PARAMS[Weather.E.NEVE_FORTE].duplicate()
	Weather.pela_temperatura(degelo, 15.0)
	ok = ok and gelo[1] == 0.0 and gelo[2] > 0.5 and degelo[1] > 0.5 and degelo[2] == 0.0
	# o clima que o GM força vale como foi pedido, mesmo no frio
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
		ok = ok and w.chuva > 0.5 and w.neve < 0.1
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
		cresce = cresce and float(WeatherFx.Q_CAMADAS[lv]) >= float(WeatherFx.Q_CAMADAS[lv - 1])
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
	if not "--valendo" in OS.get_cmdline_user_args():
		print("IDENT este teste bloqueia e libera um jogador fictício no servidor DE VERDADE, e quem estiver online vê o aviso. Se for isso mesmo, acrescente --valendo.")
		return
	await get_tree().create_timer(2.5).timeout
	var id1 := PlayerIdentity.instalacao_id()
	PlayerIdentity._id = ""
	var id2 := PlayerIdentity.instalacao_id()
	var ok := id1.length() == 32 and id1 == id2
	print("IDENT id=", id1.substr(0, 8), "... persistente=", id1 == id2)
	var tk := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../servidor/ADMIN_TOKEN.txt").simplify_path()).strip_edges()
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
	player.global_position = Iso.to_screen(WorldMap.CAMPO_MEIO)      # na cidade nenhum monstro vira alvo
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
