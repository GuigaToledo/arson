extends RefCounted
## Mede o dano por segundo de uma classe contra o chefe final (--teste-dano --voc=necromancer --nivel=500 --seg=30).
## Barra com todas as magias, automático ligado, nível mágico igual ao do personagem, sem equipamento.
## --grupo=N põe N chefes de pé ao lado do Necromancer (nível --nivel). Imprime "DANO ..." e termina.

const N := preload("res://scripts/game/necromante.gd")


static func _arg(nome: String, padrao: String) -> String:
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--%s=" % nome):
			return str(a).split("=", true, 1)[1]
	return padrao


static func run(ilha) -> void:
	var tree: SceneTree = ilha.get_tree()
	await tree.create_timer(3.0).timeout
	var voc := _arg("voc", "necromancer")
	var nivel := int(_arg("nivel", "500"))
	var seg := float(_arg("seg", "24"))
	var p: Player = ilha.player
	var forca := _arg("forca", "")          # --forca=1.8: troca a tabela; --sem-grupos: como era antes das recargas em grupo
	if "--sem-grupos" in OS.get_cmdline_user_args():
		for g in p.Recargas.TEMPO:
			p.Recargas.TEMPO[g] = 0.0
		forca = "1"
	if forca != "":
		p.Recargas.FORCA = {"": [[1, float(forca)], [500, float(forca)]]}
	Chars.create(4, str(Pilares.VOCACOES[voc].kit), "Teste Dano", voc)
	Chars.use(4)
	p.classe = str(Chars.info(4).classe)
	p.reload()
	p.photo_mode = true
	if GameMaster.inst == null:
		GameMaster.inst = preload("res://scripts/gm/game_master.gd").new()
	GameMaster.inst.p = p
	while p.dead:
		await tree.create_timer(0.3).timeout
	p.mago_real = true
	p.level = nivel
	for k in p.skills:
		p.skills[k] = [nivel, 0.0]
	p._recalc()
	p.hp = p.max_hp
	p.max_mp = 1.0e7
	p.mp = 1.0e7
	p.immortal_t = 1.0e9
	p.global_position = Iso.to_screen(Vector2(WorldMap.CAMPO_MEIO))
	for m in tree.get_nodes_in_group("monsters"):
		if Rules.gdist(m.global_position, p.global_position) < 40.0:
			m.queue_free()
	await tree.create_timer(0.5).timeout
	p.bar = p.Progressao.da_classe(voc).filter(func(id): return not id in ["prim:voar", "prim:dragao", "prim:coruja"] and p.spell_unlocked(id))
	if voc == "necromancer":
		p.cast_spell(N.CHAMADO)
		await tree.create_timer(6.0).timeout
		var M = load("res://scripts/game/morto_vivo.gd")
		for i in N.comuns(p):
			var m: Monster = GameMaster.inst.invocar("minotauro_do_caos" if i % 2 == 0 else "lobo_da_entropia", 1, nivel, 0.0, 1.0, 1.0, "Padrão", 2.0)[0]
			m.boss = false
			p.sombras.append(M.de_pe(p, m))
			m.queue_free()
	var chefe: Monster = GameMaster.inst.invocar("omega_o_fim", 1, 0, 5.0e14, 0.0, 1.0, "Padrão", 3.0)[0]
	chefe.info.erase("regen")
	chefe.vida_mult = 1.0e8          # Dízimo e Gênese tiram parte da vida: conta como a do chefe de verdade (5 milhões)
	for k in ["alvo", "ataque", "sabio", "cura", "summon_agressivo", "summon_auto"]:
		Settings.auto[k] = true
	Settings.auto["escudo_auto"] = false      # a armadura refaria a mana do teste
	p.foe = chefe
	var extra := int(_arg("bichos", "0"))
	for i in extra:
		GameMaster.inst.invocar("minotauro_do_caos", 1, 0, 5.0e13, 0.0, 1.0, "Padrão", 4.0)
	print("DANO inicio %s: magia %d, %s" % [voc, p.magia(), p.bar.filter(func(id): return id != "").slice(0, 60).map(func(id): return "%s %.0f" % [id, p.spell_power(Spells.get_spell(id, p.classe))])])
	Medidor.zerar()
	Medidor.detalhe = true
	p.gm_dano = float(_arg("equip", "1"))      # quanto o equipamento multiplica as magias
	var usos := {}
	var antes := {}
	var t := 0.0
	var total := 0.0
	var deles := 0.0
	var visto := Time.get_ticks_msec()
	var faixas := {}                 # dano por segundo em cada 10 s
	while t < seg:
		await tree.process_frame
		t += tree.root.get_process_delta_time()
		p.max_mp = 1.0e7      # vestir a armadura recalcula o personagem
		p.mp = p.max_mp
		p.hp = p.max_hp
		if p.foe == null or not is_instance_valid(p.foe):
			p.foe = chefe
		for id in p.cds:
			if str(id).begins_with("g:"):
				continue
			if float(p.cds[id]) > float(antes.get(id, 0.0)) + 0.05:
				usos[id] = int(usos.get(id, 0)) + 1
		antes = p.cds.duplicate()
		for e in Medidor._dano:
			total += e[1]
			faixas[int(t / 10.0)] = float(faixas.get(int(t / 10.0), 0.0)) + e[1] / 10.0
			deles += e[1] if e[2] else 0
		Medidor._dano.clear()
	for k in Medidor.origem:           # o veneno tira uma parte da vida: com a vida de mentira deste chefe, a conta fica sem sentido
		if str(k).begins_with("veneno") or str(k).contains("necro_magias3_fx:166"):      # a Hemorragia guarda esse veneno
			total -= Medidor.origem[k][1]
			deles -= Medidor.origem[k][1]
	print("DANO %s nivel %d: %.0f por segundo (aliados %.0f), maior golpe %d, poder base %.0f, lancadas %d, usos %s" % [voc, nivel, total / seg, deles / seg, Medidor.maior_hit, p.spell_power(Spells.get_spell(p.bar[0], p.classe)), usos.values().reduce(func(a, b): return a + b, 0), usos])
	print("DANO fim %s: magia %d, equip %.2f, bonus %.2f" % [voc, p.magia(), p.gm_dano, 1.25 if p.buff_t > 0.0 else 1.0])
	print("DANO faixas %s: " % voc, faixas.values().map(func(v): return "%.1fM" % (v / 1.0e6)))
	var l := Medidor.origem.keys()
	l.sort_custom(func(a, b): return Medidor.origem[a][1] > Medidor.origem[b][1])
	for k in l.slice(0, 22):
		var o: Array = Medidor.origem[k]
		print("DANO de %-46s %5.1f%%  %6d golpes, maior %d" % [k, o[1] / maxf(1.0, total) * 100.0, o[0], o[2]])
	print("DANO grupo: ", tree.get_nodes_in_group("summons").map(func(s): return "%s %.0f" % [s.display_name, s.power()]))
	tree.quit()
